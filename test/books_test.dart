import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidi_app/core/theme.dart';
import 'package:jidi_app/data/book_repository.dart';
import 'package:jidi_app/models/book.dart';
import 'package:jidi_app/models/record.dart';
import 'package:jidi_app/screens/settings_screen.dart';
import 'package:jidi_app/screens/book_shelf_screen.dart';
import 'package:jidi_app/state/app_scope.dart';
import 'package:jidi_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _asset = 'assets/books/xi_gai_lun.json';

Book _book(String id, String title) => Book(
      id: id,
      title: title,
      shortTitle: title,
      subtitle: '测试版',
      publisher: '测试出版社',
      edition: '第 1 版',
      isbn: '978-0-00-000000-0',
      pages: 300,
      seal: '测',
      questionCount: 305,
      description: '测试用书目',
      asset: _asset,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    state = AppState();
    await state.init();
  });

  group('每日学习量', () {
    test('自定义数量支持任意整数，并夹在安全范围内', () async {
      state.setReviewTarget(37);
      state.setNewTarget(23);
      expect(state.reviewTarget, 37);
      expect(state.newTarget, 23);

      state.setReviewTarget(999);
      state.setReviewTarget(1);
      state.setNewTarget(-5);
      state.setNewTarget(999);
      expect(state.reviewTarget, AppSettings.reviewMin);
      expect(state.newTarget, AppSettings.newMax);

      state.setReviewTarget(42);
      state.setNewTarget(0);
      expect(state.reviewTarget, 42);
      expect(state.newTarget, 0);
    });

    test('旧版本保存的超范围数量会在读取时纠正', () {
      final settings = AppSettings.fromJson({'rt': 999, 'nt': -3});
      expect(settings.reviewTarget, AppSettings.reviewMax);
      expect(settings.newTarget, AppSettings.newMin);

      final legacy = AppSettings.fromJson({});
      expect(legacy.reviewTarget, 20);
      expect(legacy.newTarget, 10);
    });

    testWidgets('设置页可以点数字直接输入，并拦截非法值', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(theme: JTheme.light, home: const SettingsScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      final value = find.byKey(const Key('review-target-value'));
      await tester.ensureVisible(value);
      await tester.tap(value);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), '999');
      await tester.tap(find.text('确定'));
      await tester.pump();
      expect(find.textContaining('请输入'), findsOneWidget);
      expect(state.reviewTarget, 20);

      await tester.enterText(find.byType(TextField), '42');
      await tester.tap(find.text('确定'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.reviewTarget, 42);
      expect(find.text('42 题'), findsOneWidget);
    });

    testWidgets('加减按钮按 5 题步进，且不会越过边界', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(theme: JTheme.light, home: const SettingsScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      final plus = find.byKey(const Key('new-target-plus'));
      await tester.ensureVisible(plus);
      await tester.tap(plus);
      await tester.pump();
      expect(state.newTarget, 15);

      final minus = find.byKey(const Key('new-target-minus'));
      await tester.tap(minus);
      await tester.pump();
      expect(state.newTarget, 10);
    });
  });

  group('书架与多书数据', () {
    test('切换书目后，练习、错题、收藏和计划互不串数据', () async {
      SharedPreferences.setMockInitialValues({});
      final books = [_book('book_a', '甲书'), _book('book_b', '乙书')];
      final state = AppState(bookRepository: BookRepository.fromBooks(books));
      await state.init();

      expect(state.currentBook?.id, 'book_a');
      expect(state.questions.length, 305);

      final first = state.questions.first;
      state.recordAnswer(first, false);
      state.toggleFavorite(first);
      await pumpEventQueue();
      expect(state.answeredCount, 1);
      expect(state.wrongCount, 1);
      expect(state.favoriteCount, 1);

      state.setReviewTarget(37);
      state.setNewTarget(23);

      await state.switchBook(books[1]);
      expect(state.currentBook?.id, 'book_b');
      expect(state.answeredCount, 0);
      expect(state.wrongCount, 0);
      expect(state.favoriteCount, 0);
      expect(state.recordOfId(first.id).attempts, 0);
      // 学习计划属于全局设置，换书后保留
      expect(state.reviewTarget, 37);
      expect(state.newTarget, 23);

      final second = state.questions[1];
      state.recordAnswer(second, true);
      await pumpEventQueue();
      expect(state.answeredCount, 1);

      await state.switchBook(books[0]);
      expect(state.currentBook?.id, 'book_a');
      expect(state.answeredCount, 1);
      expect(state.recordOfId(first.id).attempts, 1);
      expect(state.recordOfId(second.id).attempts, 0);
      expect(state.wrongCount, 1);
      expect(state.favoriteCount, 1);
      expect(state.reviewTarget, 37);
    });

    test('上次读的书在重启后恢复', () async {
      SharedPreferences.setMockInitialValues({});
      final books = [_book('book_a', '甲书'), _book('book_b', '乙书')];
      final first = AppState(bookRepository: BookRepository.fromBooks(books));
      await first.init();
      await first.switchBook(books[1]);

      final restarted = AppState(bookRepository: BookRepository.fromBooks(books));
      await restarted.init();
      expect(restarted.currentBook?.id, 'book_b');
    });

    test('旧版单书数据迁移到《概论》书目', () async {
      SharedPreferences.setMockInitialValues({
        'jidi_state_v1': '{"records":{"S001":{"a":3,"c":2}},"settings":{"rt":30,"nt":5}}',
      });
      final state = AppState();
      await state.init();

      expect(state.currentBook?.id, 'xi_gai_lun');
      expect(state.answeredCount, 1);
      expect(state.recordOfId('S001').attempts, 3);
      expect(state.reviewTarget, 30);
      expect(state.newTarget, 5);
    });

    testWidgets('书架在 320dp 小屏不溢出', (tester) async {
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(theme: JTheme.light, home: const BookShelfScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.takeException(), isNull);
      expect(find.text('书架'), findsOneWidget);
      expect(find.text('习近平新时代中国特色社会主义思想概论'), findsOneWidget);
    });

    test('清空《概论》记录后，旧版数据不会在重启时迁回', () async {
      SharedPreferences.setMockInitialValues({
        'jidi_state_v1': '{"records":{"S001":{"a":3,"c":2}}}',
      });
      final first = AppState();
      await first.init();
      expect(first.answeredCount, 1);

      await first.resetLearning();
      expect(first.answeredCount, 0);

      final restarted = AppState();
      await restarted.init();
      expect(restarted.answeredCount, 0);
    });
  });
}
