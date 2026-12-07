import 'package:flutter/material.dart';
import '../widgets/nav_bar.dart';
import '../widgets/paper.dart';
import 'home_screen.dart';
import 'practice_setup_screen.dart';
import 'stats_screen.dart';
import 'wrong_book_screen.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  void _go(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        body: PaperBackground(
          child: IndexedStack(
            index: _index,
            children: [
              HomeScreen(onOpenTab: _go),
              PracticeSetupScreen(onOpenTab: _go),
              const WrongBookScreen(),
              const StatsScreen(),
            ],
          ),
        ),
        bottomNavigationBar: JidiNavBar(index: _index, onChanged: _go),
      ),
    );
  }
}
