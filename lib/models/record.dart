import 'dart:convert';
import 'dart:math' as math;
import 'review.dart';

class QuestionRecord {
  QuestionRecord({
    this.attempts = 0,
    this.correct = 0,
    this.everWrong = false,
    this.lastCorrect,
    this.favorite = false,
    this.mastered = false,
    this.lastAt,
    this.dueAt,
    this.intervalDays = 0,
    this.ease = ReviewScheduler.defaultEase,
    this.reps = 0,
    this.lapses = 0,
    this.lastRatedDay,
    this.lastRating,
    this.suspended = false,
  });

  int attempts;
  int correct;
  bool everWrong;
  bool? lastCorrect;
  bool favorite;

  /// 旧字段，保留用于读取旧数据；新逻辑用 [suspended] 表示「熟知」
  bool mastered;
  DateTime? lastAt;

  // 记忆状态（SM-2 lite）
  DateTime? dueAt;
  double intervalDays;
  double ease;
  int reps;
  int lapses;
  DateTime? lastRatedDay;
  ReviewRating? lastRating;
  bool suspended;

  bool get wrongBook => everWrong && !suspended && !mastered;

  double get memoryStrength {
    if (suspended) return 1;
    return (intervalDays / 30).clamp(0.0, 1.0);
  }

  MemoryStatus status(DateTime now) {
    if (suspended || mastered) return MemoryStatus.suspended;
    if (attempts == 0) return MemoryStatus.fresh;
    if (dueAt != null && !dueAt!.isAfter(now)) return MemoryStatus.due;
    if (intervalDays >= 21 && reps >= 3) return MemoryStatus.mastered;
    return MemoryStatus.consolidating;
  }

  /// 只记统计，不调度；调度由 [applyReview] 负责。
  void apply({required bool isCorrect, required DateTime at}) {
    attempts += 1;
    if (isCorrect) {
      correct += 1;
    } else {
      everWrong = true;
    }
    lastCorrect = isCorrect;
    lastAt = at;
  }

  /// SM-2 lite：只有当天第一次反馈会影响长期间隔；
  /// 同一天后续反馈由复习队列处理，不再改长期计划。
  bool applyReview(ReviewRating rating, DateTime at) {
    final today = ReviewScheduler.startOfDay(at);
    if (lastRatedDay != null && ReviewScheduler.isSameDay(lastRatedDay!, today)) {
      return false;
    }
    lastRatedDay = today;
    lastRating = rating;
    lastAt = at;

    switch (rating) {
      case ReviewRating.again:
        intervalDays = 0;
        reps = 0;
        lapses += 1;
        ease = math.max(ReviewScheduler.minEase, ease - 0.2);
        dueAt = at;
        everWrong = true;
        lastCorrect = false;
        break;
      case ReviewRating.hard:
        final base = intervalDays <= 0 ? 1.0 : intervalDays;
        intervalDays = math.max(1.0, base * 1.2);
        ease = math.max(ReviewScheduler.minEase, ease - 0.15);
        reps = math.max(1, reps);
        dueAt = at.add(Duration(days: intervalDays.ceil()));
        lastCorrect = true;
        break;
      case ReviewRating.good:
        final interval = reps == 0
            ? 1
            : reps == 1
                ? 3
                : math.max(1, (intervalDays * ease).round());
        intervalDays = interval.toDouble();
        reps += 1;
        dueAt = at.add(Duration(days: interval));
        ease = math.min(ReviewScheduler.maxEase, ease + 0.02);
        lastCorrect = true;
        break;
    }
    return true;
  }

  Map<String, dynamic> toJson() => {
        'a': attempts,
        'c': correct,
        'w': everWrong,
        'l': lastCorrect,
        'f': favorite,
        'm': mastered,
        't': lastAt?.millisecondsSinceEpoch,
        'due': dueAt?.millisecondsSinceEpoch,
        'iv': intervalDays,
        'ease': ease,
        'reps': reps,
        'lapses': lapses,
        'lrd': lastRatedDay?.millisecondsSinceEpoch,
        'lr': lastRating?.name,
        'susp': suspended,
      };

