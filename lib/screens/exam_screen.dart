import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../models/record.dart';
import '../models/session.dart';
import '../state/app_scope.dart';
import '../widgets/answer_sheet.dart';
import '../widgets/bits.dart';
import '../widgets/option_tile.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'result_screen.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({
    super.key,
    required this.questions,
    required this.minutes,
    required this.title,
  });

  final List<Question> questions;
  final int minutes;
  final String title;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> with WidgetsBindingObserver {
  late final PageController _pageController;
  late final DateTime _deadline;
  late final DateTime _startedAt;
  Timer? _timer;
  int _index = 0;
  final Map<String, QuizAnswer> _answers = {};
  final Set<String> _flagged = {};
  bool _submitting = false;

  int get _remaining => math.max(0, _deadline.difference(DateTime.now()).inSeconds);

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _deadline = _startedAt.add(Duration(minutes: widget.minutes));
    _pageController = PageController();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remaining <= 0) {
        t.cancel();
        _finish(auto: true);
      } else {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      if (_remaining <= 0) {
        _finish(auto: true);
      } else {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Question get _q => widget.questions[_index];

  Set<String> get _selected => _answers[_q.id]?.selected ?? {};

  void _select(String key) {
    final q = _q;
    final current = Set.of(_selected);
    if (q.isMulti) {
      if (!current.add(key)) current.remove(key);
    } else {
      current
        ..clear()
        ..add(key);
    }
    setState(() {
      if (current.isEmpty) {
        _answers.remove(q.id);
      } else {
        _answers[q.id] = QuizAnswer(selected: current, correct: q.isCorrect(current));
      }
    });
    final s = AppScope.read(context);
    if (s.data.settings.haptics) HapticFeedback.selectionClick();
  }

  void _toggleFlag() {
    setState(() {
      if (!_flagged.add(_q.id)) _flagged.remove(_q.id);
    });
  }

  void _goTo(int i) {
    if (i < 0 || i >= widget.questions.length) return;
    _pageController.animateToPage(i, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
  }

  Future<void> _confirmExit() async {
    if (_submitting) return;
    final ok = await showJidiConfirm(
      context,
      title: '退出考试？',
      message: '本次作答将不会保存，成绩也不会记入统计。',
      confirmLabel: '退出',
      cancelLabel: '继续作答',
      danger: true,
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmSubmit() async {
    if (_submitting) return;
    final unanswered = widget.questions.length - _answers.length;
    final flagged = _flagged.length;
    final detail = [
      if (unanswered > 0) '还有 $unanswered 题未作答',
      if (flagged > 0) '$flagged 题已标记待查',
      if (unanswered == 0 && flagged == 0) '所有题目均已作答',
    ].join('；');
    final ok = await showJidiConfirm(
      context,
      title: '确认交卷？',
      message: '$detail。交卷后将立刻评阅，不能再修改答案。',
      confirmLabel: '交卷',
      cancelLabel: '再检查',
    );
    if (ok) _finish();
  }

  void _finish({bool auto = false}) {
    if (_submitting) return;
    _submitting = true;
    _timer?.cancel();
    // 先清掉可能还开着的答题卡/确认弹窗，确保成绩页直接替换考试页，
    // 否则返回键会退回到一个 _submitting=true 的“死”考试页。
    final nav = Navigator.of(context);
    nav.popUntil((route) {
      final name = route.settings.name;
      return name != '/answer-sheet' && name != '/confirm';
    });
    final seconds = math.min(widget.minutes * 60, DateTime.now().difference(_startedAt).inSeconds);
    final session = ExamSession(
      questions: widget.questions,
      answers: Map.of(_answers),
      startedAt: _startedAt,
      seconds: seconds,
      title: widget.title,
    );
    final state = AppScope.read(context);
    state.recordExam({
      for (final q in widget.questions) q.id: session.answers[q.id]?.correct == true,
    });
    state.addExam(ExamRecord(
      at: DateTime.now(),
      total: widget.questions.length,
      correct: session.correctCount,
      seconds: seconds,
      title: widget.title,
    ));
    nav.pushReplacement(MaterialPageRoute(
      builder: (_) => ResultScreen(session: session, autoSubmitted: auto),
    ));
  }

  void _openSheet() {
    showJidiSheet<void>(
      context,
      routeSettings: const RouteSettings(name: '/answer-sheet'),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.min(MediaQuery.sizeOf(context).height * 0.72, 600)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x4, JSpace.x5, JSpace.x4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text('答题卡', style: JText.h2),
                  const Spacer(),
                  Text(
                    '已答 ${_answers.length} · 未答 ${widget.questions.length - _answers.length}',
                    style: JText.sansStyle(size: 11.5, color: JColor.ink3),
                  ),
                ],
              ),
              const SizedBox(height: JSpace.x2),
              const Align(alignment: Alignment.centerLeft, child: SheetLegend()),
              const SizedBox(height: JSpace.x4),
              Flexible(
                child: SingleChildScrollView(
                  child: AnswerSheetGrid(
                    questions: widget.questions,
                    flagged: _flagged,
                    stateOf: (q, i) {
                      if (i == _index) return SheetCellState.current;
                      return _answers.containsKey(q.id) ? SheetCellState.answered : SheetCellState.unanswered;
                    },
                    onTap: (i) {
                      Navigator.of(context).pop();
                      _goTo(i);
                    },
                  ),
                ),
              ),
              const SizedBox(height: JSpace.x3),
              SealButton(label: '交卷并评阅', onPressed: _confirmSubmit),
            ],
          ),
        ),
      ),
    );
  }

  String get _timeText {
    final r = _remaining;
    final h = r ~/ 3600;
    final m = (r % 3600) ~/ 60;
    final s = r % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final urgent = _remaining <= 60;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: JColor.paper,
        body: PaperBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: JSpace.x2),
                  child: Row(
                    children: [
                      BarAction(icon: Icons.close_rounded, onTap: _confirmExit),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(widget.title, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1.2), maxLines: 1),
                            const SizedBox(height: 2),
                            Text('第 ${_index + 1} / ${widget.questions.length} 题', style: JText.serifStyle(size: 14, weight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: urgent ? JColor.verm : JColor.lineStrong),
                          borderRadius: BorderRadius.circular(JRadius.xs),
                          color: urgent ? JColor.vermSoft.withValues(alpha: 0.5) : Colors.transparent,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.schedule_rounded, size: 13, color: urgent ? JColor.verm : JColor.ink2),
                            const SizedBox(width: 4),
                            Text(
                              _timeText,
                              style: JText.serifStyle(
                                size: 14,
                                weight: FontWeight.w600,
                                color: urgent ? JColor.verm : JColor.ink,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: JSpace.x2),
                    ],
                  ),
                ),
                JidiProgress(value: (_index + 1) / widget.questions.length, height: 2),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: widget.questions.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      final item = widget.questions[i];
                      final selected = _answers[item.id]?.selected ?? const <String>{};
                      return _ExamQuestion(
                        question: item,
                        index: i,
                        selected: selected,
                        flagged: _flagged.contains(item.id),
                        onTap: (key) {
                          if (i == _index) _select(key);
                        },
                        onFlag: _toggleFlag,
                      );
                    },
                  ),
                ),
                _ExamBar(
                  index: _index,
                  total: widget.questions.length,
                  hasPrev: _index > 0,
                  isLast: _index == widget.questions.length - 1,
                  onPrev: () => _goTo(_index - 1),
                  onNext: () => _goTo(_index + 1),
                  onSheet: _openSheet,
                  onSubmit: _confirmSubmit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExamQuestion extends StatelessWidget {
  const _ExamQuestion({
    required this.question,
    required this.index,
    required this.selected,
    required this.flagged,
    required this.onTap,
    required this.onFlag,
  });

  final Question question;
  final int index;
  final Set<String> selected;
  final bool flagged;
  final ValueChanged<String> onTap;
  final VoidCallback onFlag;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x4, JSpace.x5, JSpace.x7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeTag(type: question.type),
              const SizedBox(width: JSpace.x2),
              if (question.isMulti)
                Text('可多选', style: JText.sansStyle(size: 11.5, color: JColor.gold, letterSpacing: 1)),
              const Spacer(),
              Pressable(
                onTap: onFlag,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    border: Border.all(color: flagged ? JColor.gold : JColor.line),
                    color: flagged ? JColor.goldSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(JRadius.xs),
                  ),
                  child: Row(
                    children: [
                      Icon(flagged ? Icons.flag_rounded : Icons.flag_outlined, size: 12, color: flagged ? JColor.gold : JColor.ink3),
                      const SizedBox(width: 3),
                      Text(flagged ? '已标记' : '标记', style: JText.sansStyle(size: 11, color: flagged ? JColor.gold : JColor.ink3)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: JSpace.x5),
          Text(question.stem, style: JText.stem),
          const SizedBox(height: JSpace.x5),
          ...question.effectiveOptions.map(
            (o) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OptionTile(
                option: o,
                state: selected.contains(o.key) ? OptionState.selected : OptionState.normal,
                multi: question.isMulti,
                displayKey: question.isJudge ? (o.key == 'A' ? '√' : '×') : null,
                onTap: () => onTap(o.key),
              ),
            ),
          ),
          const SizedBox(height: JSpace.x4),
          Center(
            child: Text('— ${index + 1} —', style: JText.serifStyle(size: 11, color: JColor.ink4, letterSpacing: 1)),
          ),
        ],
      ),
    );
  }
}

