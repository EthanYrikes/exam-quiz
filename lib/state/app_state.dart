import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../data/book_repository.dart';
import '../data/local_store.dart';
import '../data/question_repository.dart';
import '../models/book.dart';
import '../models/explanation.dart';
import '../models/question.dart';
import '../models/record.dart';
import '../models/review.dart';

class AppState extends ChangeNotifier {
  AppState({BookRepository? bookRepository, LocalStore? store})
      : bookRepo = bookRepository ?? BookRepository(),
        store = store ?? LocalStore();

  final BookRepository bookRepo;
  final LocalStore store;

  late QuestionRepository repo;
  List<Book> books = const [];
  Book? currentBook;

  PersistedState data = PersistedState();
  bool ready = false;
  String? loadError;

  List<Question> get questions => repo.all;

  QuestionExplanation? explanationOf(Question q) => repo.explanationOf(q.id);

  List<Question> get explainedQuestions =>
      questions.where((q) => repo.explanationOf(q.id) != null).toList();

  Future<void> init() async {
    try {
      await bookRepo.load();
      books = bookRepo.all;
      final savedId = await store.loadCurrentBookId();
      currentBook = bookRepo.byId(savedId) ?? (books.isNotEmpty ? books.first : null);
      if (currentBook == null) throw StateError('没有可用书目');
      repo = QuestionRepository(currentBook!);
      await repo.load();
      data = await store.load(currentBook!.id);
      await store.saveCurrentBookId(currentBook!.id);
      ready = true;
    } catch (e) {
      loadError = e.toString();
      ready = false;
    }
    notifyListeners();
  }

  Future<void> switchBook(Book book) async {
    if (currentBook?.id == book.id) return;
    final previousBook = currentBook;
    final previousRepo = repo;
    final previousData = data;
    final settings = data.settings;
    try {
      if (previousBook != null) {
        await store.save(previousBook.id, previousData);
      }
      currentBook = book;
      final nextRepo = QuestionRepository(book);
      await nextRepo.load();
      final nextData = await store.load(book.id);
      nextData.settings = settings;
      await store.saveCurrentBookId(book.id);
      await store.save(book.id, nextData);
      repo = nextRepo;
      data = nextData;
      notifyListeners();
    } catch (e) {
      currentBook = previousBook;
      repo = previousRepo;
      data = previousData;
      rethrow;
    }
  }

  QuestionRecord recordOf(Question q) => data.records[q.id] ?? QuestionRecord();

  QuestionRecord recordOfId(String id) => data.records[id] ?? QuestionRecord();

  bool get hasAnyProgress => data.records.values.any((r) => r.attempts > 0);

  int get answeredCount => data.records.values.where((r) => r.attempts > 0).length;

  int get totalAttempts => data.records.values.fold(0, (s, r) => s + r.attempts);

  int get totalCorrect => data.records.values.fold(0, (s, r) => s + r.correct);

  double get accuracy => totalAttempts == 0 ? 0 : totalCorrect / totalAttempts;

  // ---------- 记忆队列 ----------

  List<Question> get dueQuestions {
    final now = DateTime.now();
    final list = <Question>[];
    for (final q in questions) {
      final r = data.records[q.id];
      if (r == null || r.suspended || r.dueAt == null) continue;
      if (!r.dueAt!.isAfter(now)) list.add(q);
    }
    list.sort((a, b) {
      final da = data.records[a.id]?.dueAt ?? now;
      final db = data.records[b.id]?.dueAt ?? now;
      return da.compareTo(db);
    });
    return list;
  }

  List<Question> get newQuestions {
    final list = <Question>[];
    for (final q in questions) {
      final r = data.records[q.id];
      if (r != null && r.suspended) continue;
      if (r == null || r.attempts == 0) list.add(q);
    }
    return list;
  }

  int get dueTotal => dueQuestions.length;

  int get reviewTarget => data.settings.reviewTarget;

  int get newTarget => data.settings.newTarget;

  /// 到期太多时自动减少新学，避免复习债。
  int get effectiveNewCount {
    final extraDue = math.max(0, dueTotal - reviewTarget);
    return math.max(0, math.min(newQuestions.length, newTarget - extraDue));
  }

  int get plannedReviewCount => math.min(dueTotal, reviewTarget);

  int get plannedNewCount => effectiveNewCount;

  bool get todayDone => plannedReviewCount == 0 && plannedNewCount == 0;

  /// 今日温故的初始队列：先到期复习，再按顺序新学。
  List<Question> get todayQuestions {
    final due = dueQuestions.take(plannedReviewCount).toList();
    final fresh = newQuestions.take(plannedNewCount).toList();
    return [...due, ...fresh];
  }