  factory QuestionRecord.fromJson(Map<String, dynamic> json) {
    final attempts = (json['a'] as num?)?.toInt() ?? 0;
    final lastCorrect = json['l'] as bool?;
    final everWrong = json['w'] as bool? ?? false;
    final now = DateTime.now();
    final migratedDue = attempts == 0
        ? null
        : (lastCorrect == true ? now.add(const Duration(days: 3)) : now);
    final migratedInterval = attempts == 0 ? 0.0 : (lastCorrect == true ? 3.0 : 0.0);
    final lastRatingName = json['lr'] as String?;
    final matched = lastRatingName == null
        ? const <ReviewRating>[]
        : ReviewRating.values.where((r) => r.name == lastRatingName).toList();
    return QuestionRecord(
      attempts: attempts,
      correct: (json['c'] as num?)?.toInt() ?? 0,
      everWrong: everWrong,
      lastCorrect: lastCorrect,
      favorite: json['f'] as bool? ?? false,
      mastered: json['m'] as bool? ?? false,
      lastAt: json['t'] == null ? null : DateTime.fromMillisecondsSinceEpoch((json['t'] as num).toInt()),
      dueAt: json['due'] == null
          ? migratedDue
          : DateTime.fromMillisecondsSinceEpoch((json['due'] as num).toInt()),
      intervalDays: (json['iv'] as num?)?.toDouble() ?? migratedInterval,
      ease: (json['ease'] as num?)?.toDouble() ?? ReviewScheduler.defaultEase,
      reps: (json['reps'] as num?)?.toInt() ?? (attempts > 0 && lastCorrect == true ? 1 : 0),
      lapses: (json['lapses'] as num?)?.toInt() ?? (everWrong ? 1 : 0),
      lastRatedDay: json['lrd'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch((json['lrd'] as num).toInt()),
      lastRating: matched.isEmpty ? null : matched.first,
      suspended: json['susp'] as bool? ?? (json['m'] as bool? ?? false),
    );
  }
}

class DailyStat {
  DailyStat({this.answered = 0, this.correct = 0});
  int answered;
  int correct;
  double get accuracy => answered == 0 ? 0 : correct / answered;

  Map<String, dynamic> toJson() => {'a': answered, 'c': correct};
  factory DailyStat.fromJson(Map<String, dynamic> json) => DailyStat(
        answered: (json['a'] as num?)?.toInt() ?? 0,
        correct: (json['c'] as num?)?.toInt() ?? 0,
      );
}

class ExamRecord {
  ExamRecord({
    required this.at,
    required this.total,
    required this.correct,
    required this.seconds,
    required this.title,
  });

  final DateTime at;
  final int total;
  final int correct;
  final int seconds;
  final String title;

  double get score => total == 0 ? 0 : correct / total;
  int get points => (score * 100).round();

  Map<String, dynamic> toJson() => {
        'at': at.millisecondsSinceEpoch,
        'total': total,
        'correct': correct,
        'seconds': seconds,
        'title': title,
      };

  factory ExamRecord.fromJson(Map<String, dynamic> json) => ExamRecord(
        at: DateTime.fromMillisecondsSinceEpoch((json['at'] as num).toInt()),
        total: (json['total'] as num).toInt(),
        correct: (json['correct'] as num).toInt(),
        seconds: (json['seconds'] as num).toInt(),
        title: json['title'] as String? ?? '综合模考',
      );
}

class AppSettings {
  AppSettings({
    this.fontScale = 1.0,
    this.haptics = true,
    this.reviewTarget = 20,
    this.newTarget = 10,
  });

  static const reviewMin = 5;
  static const reviewMax = 100;
  static const newMin = 0;
  static const newMax = 50;

  static int clampReviewTarget(int value) => value.clamp(reviewMin, reviewMax).toInt();

  static int clampNewTarget(int value) => value.clamp(newMin, newMax).toInt();

  double fontScale;
  bool haptics;
  int reviewTarget;
  int newTarget;

  Map<String, dynamic> toJson() => {
        'fs': fontScale,
        'h': haptics,
        'rt': reviewTarget,
        'nt': newTarget,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        fontScale: (json['fs'] as num?)?.toDouble() ?? 1.0,
        haptics: json['h'] as bool? ?? true,
        reviewTarget: clampReviewTarget((json['rt'] as num?)?.toInt() ?? 20),
        newTarget: clampNewTarget((json['nt'] as num?)?.toInt() ?? 10),
      );
}

class PersistedState {
  PersistedState({
    Map<String, QuestionRecord>? records,
    Map<String, DailyStat>? daily,
    List<ExamRecord>? exams,
    AppSettings? settings,
    this.lastQuestionId,
  })  : records = records ?? {},
        daily = daily ?? {},
        exams = exams ?? [],
        settings = settings ?? AppSettings();

  Map<String, QuestionRecord> records;
  Map<String, DailyStat> daily;
  List<ExamRecord> exams;
  AppSettings settings;
  String? lastQuestionId;

  Map<String, dynamic> toJson() => {
        'v': 2,
        'records': records.map((k, v) => MapEntry(k, v.toJson())),
        'daily': daily.map((k, v) => MapEntry(k, v.toJson())),
        'exams': exams.map((e) => e.toJson()).toList(),
        'settings': settings.toJson(),
        'last': lastQuestionId,
      };

  factory PersistedState.fromJson(Map<String, dynamic> json) => PersistedState(
        records: (json['records'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, QuestionRecord.fromJson(v as Map<String, dynamic>)),
        ),
        daily: (json['daily'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, DailyStat.fromJson(v as Map<String, dynamic>)),
        ),
        exams: (json['exams'] as List<dynamic>? ?? [])
            .map((e) => ExamRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
        settings: json['settings'] == null
            ? AppSettings()
            : AppSettings.fromJson(json['settings'] as Map<String, dynamic>),
        lastQuestionId: json['last'] as String?,
      );

  String encode() => jsonEncode(toJson());
  factory PersistedState.decode(String s) => PersistedState.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