class _ExamBar extends StatelessWidget {
  const _ExamBar({
    required this.index,
    required this.total,
    required this.hasPrev,
    required this.isLast,
    required this.onPrev,
    required this.onNext,
    required this.onSheet,
    required this.onSubmit,
  });

  final int index;
  final int total;
  final bool hasPrev;
  final bool isLast;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onSheet;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: JColor.paperCard,
        border: Border(top: BorderSide(color: JColor.line)),
      ),
      padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x3, JSpace.x4, JSpace.x3),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _NavButton(icon: Icons.arrow_back_rounded, label: '上一题', enabled: hasPrev, onTap: onPrev),
            const SizedBox(width: JSpace.x2),
            Expanded(
              child: Pressable(
                onTap: onSheet,
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    border: Border.all(color: JColor.lineStrong),
                    borderRadius: BorderRadius.circular(JRadius.xs),
                    color: JColor.paper,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.grid_view_rounded, size: 15, color: JColor.ink2),
                      const SizedBox(width: 5),
                      Text('答题卡', style: JText.sansStyle(size: 12, color: JColor.ink2, letterSpacing: 1)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: JSpace.x2),
            if (isLast)
              SealButton(label: '交卷', height: 44, expand: false, onPressed: onSubmit)
            else
              _NavButton(icon: Icons.arrow_forward_rounded, label: '下一题', enabled: true, onTap: onNext, trailingIcon: true),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.enabled, required this.onTap, this.trailingIcon = false});
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? JColor.ink2 : JColor.ink4;
    return Pressable(
      enabled: enabled,
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border.all(color: JColor.line),
          borderRadius: BorderRadius.circular(JRadius.xs),
          color: JColor.paper,
        ),
        child: Row(
          children: [
            if (!trailingIcon) Icon(icon, size: 15, color: color),
            Text(label, style: JText.sansStyle(size: 11.5, color: color, letterSpacing: 0.5)),
            if (trailingIcon) Icon(icon, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}