  int get wrongCount => data.records.entries
      .where((e) => e.value.wrongBook && repo.byId(e.key) != null)
      .length;

  int get suspendedWrongCount => data.records.values.where((r) => r.everWrong && r.suspended).length;

  List<Question> get wrongQuestions {
    final list = <Question>[];
    for (final q in questions) {
      final r = data.records[q.id];
      if (r != null && r.wrongBook) list.add(q);
    }
    _sortByMemory(list);
    return list;
  }

  /// 包含「熟知」的历史错题，用于错题本里的归档展示
  List<Question> get allWrongQuestions {
    final list = <Question>[];
    for (final q in questions) {
      final r = data.records[q.id];
      if (r != null && r.everWrong) list.add(q);
    }
    _sortByMemory(list);
    return list;
  }

  void _sortByMemory(List<Question> list) {
    final now = DateTime.now();
    int rank(Question q) {
      final r = data.records[q.id];
      if (r == null) return 9;
      return switch (r.status(now)) {
        MemoryStatus.due => 0,
        MemoryStatus.consolidating => 1,
        MemoryStatus.mastered => 2,
        MemoryStatus.suspended => 3,
        MemoryStatus.fresh => 4,
      };
    }

    list.sort((a, b) {
      final ra = rank(a);
      final rb = rank(b);
      if (ra != rb) return ra.compareTo(rb);
      final da = data.records[a.id]?.dueAt ?? DateTime(2100);
      final db = data.records[b.id]?.dueAt ?? DateTime(2100);
      return da.compareTo(db);
    });
  }

  int get favoriteCount => data.records.values.where((r) => r.favorite).length;

  List<Question> get favoriteQuestions =>
      questions.where((q) => data.records[q.id]?.favorite == true).toList();

  List<Question> get masteredQuestions => questions.where((q) {
        final r = data.records[q.id];
        return r != null && r.status(DateTime.now()) == MemoryStatus.mastered;
      }).toList();

  DailyStat get today => data.daily[dayKey(DateTime.now())] ?? DailyStat();

  int get streak {
    var d = DateTime.now();
    var key = dayKey(d);
    if ((data.daily[key]?.answered ?? 0) == 0) {
      d = d.subtract(const Duration(days: 1));
      key = dayKey(d);
      if ((data.daily[key]?.answered ?? 0) == 0) return 0;
    }
    var count = 0;
    while ((data.daily[dayKey(d)]?.answered ?? 0) > 0) {
      count++;
      d = d.subtract(const Duration(days: 1));
      if (count > 3650) break;
    }
    return count;
  }

  TypeStat typeStat(QuestionType type) {
    final qs = repo.ofType(type);
    var attempted = 0;
    var correct = 0;
    for (final q in qs) {
      final r = data.records[q.id];
      if (r != null && r.attempts > 0) {
        attempted++;
        if (r.lastCorrect == true) correct++;
      }
    }
    return TypeStat(total: qs.length, attempted: attempted, correct: correct);
  }

  /// 记忆持久度五档：0–1 / 1–3 / 3–7 / 7–30 / 30+ 天
  List<int> get memoryBuckets {
    final counts = List<int>.filled(5, 0);
    for (final r in data.records.values) {
      if (r.attempts == 0 || r.suspended) continue;
      final d = r.intervalDays;
      if (d < 1) {
        counts[0]++;
      } else if (d < 3) {
        counts[1]++;
      } else if (d < 7) {
        counts[2]++;
      } else if (d < 30) {
        counts[3]++;
      } else {
        counts[4]++;
      }
    }
    return counts;
  }

  /// 未来 7 天到期量，index 0 = 今天（含逾期）
  List<int> get dueForecast7 {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final counts = List<int>.filled(7, 0);
    for (final r in data.records.values) {
      if (r.suspended || r.dueAt == null) continue;
      final due = r.dueAt!;
      final day = DateTime(due.year, due.month, due.day);
      final diff = day.difference(start).inDays;
      if (diff <= 0) {
        counts[0]++;
      } else if (diff < 7) {
        counts[diff]++;
      }
    }
    return counts;
  }

  /// 继续练习的起点的题序号（0-based）
  int get continueIndex {
    if (questions.isEmpty) return 0;
    final lastIndex = questions.indexWhere((q) => q.id == data.lastQuestionId);
    if (lastIndex >= 0) return math.min(lastIndex + 1, questions.length - 1);
    final firstNew = questions.indexWhere((q) => (data.records[q.id]?.attempts ?? 0) == 0);
    return firstNew >= 0 ? firstNew : 0;
  }

  Question? get continueQuestion =>
      questions.isEmpty ? null : questions[continueIndex.clamp(0, questions.length - 1)];

  // ---------- 记录与调度 ----------

