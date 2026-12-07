import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tokens.dart';

class JTheme {
  static ThemeData get light {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.light, fontFamily: JText.sans);
    return base.copyWith(
      scaffoldBackgroundColor: JColor.paper,
      canvasColor: JColor.paper,
      colorScheme: const ColorScheme.light(
        primary: JColor.verm,
        onPrimary: JColor.white,
        secondary: JColor.bamboo,
        surface: JColor.paper,
        onSurface: JColor.ink,
        error: JColor.verm,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      dividerColor: JColor.line,
      appBarTheme: const AppBarTheme(
        backgroundColor: JColor.paper,
        foregroundColor: JColor.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: JColor.verm,
        selectionColor: JColor.verm.withValues(alpha: 0.18),
        selectionHandleColor: JColor.verm,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: _JidiTransitionBuilder(),
        TargetPlatform.windows: _JidiTransitionBuilder(),
        TargetPlatform.iOS: _JidiTransitionBuilder(),
      }),
    );
  }
}

class _JidiTransitionBuilder extends PageTransitionsBuilder {
  const _JidiTransitionBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.025), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}
