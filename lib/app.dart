import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'core/tokens.dart';
import 'screens/root_shell.dart';
import 'screens/splash_screen.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';

class JidiApp extends StatelessWidget {
  const JidiApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'EXAM',
        debugShowCheckedModeBanner: false,
        theme: JTheme.light,
        builder: (context, child) {
          final s = AppScope.of(context);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(s.data.settings.fontScale.clamp(0.9, 1.4)),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const _Bootstrap(),
      ),
    );
  }
}

class _Bootstrap extends StatelessWidget {
  const _Bootstrap();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.ready) return const RootShell();
    return SplashScreen(error: state.loadError, onRetry: state.init);
  }
}

class AppPalette {
  static const background = JColor.paper;
}
