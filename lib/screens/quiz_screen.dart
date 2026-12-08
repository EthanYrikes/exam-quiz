import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/tokens.dart';
import '../models/explanation.dart';
import '../models/question.dart';
import '../models/review.dart';
import '../models/session.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/explanation_sheet.dart';
import '../widgets/option_tile.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.questions,
    this.startIndex = 0,
    this.title = '练习',
    this.review = false,
    this.initialAnswers,
    this.trackProgress = false,
  });

  final List<Question> questions;
  final int startIndex;
  final String title;
  final bool review;
  final Map<String, QuizAnswer>? initialAnswers;

  /// 只有“全题库顺序练习”才更新首页的继续进度，避免错题/专项练习把进度带跑
  final bool trackProgress;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final PageController _pageController;
  late int _index;
  final Map<String, Set<String>> _selected = {};
  final Set<String> _submitted = {};
  final Map<String, bool> _correct = {};
  final Map<String, ReviewRating> _ratings = {};
  DateTime _shownAt = DateTime.now();
  int _sessionAnswered = 0;
  int _sessionCorrect = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.startIndex.clamp(0, widget.questions.length - 1);
    _pageController = PageController(initialPage: _index);
    if (widget.review) {
      for (final q in widget.questions) {
        final a = widget.initialAnswers?[q.id];
        _selected[q.id] = Set.of(a?.selected ?? const {});
        _submitted.add(q.id);
        _correct[q.id] = a?.correct ?? false;
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Question get _q => widget.questions[_index];

  bool get _isSubmitted => _submitted.contains(_q.id);

  /// 单题详情：只展示参考答案，不冒充“未作答”的判题结果
  bool get _detail => widget.review && widget.initialAnswers == null;

  Set<String> get _currentSelected => _selected[_q.id] ?? {};

  void _toggle(String key) {
    if (_isSubmitted) return;
    final q = _q;
    if (q.isMulti) {
      setState(() {
        final set = _selected.putIfAbsent(q.id, () => <String>{});
        if (!set.add(key)) set.remove(key);
      });
      _lightHaptic();
    } else {
      setState(() {
        _selected[q.id] = {key};
      });
      _submit();
    }
  }

  void _submit() {
    if (_isSubmitted) return;
    final q = _q;
    final selected = _selected[q.id] ?? {};
    if (selected.isEmpty) return;
    final ok = q.isCorrect(selected);
    final seconds = DateTime.now().difference(_shownAt).inSeconds;
    final rating = ReviewScheduler.autoRating(correct: ok, seconds: seconds);
    setState(() {
      _submitted.add(q.id);
      _correct[q.id] = ok;
      _ratings[q.id] = rating;
      _sessionAnswered++;
      if (ok) _sessionCorrect++;
    });
    final appState = AppScope.read(context);
    if (!widget.review) {
      appState.recordAttempt(q, ok, trackProgress: widget.trackProgress);
      appState.applyReview(q, rating);
    }
    if (appState.data.settings.haptics) {
      if (ok) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    }
  }

  void _lightHaptic() {
    final s = AppScope.read(context);
    if (s.data.settings.haptics) HapticFeedback.selectionClick();
  }

  void _goTo(int i, {bool animate = true}) {
    if (i < 0 || i >= widget.questions.length) return;
    if (!animate) {
      setState(() {
        _index = i;
        _shownAt = DateTime.now();
      });
      _pageController.jumpToPage(i);
      return;
    }
    _pageController.animateToPage(i, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  void _next() {
    if (_detail) {
      Navigator.of(context).pop();
      return;
    }
    if (_index < widget.questions.length - 1) {
      _goTo(_index + 1);
    } else {
      _finish();
    }
  }

  void _finish() {
    if (widget.review) {
      Navigator.of(context).pop();
      return;
    }
    final total = _sessionAnswered;
    final correct = _sessionCorrect;
    final rate = total == 0 ? 0 : (correct / total * 100).round();
    showJidiSheet<void>(
      context,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(JSpace.x6, JSpace.x4, JSpace.x6, JSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SealMark(text: '毕', size: 54, filled: false),
            const SizedBox(height: JSpace.x4),
            Text('本轮练习完成', style: JText.h1.copyWith(fontSize: 25)),
            const SizedBox(height: JSpace.x2),
            Text('已作答 $total 题 · 答对 $correct 题', style: JText.body),
            const SizedBox(height: JSpace.x5),
            Row(
              children: [
                Expanded(child: _SessionStat(value: '$rate%', label: '本轮正确率')),
                Container(width: 1, height: 34, color: JColor.line),
                Expanded(child: _SessionStat(value: '$correct', label: '答对题数')),
                Container(width: 1, height: 34, color: JColor.line),
                Expanded(child: _SessionStat(value: '${total - correct}', label: '答错题数')),
              ],
            ),
            const SizedBox(height: JSpace.x6),
            SealButton(
              label: '完成',
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: JSpace.x2),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _selected.clear();
                  _submitted.clear();
                  _correct.clear();
                  _sessionAnswered = 0;
                  _sessionCorrect = 0;
                  _index = 0;
                });
                _pageController.jumpToPage(0);
              },
              child: Text('再练一轮', style: JText.sansStyle(size: 12.5, color: JColor.ink3, letterSpacing: 1.2)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final q = _q;
    final favorite = state.recordOf(q).favorite;
    final explanation = state.explanationOf(q);
    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _Header(
                title: widget.review ? '回顾' : widget.title,
                index: _index,
                total: widget.questions.length,
                favorite: favorite,
                onBack: () => Navigator.of(context).pop(),
                onFavorite: () => state.toggleFavorite(q),
              ),
              JidiProgress(value: (_index + 1) / widget.questions.length, height: 2, color: JColor.verm),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: widget.questions.length,
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _shownAt = DateTime.now();
                  }),
                  itemBuilder: (context, i) {
                    final item = widget.questions[i];
                    return _QuestionPage(
                      question: item,
                      index: i,
                      total: widget.questions.length,
                      selected: _selected[item.id] ?? const {},
                      submitted: _submitted.contains(item.id),
                      correct: _correct[item.id],
                      review: widget.review,
                      onTap: (key) {
                        if (i != _index) return;
                        _toggle(key);
                      },
                    );
                  },
                ),
              ),
              _BottomPanel(
                question: q,
                submitted: _isSubmitted,
                correct: _correct[q.id],
                selected: _currentSelected,
                review: widget.review,
                detail: _detail,
                memoryRating: widget.review ? null : _ratings[q.id],
                explanation: explanation,
                isLast: _index == widget.questions.length - 1,
                onConfirm: _submit,
                onNext: _next,
                onSkip: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.index,
    required this.total,
    required this.favorite,
    required this.onBack,
    required this.onFavorite,
  });

  final String title;
  final int index;
  final int total;
  final bool favorite;
  final VoidCallback onBack;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: JSpace.x2),
      child: Row(
        children: [
          BarAction(icon: Icons.arrow_back_rounded, onTap: onBack),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1.8)),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('第 ${index + 1} 题', style: JText.serifStyle(size: 16.5, weight: FontWeight.w600, height: 1.1)),
                    Text(' / $total', style: JText.sansStyle(size: 11.5, color: JColor.ink4)),
                  ],
                ),
              ],
            ),
          ),
          BarAction(
            icon: favorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: favorite ? JColor.verm : JColor.ink3,
            onTap: onFavorite,
          ),
        ],
      ),
    );
  }
}

