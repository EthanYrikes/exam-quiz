import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidi_app/app.dart';
import 'package:jidi_app/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    state = AppState();
    await state.init();
  });

  testWidgets('JidiApp 启动后渲染今日温故首页', (tester) async {
    tester.view.devicePixelRatio = 3.0;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JidiApp(state: state));
    await tester.pump(const Duration(milliseconds: 800));

    expect(tester.takeException(), isNull);
    expect(find.text('今日温故'), findsOneWidget);
    expect(find.text('教材辨析'), findsOneWidget);
  });
}
