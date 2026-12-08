import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidi_app/core/theme.dart';
import 'package:jidi_app/models/question.dart';
import 'package:jidi_app/models/record.dart';
import 'package:jidi_app/models/review.dart';
import 'package:jidi_app/screens/review_session_screen.dart';
import 'package:jidi_app/state/app_scope.dart';
import 'package:jidi_app/state/app_state.dart';
import 'package:jidi_app/widgets/option_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SM-2 lite 调度', () {
    test('认识：1 天 → 3 天 → 按 ease 增长', () {
      final r = QuestionRecord();
      final d1 = DateTime(2026, 3, 1, 9);
      expect(r.applyReview(ReviewRating.good, d1), isTrue);
      expect(r.intervalDays, 1);
      expect(r.reps, 1);
      expect(r.dueAt, d1.add(const Duration(days: 1)));

      // 同一天再次反馈不改变长期计划
      expect(r.applyReview(ReviewRating.again, d1.add(const Duration(hours: 2))), isFalse);
      expect(r.intervalDays, 1);
      expect(r.reps, 1);

      final d2 = d1.add(const Duration(days: 1));
      expect(r.applyReview(ReviewRating.good, d2), isTrue);
      expect(r.intervalDays, 3);
      expect(r.reps, 2);

      final d3 = d2.add(const Duration(days: 3));
      expect(r.applyReview(ReviewRating.good, d3), isTrue);
      expect(r.intervalDays, greaterThanOrEqualTo(7));
      expect(r.reps, 3);
    });

    test('忘记：当天到期、lapse +1、ease 降低', () {
      final r = QuestionRecord(intervalDays: 7, ease: 2.3, reps: 3);
      final now = DateTime(2026, 3, 1, 9);
      expect(r.applyReview(ReviewRating.again, now), isTrue);
      expect(r.intervalDays, 0);
      expect(r.reps, 0);
      expect(r.lapses, 1);
      expect(r.everWrong, isTrue);
      expect(r.dueAt, now);
      expect(r.ease, closeTo(2.1, 0.001));
    });

    test('模糊：短间隔增长，且当天可再出现', () {
      final r = QuestionRecord(intervalDays: 0, ease: 2.3, reps: 0);
      final now = DateTime(2026, 3, 1, 9);
      expect(r.applyReview(ReviewRating.hard, now), isTrue);
      expect(r.intervalDays, closeTo(1.2, 0.001));
      expect(r.reps, 1);
      expect(r.dueAt!.isAfter(now), isTrue);
    });

    test('答对不再清空错题历史；只有熟知才退出', () {
      final r = QuestionRecord();
      r.apply(isCorrect: false, at: DateTime(2026, 3, 1));
      expect(r.wrongBook, isTrue);
      r.apply(isCorrect: true, at: DateTime(2026, 3, 1, 10));
      expect(r.wrongBook, isTrue);
      r.suspended = true;
      expect(r.wrongBook, isFalse);
      expect(r.status(DateTime(2026, 3, 2)), MemoryStatus.suspended);
    });
  });

  group('旧数据迁移', () {
    test('旧错题迁移为今天到期', () {
      final r = QuestionRecord.fromJson({
        'a': 3,
        'c': 2,
        'w': true,
        'l': false,
        'f': false,
        'm': false,
        't': DateTime(2026, 2, 1).millisecondsSinceEpoch,
      });
      expect(r.attempts, 3);
      expect(r.lapses, 1);
      expect(r.intervalDays, 0);
      expect(r.suspended, isFalse);
      expect(r.dueAt, isNotNull);
    });

    test('旧熟知/已掌握迁移为 suspended', () {
      final r = QuestionRecord.fromJson({
        'a': 2,
        'c': 2,
        'w': false,
        'l': true,
        'm': true,
      });
      expect(r.suspended, isTrue);
      expect(r.status(DateTime.now()), MemoryStatus.suspended);
    });

    test('全新记录没有到期时间', () {
      final r = QuestionRecord.fromJson({});
      expect(r.attempts, 0);
      expect(r.dueAt, isNull);
      expect(r.status(DateTime.now()), MemoryStatus.fresh);
    });
  });

  group('今日队列', () {
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      state = AppState();
      await state.init();
    });

    test('到期多时自动减少新学', () {
      final qs = state.questions;
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      for (var i = 0; i < 3; i++) {
        state.data.records[qs[i].id] = QuestionRecord(
          attempts: 1,
          dueAt: yesterday,
          intervalDays: 1,
          ease: 2.3,
        );
      }
      state.data.settings.reviewTarget = 2;
      state.data.settings.newTarget = 5;

      expect(state.dueTotal, 3);
      expect(state.plannedReviewCount, 2);
      // 3 到期 - 2 目标 = 1 个溢出，5 - 1 = 4 个新学
      expect(state.plannedNewCount, 4);
      expect(state.todayQuestions.length, 6);
    });

    test('只按到期 + 新学组队，已排到未来的不进来', () {
      final qs = state.questions;
      state.data.records[qs[0].id] = QuestionRecord(
        attempts: 1,
        dueAt: DateTime.now().add(const Duration(days: 3)),
        intervalDays: 3,
        ease: 2.3,
      );
      state.data.records[qs[1].id] = QuestionRecord(
        attempts: 1,
        dueAt: DateTime.now().subtract(const Duration(minutes: 1)),
        intervalDays: 1,
        ease: 2.3,
      );
      state.data.settings.reviewTarget = 20;
      state.data.settings.newTarget = 10;

      final ids = state.todayQuestions.map((q) => q.id).toList();
      expect(ids.contains(qs[1].id), isTrue);
      expect(ids.contains(qs[0].id), isFalse);
    });
  });

  group('今日温故界面', () {
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      state = AppState();
      await state.init();
    });

    Question single() => state.questions.firstWhere(
          (q) => q.type == QuestionType.single && q.answerKeyList.length == 1,
        );

    Future<void> pump(WidgetTester tester, List<Question> questions) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(AppScope(
        state: state,
        child: MaterialApp(
          theme: JTheme.light,
          home: ReviewSessionScreen(questions: questions),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('答对后点「认识」，进入完成页并写入 1 天间隔', (tester) async {
      final q = single();
      await pump(tester, [q]);
      final index = q.effectiveOptions.indexWhere((o) => q.answerKeyList.contains(o.key));
      await tester.tap(find.byType(OptionTile).at(index));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('回答正确'), findsOneWidget);
      expect(find.text('认识'), findsOneWidget);
      await tester.tap(find.text('认识'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('今日温故完成'), findsOneWidget);
      final r = state.data.records[q.id]!;
      expect(r.intervalDays, 1);
      expect(r.reps, 1);
      expect(r.dueAt, isNotNull);
    });

    testWidgets('答错后点「忘记」，本题会再见一次', (tester) async {
      final q = single();
      await pump(tester, [q]);
      final wrongKey = q.effectiveOptions
          .map((o) => o.key)
          .firstWhere((key) => !q.answerKeyList.contains(key));
      final index = q.effectiveOptions.indexWhere((o) => o.key == wrongKey);
      await tester.tap(find.byType(OptionTile).at(index));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('回答错误'), findsOneWidget);
      await tester.tap(find.text('忘记'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // 已经重新插回队列，显示“再见一次”
      expect(find.textContaining('再见一次'), findsOneWidget);
      expect(find.text('今日温故完成'), findsNothing);

      final correctIndex = q.effectiveOptions.indexWhere((o) => q.answerKeyList.contains(o.key));
      await tester.tap(find.byType(OptionTile).at(correctIndex));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('认识'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('今日温故完成'), findsOneWidget);
    });
    testWidgets('评题页可以打开教材辨析', (tester) async {
      final q = state.questions.firstWhere((q) => q.id == 'S001');
      await pump(tester, [q]);
      final index = q.effectiveOptions.indexWhere((o) => q.answerKeyList.contains(o.key));
      await tester.tap(find.byType(OptionTile).at(index));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('看解析'), findsOneWidget);
      await tester.tap(find.text('看解析'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('教材辨析'), findsWidgets);
      expect(find.textContaining('中国梦的本质'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('错题本记忆状态', () {
    test('答对后仍留在错题本，只有熟知才退出', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.init();
      final q = state.questions.firstWhere((q) => q.type == QuestionType.single);
      state.recordAnswer(q, false);
      state.recordAnswer(q, true);

      expect(state.wrongCount, 1);
      expect(state.wrongQuestions.single.id, q.id);
      expect(state.recordOf(q).status(DateTime.now()), isNot(MemoryStatus.suspended));

      state.setSuspended(q, true);
      expect(state.wrongCount, 0);
      expect(state.recordOf(q).status(DateTime.now()), MemoryStatus.suspended);
    });
  });
}