class _QuestionPage extends StatelessWidget {
  const _QuestionPage({
    required this.question,
    required this.index,
    required this.total,
    required this.selected,
    required this.submitted,
    required this.correct,
    required this.review,
    required this.onTap,
  });

  final Question question;
  final int index;
  final int total;
  final Set<String> selected;
  final bool submitted;
  final bool? correct;
  final bool review;
  final ValueChanged<String> onTap;

  OptionState _stateFor(QuestionOption o) {
    if (!submitted) {
      return selected.contains(o.key) ? OptionState.selected : OptionState.normal;
    }
    if (question.answerKeyList.contains(o.key)) return OptionState.correct;
    if (selected.contains(o.key)) return OptionState.wrong;
    return OptionState.dimmed;
  }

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
              PageTag(page: question.page),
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
                state: _stateFor(o),
                multi: question.isMulti,
                enabled: !submitted,
                displayKey: question.isJudge ? (o.key == 'A' ? '√' : '×') : null,
                onTap: () => onTap(o.key),
              ),
            ),
          ),
          const SizedBox(height: JSpace.x6),
          Center(
            child: Text(
              '— ${index + 1} —',
              style: JText.serifStyle(size: 11, color: JColor.ink4, letterSpacing: 1),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.question,
    required this.submitted,
    required this.correct,
    required this.selected,
    required this.review,
    required this.detail,
    required this.memoryRating,
    required this.explanation,
    required this.isLast,
    required this.onConfirm,
    required this.onNext,
    required this.onSkip,
  });

  final Question question;
  final bool submitted;
  final bool? correct;
  final Set<String> selected;
  final bool review;
  final bool detail;
  final ReviewRating? memoryRating;
  final QuestionExplanation? explanation;
  final bool isLast;
  final VoidCallback onConfirm;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final panel = Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: JColor.paperCard,
        border: Border(top: BorderSide(color: JColor.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x3, JSpace.x5, JSpace.x3),
          child: submitted ? _feedback(context) : _preSubmit(context),
        ),
      ),
    );
    // 反馈态：面板内有“看解析 / 下一题”两个明确按钮，不再整块可点，避免误触。
    if (submitted) return panel;
    if (question.isMulti && !review) {
      return Pressable(onTap: selected.isEmpty ? null : onConfirm, scale: 0.995, child: panel);
    }
    return panel;
  }

  Widget _preSubmit(BuildContext context) {
    if (review) {
      return _nextRow(context, label: '下一题');
    }
    if (question.isMulti) {
      final count = selected.length;
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('多选题', style: JText.serifStyle(size: 15, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(count == 0 ? '请选择所有正确选项' : '已选 $count 项', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
              ],
            ),
          ),
          _PrimaryPill(label: '确认答案', enabled: count > 0),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            question.isJudge ? '判断这句话是否正确' : '选出你认为正确的一项',
            style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.5),
          ),
        ),
        TextButton(
          onPressed: onSkip,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: JSpace.x3),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text('跳过', style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1)),
        ),
      ],
    );
  }

  Widget _feedback(BuildContext context) {
    final ok = correct == true;
    final color = detail ? JColor.ink2 : (ok ? JColor.bamboo : JColor.verm);
    final bg = detail
        ? JColor.goldSoft.withValues(alpha: 0.55)
        : (ok ? JColor.bambooSoft.withValues(alpha: 0.55) : JColor.vermSoft.withValues(alpha: 0.5));
    final title = detail ? '参考答案' : (ok ? '回答正确' : (selected.isEmpty ? '本题未作答' : '回答错误'));
    final stamp = detail ? '答' : (ok ? '对' : '误');
    final answerPrefix = (detail || !ok) ? '正确答案' : '答案';
    final correctAns = question.answerText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StampBurst(text: stamp, color: color, size: 38),
            const SizedBox(width: JSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title, style: JText.serifStyle(size: 17, weight: FontWeight.w600, color: color)),
                      const Spacer(),
                      if (question.page != null) PageTag(page: question.page),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '$answerPrefix ${question.answerSymbol}',
                        style: JText.sansStyle(size: 11, color: JColor.ink3, letterSpacing: 0.4),
                      ),
                      if (memoryRating != null) ...[
                        Text(' · 记为', style: JText.sansStyle(size: 10.5, color: JColor.ink4)),
                        Text(
                          memoryRating!.label,
                          style: JText.sansStyle(
                            size: 10.5,
                            color: switch (memoryRating!) {
                              ReviewRating.again => JColor.verm,
                              ReviewRating.hard => JColor.gold,
                              ReviewRating.good => JColor.bamboo,
                            },
                            weight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (detail || !ok) ...[
          const SizedBox(height: JSpace.x2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              border: Border(left: BorderSide(color: color, width: 2)),
            ),
            child: Text(
              correctAns,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: JText.serifStyle(size: 13, height: 1.55, color: JColor.ink2),
            ),
          ),
        ],
        if (explanation != null) ...[
          const SizedBox(height: JSpace.x2 + 2),
          ExplanationLink(question: question, explanation: explanation!),
        ],
        const SizedBox(height: JSpace.x3),
        Row(
          children: [
            if (!detail && !ok)
              Text('已自动收入错题本', style: JText.sansStyle(size: 11.5, color: JColor.ink4, letterSpacing: 0.5)),
            const Spacer(),
            Pressable(
              onTap: onNext,
              child: _PrimaryPill(label: detail ? '返回' : (isLast ? '完成练习' : '下一题'), enabled: true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _nextRow(BuildContext context, {required String label}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '正确答案 ${question.answerSymbol}',
            style: JText.sansStyle(size: 11.5, color: JColor.ink2, letterSpacing: 0.5),
          ),
        ),
        Pressable(
          onTap: onNext,
          child: _PrimaryPill(label: label, enabled: true),
        ),
      ],
    );
  }
}

class _PrimaryPill extends StatelessWidget {
  const _PrimaryPill({required this.label, required this.enabled});
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 26),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: enabled ? JColor.verm : JColor.ink4.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(JRadius.xs),
      ),
      child: Text(
        label,
        style: JText.sansStyle(size: 14.5, weight: FontWeight.w500, color: JColor.white, letterSpacing: 2),
      ),
    );
  }
}

class _SessionStat extends StatelessWidget {
  const _SessionStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: JText.serifStyle(size: 22, weight: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(label, style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
      ],
    );
  }
}