  /// 只记作答统计与错题历史，不做记忆调度。
  void recordAttempt(Question q, bool correct, {DateTime? at, bool trackProgress = true}) {
    final now = at ?? DateTime.now();
    final record = data.records.putIfAbsent(q.id, () => QuestionRecord());
    record.apply(isCorrect: correct, at: now);
    if (trackProgress) data.lastQuestionId = q.id;
    final key = dayKey(now);
    final daily = data.daily.putIfAbsent(key, () => DailyStat());
    daily.answered += 1;
    if (correct) daily.correct += 1;
    _persist();
    notifyListeners();
  }

  /// 应用一次三档反馈；只有当天第一次反馈会改长期间隔。
  void applyReview(Question q, ReviewRating rating, {DateTime? at}) {
    final now = at ?? DateTime.now();
    final record = data.records.putIfAbsent(q.id, () => QuestionRecord());
    if (record.applyReview(rating, now)) {
      _persist();
      notifyListeners();
    }
  }

  /// 兼容旧调用：记录 + 按对错自动评价。
  void recordAnswer(
    Question q,
    bool correct, {
    DateTime? at,
    bool trackProgress = true,
    ReviewRating? rating,
  }) {
    recordAttempt(q, correct, at: at, trackProgress: trackProgress);
    applyReview(q, rating ?? (correct ? ReviewRating.good : ReviewRating.again), at: at);
  }

  /// 交卷后一次性记入答题记录与记忆队列（未作答按错误计）。
  void recordExam(Map<String, bool> results) {
    final now = DateTime.now();
    final key = dayKey(now);
    final daily = data.daily.putIfAbsent(key, () => DailyStat());
    for (final entry in results.entries) {
      final q = repo.byId(entry.key);
      if (q == null) continue;
      final record = data.records.putIfAbsent(entry.key, () => QuestionRecord());
      record.apply(isCorrect: entry.value, at: now);
      record.applyReview(entry.value ? ReviewRating.good : ReviewRating.again, now);
      daily.answered += 1;
      if (entry.value) daily.correct += 1;
    }
    _persist();
    notifyListeners();
  }

  void touchQuestion(Question q) {
    final record = data.records.putIfAbsent(q.id, () => QuestionRecord());
    record.lastAt ??= DateTime.now();
    data.lastQuestionId = q.id;
    _persist();
    notifyListeners();
  }

  void toggleFavorite(Question q) {
    final record = data.records.putIfAbsent(q.id, () => QuestionRecord());
    record.favorite = !record.favorite;
    _persist();
    notifyListeners();
  }

  /// 熟知 = 不再安排复习；取消熟知会从今天重新进入队列。
  void setSuspended(Question q, bool suspended) {
    final record = data.records.putIfAbsent(q.id, () => QuestionRecord());
    record.suspended = suspended;
    record.mastered = suspended;
    if (!suspended) {
      record.dueAt = DateTime.now();
      record.lastRatedDay = null;
    }
    _persist();
    notifyListeners();
  }

  /// 兼容旧入口
  void setMastered(Question q, bool mastered) => setSuspended(q, mastered);

  void removeFromWrongBook(Question q) => setSuspended(q, true);

  void clearWrongBook() {
    for (final r in data.records.values) {
      r.everWrong = false;
      r.lapses = 0;
    }
    _persist();
    notifyListeners();
  }

  void addExam(ExamRecord record) {
    data.exams.insert(0, record);
    if (data.exams.length > 30) data.exams = data.exams.sublist(0, 30);
    _persist();
    notifyListeners();
  }

  void setFontScale(double scale) {
    data.settings.fontScale = scale;
    _persist();
    notifyListeners();
  }

  void setHaptics(bool value) {
    data.settings.haptics = value;
    _persist();
    notifyListeners();
  }

  void setReviewTarget(int value) {
    final next = AppSettings.clampReviewTarget(value);
    if (next == data.settings.reviewTarget) return;
    data.settings.reviewTarget = next;
    _persist();
    notifyListeners();
  }

  void setNewTarget(int value) {
    final next = AppSettings.clampNewTarget(value);
    if (next == data.settings.newTarget) return;
    data.settings.newTarget = next;
    _persist();
    notifyListeners();
  }

  Future<void> resetLearning() async {
    final id = currentBook?.id;
    if (id == null) return;
    data = PersistedState(settings: data.settings);
    await store.clear(id);
    await store.save(id, data);
    notifyListeners();
  }

  Future<void> _persist() async {
    final id = currentBook?.id;
    if (id == null) return;
    try {
      await store.save(id, data);
    } catch (_) {
      // 本地存储失败不应阻断答题
    }
  }

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<DailyStat> last7Days() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      return data.daily[dayKey(d)] ?? DailyStat();
    });
  }
}
