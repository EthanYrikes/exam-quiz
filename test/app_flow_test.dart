import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidi_app/core/theme.dart';
import 'package:jidi_app/models/question.dart';
import 'package:jidi_app/models/record.dart';
import 'package:jidi_app/models/session.dart';
import 'package:jidi_app/screens/exam_screen.dart';
import 'package:jidi_app/screens/home_screen.dart';
import 'package:jidi_app/screens/practice_setup_screen.dart';
import 'package:jidi_app/screens/quiz_screen.dart';
import 'package:jidi_app/screens/result_screen.dart';
import 'package:jidi_app/screens/wrong_book_screen.dart';
import 'package:jidi_app/state/app_scope.dart';
import 'package:jidi_app/state/app_state.dart';
import 'package:jidi_app/widgets/option_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    state = AppState();
    await state.init();
  });

  Widget app(Widget home) => AppScope(
    state: state,
    child: MaterialApp(theme: JTheme.light, home: home),
  );

  /// 390 x 844 逻辑像素，3 倍 DPR，贴近真实手机。
  Future<void> usePhoneSize(WidgetTester tester) async {
    tester.view.devicePixelRatio = 3.0;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Question questionOf(QuestionType type, {bool withPage = false}) =>
      state.questions.firstWhere(
        (q) => q.type == type && (!withPage || (q.page?.isNotEmpty ?? false)),
      );

  Future<void> pumpQuiz(
    WidgetTester tester,
    List<Question> questions, {
    int startIndex = 0,
    String title = '练习',
  }) async {
    await usePhoneSize(tester);
    await tester.pumpWidget(
      app(
        QuizScreen(questions: questions, startIndex: startIndex, title: title),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tapOption(WidgetTester tester, Question q, String key) async {
    final index = q.effectiveOptions.indexWhere((o) => o.key == key);
    expect(index, isNonNegative, reason: '选项 $key 应存在于第 ${q.no} 题');
    final finder = find.byType(OptionTile).at(index);
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> settleFeedback(WidgetTester tester) async {
    // StampBurst 是 420ms 的一次性动画，不用 pumpAndSettle，避免撞上周期性 Timer。
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('题库与题型', () {
    test('题库：加载 305 题，三种题型数量与字段完整', () {
      expect(state.ready, isTrue);
      expect(state.loadError, isNull);
      expect(state.questions.length, 305);
      expect(state.questions.map((q) => q.id).toSet().length, 305);

      expect(state.repo.ofType(QuestionType.single).length, 157);
      expect(state.repo.ofType(QuestionType.multi).length, 74);
      expect(state.repo.ofType(QuestionType.judge).length, 74);

      // 判断题不应残留答题括号
      expect(
        state.questions.where((q) => q.isJudge && q.stem.contains('（　　）')),
        isEmpty,
      );

      // repository 按 单选 -> 多选 -> 判断、题型内按 no 排序。
      final typeOrder = state.questions.map((q) => q.type.index).toList();
      final sorted = List<int>.of(typeOrder)..sort();
      expect(typeOrder, orderedEquals(sorted));

      for (final q in state.questions) {
        expect(q.stem, isNotEmpty);
        expect(q.answerKeys, isNotEmpty, reason: q.id);
        if (q.isJudge) {
          expect(q.effectiveOptions.map((o) => o.text).toList(), [
            '正确',
            '错误',
          ], reason: q.id);
        } else {
          expect(
            q.effectiveOptions.length,
            greaterThanOrEqualTo(2),
            reason: q.id,
          );
          for (final key in q.answerKeyList) {
            expect(
              q.effectiveOptions.any((o) => o.key == key),
              isTrue,
              reason: '${q.id} 答案 $key 无对应选项',
            );
          }
        }
      }

      expect(state.continueIndex, 0);
      expect(state.continueQuestion, isNotNull);
    });

    test('解析：305 题全量加载，答案与题库一致', () {
      expect(state.explainedQuestions.length, 305);
      for (final q in state.questions) {
        final explanation = state.explanationOf(q);
        expect(explanation, isNotNull, reason: '缺少 ${q.id} 解析');
        expect(explanation!.answer, q.answer, reason: '${q.id} 解析答案不一致');
        expect(explanation.status, anyOf('verified', 'draft'), reason: '${q.id} 解析状态非法');
        expect(explanation.summary, isNotEmpty, reason: '${q.id} 缺少正确答案理由');
        if (q.isJudge) {
          expect(explanation.judge, isNotNull, reason: '${q.id} 缺少判断题辨析');
        } else {
          expect(explanation.options.length, q.effectiveOptions.length, reason: '${q.id} 选项解析不全');
        }
      }
      expect(state.explanationOf(state.questions.firstWhere((q) => q.id == 'J029'))!.status, 'draft');
    });

    testWidgets('题型标签：单选题/多选题/判断题显示在题目页', (tester) async {
      await usePhoneSize(tester);
      for (final type in QuestionType.values) {
        final q = questionOf(type);
        await tester.pumpWidget(
          app(
            QuizScreen(
              key: ValueKey('type-label-${type.name}'),
              questions: [q],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(type.label),
          findsWidgets,
          reason: '缺少 ${type.label} 标签',
        );
        if (type == QuestionType.multi) {
          expect(find.text('可多选'), findsOneWidget);
        }
        expect(find.text(q.stem), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });

    testWidgets('练习入口：显示总题量 305 与三种题型统计', (tester) async {
      await usePhoneSize(tester);
      await tester.pumpWidget(
        app(Scaffold(body: PracticeSetupScreen(onOpenTab: (_) {}))),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('共 305 题'), findsOneWidget);
      expect(find.text('157'), findsOneWidget);
      expect(find.text('74'), findsNWidgets(2));
      expect(find.text('全部'), findsOneWidget);
    });
  });

  group('单选题', () {
    testWidgets('答对后显示反馈、答案字母与教材页码', (tester) async {
      final q = questionOf(QuestionType.single, withPage: true);
      await pumpQuiz(tester, [q]);

      expect(find.text('单选题'), findsOneWidget);
      expect(find.text('教材 P${q.page}'), findsOneWidget);

      await tapOption(tester, q, q.answerKeys);
      await settleFeedback(tester);

      expect(find.text('回答正确'), findsOneWidget);
      expect(find.text('答案 ${q.answerKeys}'), findsOneWidget);
      // 题干区、反馈区各一处；有解析的题解析入口再显示一处。
      expect(find.text('教材 P${q.page}'), findsAtLeastNWidgets(2));
      expect(find.text('已自动收入错题本'), findsNothing);

      final rec = state.data.records[q.id]!;
      expect(rec.attempts, 1);
      expect(rec.correct, 1);
      expect(rec.lastCorrect, isTrue);
      expect(state.wrongCount, 0);
    });

    testWidgets('有解析的题可以打开教材辨析', (tester) async {
      final q = state.questions.firstWhere((q) => q.id == 'S001');
      await pumpQuiz(tester, [q]);

      await tapOption(tester, q, 'B');
      await settleFeedback(tester);
      expect(find.text('看解析'), findsOneWidget);

      await tester.tap(find.text('看解析'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('教材辨析'), findsWidgets);
      expect(find.textContaining('实现中华民族伟大复兴是近代以来'), findsOneWidget);
      expect(find.text('概念混淆'), findsWidgets);
      expect(find.textContaining('考点：中国梦的本质'), findsOneWidget);
      expect(find.textContaining('非官方解析'), findsOneWidget);
    });

    testWidgets('解析面板在 320dp 小屏不溢出', (tester) async {
      final q = state.questions.firstWhere((q) => q.id == 'S001');
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(app(QuizScreen(questions: [q], title: '练习')));
      await tester.pump(const Duration(milliseconds: 600));
      await tapOption(tester, q, 'B');
      await settleFeedback(tester);
      await tester.tap(find.text('看解析'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.text('教材辨析'), findsWidgets);
      expect(find.textContaining('非官方解析'), findsOneWidget);
    });

    testWidgets('判断题解析显示题干判断与错因', (tester) async {
      final q = state.questions.firstWhere((q) => q.id == 'J001');
      await pumpQuiz(tester, [q]);

      await tapOption(tester, q, q.answerKeys);
      await settleFeedback(tester);
      await tester.tap(find.text('看解析'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('题干错误'), findsWidgets);
      expect(find.text('顺序错位/张冠李戴'), findsOneWidget);
      expect(find.textContaining('第一个答案是让人民来监督政府'), findsOneWidget);
    });

    testWidgets('答错后显示正确答案并自动进入错题本', (tester) async {
      final q = questionOf(QuestionType.single, withPage: true);
      final wrongKey = q.effectiveOptions
          .map((o) => o.key)
          .firstWhere((key) => !q.answerKeyList.contains(key));
      await pumpQuiz(tester, [q]);

      await tapOption(tester, q, wrongKey);
      await settleFeedback(tester);

      expect(find.text('回答错误'), findsOneWidget);
      expect(find.text('正确答案 ${q.answerKeys}'), findsOneWidget);
      expect(find.text('已自动收入错题本'), findsOneWidget);
      expect(find.text(q.answerText), findsOneWidget);

      final rec = state.data.records[q.id]!;
      expect(rec.everWrong, isTrue);
      expect(rec.lastCorrect, isFalse);
      expect(state.wrongCount, 1);
      expect(state.wrongQuestions.single.id, q.id);
    });
  });

  group('多选题', () {
    testWidgets('漏选判错', (tester) async {
      final q = questionOf(QuestionType.multi);
      expect(q.answerKeyList.length, greaterThanOrEqualTo(2));

      await pumpQuiz(tester, [q]);
      expect(find.text('多选题'), findsWidgets);
      expect(find.text('可多选'), findsOneWidget);

      await tapOption(tester, q, q.answerKeyList.first);
      expect(find.text('已选 1 项'), findsOneWidget);

      await tester.tap(find.text('确认答案'));
      await tester.pump();
      await settleFeedback(tester);

      expect(find.text('回答错误'), findsOneWidget);
      expect(find.text('已自动收入错题本'), findsOneWidget);
      expect(state.data.records[q.id]!.lastCorrect, isFalse);
      expect(state.wrongCount, 1);
    });

    testWidgets('选齐全部正确选项才判对', (tester) async {
      final q = questionOf(QuestionType.multi);
      await pumpQuiz(tester, [q]);

      for (final key in q.answerKeyList) {
        await tapOption(tester, q, key);
      }
      expect(find.text('已选 ${q.answerKeyList.length} 项'), findsOneWidget);

      await tester.tap(find.text('确认答案'));
      await tester.pump();
      await settleFeedback(tester);

      expect(find.text('回答正确'), findsOneWidget);
      expect(find.text('已自动收入错题本'), findsNothing);
      final rec = state.data.records[q.id]!;
      expect(rec.attempts, 1);
      expect(rec.correct, 1);
      expect(state.wrongCount, 0);
    });
  });

  group('判断题', () {
    testWidgets('显示正确/错误两个选项，√ 映射为正确', (tester) async {
      final q = state.questions.firstWhere(
        (q) => q.isJudge && q.answer.trim() == '√',
      );
      await pumpQuiz(tester, [q]);

      expect(find.byType(OptionTile), findsNWidgets(2));
      expect(find.text('正确'), findsOneWidget);
      expect(find.text('错误'), findsOneWidget);
      expect(q.answerKeys, 'A');

      await tapOption(tester, q, 'A');
      await settleFeedback(tester);

      expect(find.text('回答正确'), findsOneWidget);
      expect(find.text('答案 √'), findsOneWidget);
      expect(state.data.records[q.id]!.correct, 1);
      expect(state.wrongCount, 0);
    });

    testWidgets('× 映射为错误选项', (tester) async {
      final q = state.questions.firstWhere(
        (q) => q.isJudge && q.answer.trim() != '√',
      );
      await pumpQuiz(tester, [q]);

      expect(q.answerKeys, 'B');
      expect(find.text('错误'), findsOneWidget);

      await tapOption(tester, q, 'B');
      await settleFeedback(tester);

      expect(find.text('回答正确'), findsOneWidget);
      expect(find.text('答案 ×'), findsOneWidget);
      expect(state.data.records[q.id]!.lastCorrect, isTrue);
    });
  });

  group('收藏与错题本', () {
    testWidgets('收藏切换后计数变化，并可从收藏列表读到', (tester) async {
      final q = questionOf(QuestionType.single);
      await usePhoneSize(tester);
      await tester.pumpWidget(app(QuizScreen(questions: [q])));
      await tester.pump();

      expect(state.favoriteCount, 0);
      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pump();
      expect(state.favoriteCount, 1);
      expect(state.recordOf(q).favorite, isTrue);
      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

      // 再点一次取消收藏。
      await tester.tap(find.byIcon(Icons.bookmark_rounded));
      await tester.pump();
      expect(state.favoriteCount, 0);
      expect(state.recordOf(q).favorite, isFalse);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);

      // 恢复收藏，进入收藏夹确认列表可读到。
      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pump();
      expect(state.favoriteCount, 1);

      await tester.pumpWidget(app(Scaffold(body: const WrongBookScreen())));
      await tester.pump();
      await tester.tap(find.text('收藏夹'));
      await tester.pump();

      expect(find.text('收藏'), findsOneWidget);
      expect(find.text(q.stem), findsOneWidget);
      expect(find.text('已收藏'), findsOneWidget);
      expect(find.text('正确答案 ${q.answerKeys}'), findsOneWidget);
    });

    testWidgets('错题本列表显示答错的题与正确答案', (tester) async {
      final q = questionOf(QuestionType.single, withPage: true);
      state.recordAnswer(q, false);

      await usePhoneSize(tester);
      await tester.pumpWidget(app(Scaffold(body: const WrongBookScreen())));
      await tester.pump();

      expect(find.text('错题本'), findsOneWidget);
      expect(find.text('待复习'), findsOneWidget);
      expect(find.text(q.stem), findsOneWidget);
      expect(find.text('正确答案 ${q.answerKeys}'), findsOneWidget);
      expect(find.text('教材 P${q.page}'), findsOneWidget);
      expect(state.wrongCount, 1);
    });
  });

  group('模拟考试', () {
    test('ExamSession：未答不计入正确数，但计入总分', () {
      final questions = state.questions.take(20).toList();
      final answers = <String, QuizAnswer>{
        for (var i = 0; i < 15; i++)
          questions[i].id: QuizAnswer(
            selected: questions[i].answerKeyList.toSet(),
            correct: true,
          ),
      };
      final session = ExamSession(
        questions: questions,
        answers: answers,
        startedAt: DateTime(2026, 11, 18, 9),
        seconds: 600,
        title: '综合模考 · 20 题',
      );

      expect(session.answeredCount, 15);
      expect(session.correctCount, 15);
      expect(session.accuracy, closeTo(0.75, 1e-9));
      expect(session.points, 75);

      final byTypeTotal = session.byType.values.fold<int>(
        0,
        (sum, v) => sum + v.$1,
      );
      final byTypeCorrect = session.byType.values.fold<int>(
        0,
        (sum, v) => sum + v.$2,
      );
      expect(byTypeTotal, 20);
      expect(byTypeCorrect, 15);
    });

    test('recordExam：未答按错误计入错题本，ExamRecord 分数正确', () {
      final questions = state.questions.take(20).toList();
      final results = <String, bool>{
        for (var i = 0; i < questions.length; i++) questions[i].id: i < 15,
      };

      state.recordExam(results);
      final now = DateTime.now();
      final daily = state.data.daily[AppState.dayKey(now)]!;

      expect(daily.answered, 20);
      expect(daily.correct, 15);
      expect(state.totalAttempts, 20);
      expect(state.totalCorrect, 15);
      expect(state.accuracy, closeTo(0.75, 1e-9));
      expect(state.wrongCount, 5);
      expect(state.wrongQuestions.length, 5);
      expect(
        state.wrongQuestions.map((q) => q.id).toSet(),
        questions.skip(15).map((q) => q.id).toSet(),
      );

      state.addExam(
        ExamRecord(
          at: now,
          total: 20,
          correct: 15,
          seconds: 600,
          title: '综合模考 · 20 题',
        ),
      );
      final exam = state.data.exams.first;
      expect(exam.total, 20);
      expect(exam.correct, 15);
      expect(exam.score, closeTo(0.75, 1e-9));
      expect(exam.points, 75);
      expect(exam.title, '综合模考 · 20 题');
    });

    testWidgets('考试界面：答一题后交卷，未答按错误计入', (tester) async {
      final questions = state.questions
          .where((q) => q.type == QuestionType.single)
          .take(2)
          .toList();
      await usePhoneSize(tester);
      await tester.pumpWidget(
        app(ExamScreen(questions: questions, minutes: 1, title: '综合模考 · 2 题')),
      );
      await tester.pump();

      expect(find.text('综合模考 · 2 题'), findsOneWidget);
      expect(find.text('第 1 / 2 题'), findsOneWidget);

      final first = questions.first;
      await tapOption(tester, first, first.answerKeys);
      await tester.tap(find.text('下一题'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('第 2 / 2 题'), findsOneWidget);

      // 第二题不作答，直接交卷。
      await tester.tap(find.text('交卷'));
      await tester.pumpAndSettle();
      expect(find.text('确认交卷？'), findsOneWidget);
      expect(find.textContaining('还有 1 题未作答'), findsOneWidget);

      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('交卷')),
      );
      await tester.pumpAndSettle();

      expect(find.text('成绩'), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
      expect(find.text('未及格'), findsOneWidget);

      expect(state.data.exams, hasLength(1));
      expect(state.data.exams.first.total, 2);
      expect(state.data.exams.first.correct, 1);
      expect(state.data.exams.first.points, 50);
      expect(state.wrongCount, 1);
      expect(state.wrongQuestions.single.id, questions.last.id);
    });

    testWidgets('成绩页：得分、评级与未答统计', (tester) async {
      final questions = state.questions.take(20).toList();
      final answers = <String, QuizAnswer>{
        for (var i = 0; i < 15; i++)
          questions[i].id: QuizAnswer(
            selected: questions[i].answerKeyList.toSet(),
            correct: true,
          ),
      };
      final session = ExamSession(
        questions: questions,
        answers: answers,
        startedAt: DateTime(2026, 11, 18, 9),
        seconds: 600,
        title: '综合模考 · 20 题',
      );

      await usePhoneSize(tester);
      await tester.pumpWidget(app(ResultScreen(session: session)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('综合模考 · 20 题'), findsOneWidget);
      expect(find.text('75'), findsOneWidget);
      expect(find.text('及格'), findsOneWidget);
      expect(find.text('答对'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('答错'), findsOneWidget);
      expect(find.text('未答'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    });
  });

  group('持久化', () {
    test('答题记录、收藏与模考成绩在重启后保留', () async {
      final q = questionOf(QuestionType.single);
      final at = DateTime(2026, 11, 18, 9, 30);

      state.recordAnswer(q, true, at: at);
      state.toggleFavorite(q);
      state.addExam(
        ExamRecord(
          at: at,
          total: 20,
          correct: 15,
          seconds: 600,
          title: '综合模考 · 20 题',
        ),
      );
      // _persist 是 fire-and-forget，等共享偏好完成一次写入。
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final restarted = AppState();
      await restarted.init();
      expect(restarted.ready, isTrue);
      expect(restarted.loadError, isNull);

      final rec = restarted.data.records[q.id]!;
      expect(rec.attempts, 1);
      expect(rec.correct, 1);
      expect(rec.lastCorrect, isTrue);
      expect(rec.lastAt, at);
      expect(restarted.data.lastQuestionId, q.id);
      expect(restarted.favoriteCount, 1);
      expect(restarted.favoriteQuestions.single.id, q.id);
      expect(restarted.data.exams.single.points, 75);

      final daily = restarted.data.daily[AppState.dayKey(at)]!;
      expect(daily.answered, 1);
      expect(daily.correct, 1);
    });
  });

  group('连续学习', () {
    test('连续三天有作答时 streak 为 3，last7Days 对齐', () {
      final now = DateTime.now();
      final questions = state.questions.take(3).toList();

      state.recordAnswer(questions[0], true, at: now);
      state.recordAnswer(
        questions[1],
        true,
        at: now.subtract(const Duration(days: 1)),
      );
      state.recordAnswer(
        questions[2],
        false,
        at: now.subtract(const Duration(days: 2)),
      );

      expect(state.streak, 3);
      expect(state.today.answered, 1);
      expect(state.today.correct, 1);

      final days = state.last7Days();
      expect(days.length, 7);
      expect(days[6].answered, 1);
      expect(days[6].correct, 1);
      expect(days[5].answered, 1);
      expect(days[4].answered, 1);
      expect(days[3].answered, 0);
      expect(days[0].answered, 0);
    });

    test('今天未作答但昨天有记录时，streak 从昨天起算', () {
      final now = DateTime.now();
      final q = questionOf(QuestionType.single);

      state.recordAnswer(q, true, at: now.subtract(const Duration(days: 1)));

      expect(state.streak, 1);
      final days = state.last7Days();
      expect(days[5].answered, 1);
      expect(days[6].answered, 0);
    });

    test('中断一天后 streak 重新起算', () {
      final now = DateTime.now();
      final questions = state.questions.take(2).toList();

      state.recordAnswer(
        questions[0],
        true,
        at: now.subtract(const Duration(days: 2)),
      );
      expect(state.streak, 0);

      state.recordAnswer(questions[1], true, at: now);
      expect(state.streak, 1);
      expect(state.last7Days()[4].answered, 1);
    });
  });

  group('小屏适配', () {
    testWidgets('320dp 首页不溢出', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(app(HomeScreen(onOpenTab: (_) {})));
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
    });
  });

  group('交卷路由与单题详情', () {
    testWidgets('答题卡内交卷后，成绩页替换考试页，返回不会回到死考试页', (tester) async {
      final questions = state.questions.take(20).toList();
      await usePhoneSize(tester);
      await tester.pumpWidget(app(ExamScreen(
        questions: questions,
        minutes: 30,
        title: '综合模考 · 20 题',
      )));
      await tester.pump();

      await tester.tap(find.text('答题卡'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.text('交卷并评阅'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('交卷'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.byType(ExamScreen), findsNothing);
    });

    testWidgets('收藏/错题单题详情只显示参考答案，不冒充未作答判题', (tester) async {
      final q = questionOf(QuestionType.single, withPage: true);
      await usePhoneSize(tester);
      await tester.pumpWidget(app(QuizScreen(
        questions: [q],
        title: '题目回顾',
        review: true,
      )));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('参考答案'), findsOneWidget);
      expect(find.text('本题未作答'), findsNothing);
      expect(find.text('已自动收入错题本'), findsNothing);
      expect(find.text('返回'), findsOneWidget);
    });
  });
}
