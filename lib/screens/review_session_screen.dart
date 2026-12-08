import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/tokens.dart';
import '../models/explanation.dart';
import '../models/question.dart';
import '../models/review.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/explanation_sheet.dart';
import '../widgets/option_tile.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({
    super.key,
    required this.questions,
    this.title = '今日温故',
  });

  final List<Question> questions;
  final String title;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewItem {
  _ReviewItem(this.question, this.round);
  final Question question;
  final int round;
  final Set<String> selected = {};
  bool submitted = false;
  bool? correct;
  ReviewRating? suggested;
  DateTime? shownAt;
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  late List<_ReviewItem> _queue;
  late final int _initialTotal;
  final Set<String> _seen = {};
  final ScrollController _scroll = ScrollController();
  int _cursor = 0;
  int _again = 0;
  int _hard = 0;
  int _good = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _queue = widget.questions.map((q) => _ReviewItem(q, 0)).toList();
    _initialTotal = _queue.length;
    _finished = _queue.isEmpty;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  _ReviewItem? get _item => _cursor < _queue.length ? _queue[_cursor] : null;

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _select(String key) {
    final item = _item;
    if (item == null || item.submitted) return;
    final q = item.question;
    if (q.isMulti) {
      setState(() {
        if (!item.selected.add(key)) item.selected.remove(key);
      });
      _haptic();
    } else {
      setState(() => item.selected
        ..clear()
        ..add(key));
      _submit();
    }
  }

  void _submit() {
    final item = _item;
    if (item == null || item.submitted || item.selected.isEmpty) return;
    final q = item.question;
    final correct = q.isCorrect(item.selected);
    final seconds = DateTime.now().difference(item.shownAt ?? DateTime.now()).inSeconds;
    final suggested = ReviewScheduler.autoRating(correct: correct, seconds: seconds);
    setState(() {
      item.submitted = true;
      item.correct = correct;
      item.suggested = suggested;
    });
    if (item.round == 0) {
      AppScope.read(context).recordAttempt(q, correct, trackProgress: false);
    }
    _haptic(correct ? HapticFeedback.lightImpact : HapticFeedback.mediumImpact);
    _askRating(item);
  }

  Future<void> _askRating(_ReviewItem item) async {
    final rating = await Navigator.of(context).push<ReviewRating>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 180),
        reverseTransitionDuration: const Duration(milliseconds: 140),
        pageBuilder: (_, animation, _) => _RatingPage(
          question: item.question,
          correct: item.correct == true,
          suggested: item.suggested,
          explanation: AppScope.read(context).explanationOf(item.question),
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
    if (!mounted) return;
    if (rating != null) {
      _rate(rating);
    } else {
      _advanceWithoutRating();
    }
  }

  void _advanceWithoutRating() {
    final item = _item;
    if (item == null) return;
    _seen.add(item.question.id);
    setState(() {
      _cursor++;
      if (_cursor >= _queue.length) {
        _finished = true;
      }
    });
    if (!_finished) _scrollToTop();
  }

  void _rate(ReviewRating rating) {
    final item = _item;
    if (item == null || !item.submitted) return;
    final state = AppScope.read(context);
    state.applyReview(item.question, rating);

    if (rating == ReviewRating.again) {
      _again++;
    } else if (rating == ReviewRating.hard) {
      _hard++;
    } else {
      _good++;
    }
    _seen.add(item.question.id);

    // 同一天内：忘记的题至少再出现一次，模糊的题稍后再出现一次。
    if (item.round == 0 &&
        (rating == ReviewRating.again || rating == ReviewRating.hard)) {
      final delay = rating == ReviewRating.again ? 4 + (_cursor % 3) : 8 + (_cursor % 3);
      final insertAt = math.min(_queue.length, _cursor + 1 + delay);
      _queue.insert(insertAt, _ReviewItem(item.question, 1));
    }

    _haptic(HapticFeedback.selectionClick);
    setState(() {
      _cursor++;
      if (_cursor >= _queue.length) {
        _finished = true;
      }
    });
    if (!_finished) _scrollToTop();
  }

  void _haptic([Future<void> Function()? effect]) {
    final state = AppScope.read(context);
    if (!state.data.settings.haptics) return;
    (effect ?? HapticFeedback.selectionClick)();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return _CompletedView(
        title: widget.title,
        seen: _seen.length,
        total: _initialTotal,
        again: _again,
        hard: _hard,
        good: _good,
      );
    }
    final item = _item;
    if (item == null) return const SizedBox.shrink();
    item.shownAt ??= DateTime.now();
    final state = AppScope.of(context);
    final q = item.question;
    final favorite = state.recordOf(q).favorite;

    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _Header(
                title: widget.title,
                seen: _seen.length,
                total: _initialTotal,
                favorite: favorite,
                onBack: () => Navigator.of(context).pop(),
                onFavorite: () => state.toggleFavorite(q),
              ),
              JidiProgress(value: _initialTotal == 0 ? 0 : _seen.length / _initialTotal, height: 2),
              Expanded(
                child: _QuestionBody(
                  item: item,
                  controller: _scroll,
                  onTap: _select,
                  onConfirm: _submit,
                ),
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
    required this.seen,
    required this.total,
    required this.favorite,
    required this.onBack,
    required this.onFavorite,
  });

  final String title;
  final int seen;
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
                Text(title, style: JText.sansStyle(size: 10.5, color: JColor.ink3, letterSpacing: 1.8)),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '第 ${math.min(seen + 1, total)} 题',
                      style: JText.serifStyle(size: 16.5, weight: FontWeight.w600, height: 1.1),
                    ),
                    Text(' / $total', style: JText.sansStyle(size: 10.5, color: JColor.ink4)),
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

class _QuestionBody extends StatelessWidget {
  const _QuestionBody({
    required this.item,
    required this.controller,
    required this.onTap,
    required this.onConfirm,
  });

  final _ReviewItem item;
  final ScrollController controller;
  final ValueChanged<String> onTap;
  final VoidCallback onConfirm;

  OptionState _stateFor(QuestionOption option) {
    if (!item.submitted) {
      return item.selected.contains(option.key) ? OptionState.selected : OptionState.normal;
    }
    if (item.question.answerKeyList.contains(option.key)) return OptionState.correct;
    if (item.selected.contains(option.key)) return OptionState.wrong;
    return OptionState.dimmed;
  }

  @override
  Widget build(BuildContext context) {
    final q = item.question;
    return SingleChildScrollView(
      controller: controller,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        JSpace.x5,
        JSpace.x4,
        JSpace.x5,
        MediaQuery.paddingOf(context).bottom + JSpace.x7,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeTag(type: q.type),
              const SizedBox(width: JSpace.x2),
              if (q.isMulti)
                Text('可多选', style: JText.sansStyle(size: 11.5, color: JColor.gold, letterSpacing: 1)),
              const Spacer(),
              PageTag(page: q.page),
            ],
          ),
          const SizedBox(height: JSpace.x5),
          Text(q.stem, style: JText.stem),
          const SizedBox(height: JSpace.x5),
          ...q.effectiveOptions.map(
            (o) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OptionTile(
                option: o,
                state: _stateFor(o),
                multi: q.isMulti,
                enabled: !item.submitted,
                displayKey: q.isJudge ? (o.key == 'A' ? '√' : '×') : null,
                onTap: () => onTap(o.key),
              ),
            ),
          ),
          if (!item.submitted && q.isMulti) ...[
            const SizedBox(height: JSpace.x4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.selected.isEmpty ? '请选择所有正确选项' : '已选 ${item.selected.length} 项',
                    style: JText.sansStyle(size: 12, color: JColor.ink3),
                  ),
                ),
                SealButton(
                  label: '确认答案',
                  height: 44,
                  expand: false,
                  onPressed: item.selected.isEmpty ? null : onConfirm,
                ),
              ],
            ),
          ] else if (!item.submitted) ...[
            const SizedBox(height: JSpace.x4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    q.isJudge ? '判断这句话是否正确' : '选出你认为正确的一项',
                    style: JText.sansStyle(size: 12, color: JColor.ink3, letterSpacing: 0.5),
                  ),
                ),
                const Icon(Icons.touch_app_outlined, size: 16, color: JColor.ink4),
              ],
            ),
          ],
          const SizedBox(height: JSpace.x5),
          Center(
            child: Text(
              '— ${item.round == 0 ? '今日温故' : '再见一次'} —',
              style: JText.serifStyle(size: 11, color: JColor.ink4, letterSpacing: 1),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.suggested, required this.onRate});

  final ReviewRating? suggested;
  final ValueChanged<ReviewRating> onRate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final third = constraints.maxWidth / 3;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final index = (details.localPosition.dx / third).floor().clamp(0, 2);
            onRate(ReviewRating.values[index]);
          },
          child: Row(
            children: [
              Expanded(
                child: _RatingChip(
                  rating: ReviewRating.again,
                  suggested: suggested == ReviewRating.again,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RatingChip(
                  rating: ReviewRating.hard,
                  suggested: suggested == ReviewRating.hard,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RatingChip(
                  rating: ReviewRating.good,
                  suggested: suggested == ReviewRating.good,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RatingPage extends StatelessWidget {
  const _RatingPage({
    required this.question,
    required this.correct,
    required this.suggested,
    required this.explanation,
  });

  final Question question;
  final bool correct;
  final ReviewRating? suggested;
  final QuestionExplanation? explanation;

  @override
  Widget build(BuildContext context) {
    final color = correct ? JColor.bamboo : JColor.verm;
    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const JidiBar(title: '评题'),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    JSpace.x5,
                    JSpace.x4,
                    JSpace.x5,
                    MediaQuery.paddingOf(context).bottom + JSpace.x7,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StampBurst(text: correct ? '对' : '误', color: color, size: 40),
                          const SizedBox(width: JSpace.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      correct ? '回答正确' : '回答错误',
                                      style: JText.serifStyle(size: 20, weight: FontWeight.w600, color: color),
                                    ),
                                    const Spacer(),
                                    PageTag(page: question.page),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '正确答案 ${question.answerSymbol}',
                                  style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (!correct) ...[
                        const SizedBox(height: JSpace.x3),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: JColor.vermSoft.withValues(alpha: 0.5),
                            border: const Border(left: BorderSide(color: JColor.verm, width: 2)),
                          ),
                          child: Text(
                            question.answerText,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: JText.serifStyle(size: 13, height: 1.55, color: JColor.ink2),
                          ),
                        ),
                      ],
                      if (explanation != null) ...[
                        const SizedBox(height: JSpace.x3),
                        ExplanationLink(question: question, explanation: explanation!),
                      ],
                      const SizedBox(height: JSpace.x7),
                      Text('这道题，你记得怎么样？', style: JText.h2.copyWith(fontSize: 20)),
                      const SizedBox(height: 4),
                      Text(
                        '按真实感受选择，系统会安排下一次复习。',
                        style: JText.sansStyle(size: 11.5, color: JColor.ink3, height: 1.6),
                      ),
                      const SizedBox(height: JSpace.x4),
                      _RatingBar(
                        suggested: suggested,
                        onRate: (rating) => Navigator.of(context).pop(rating),
                      ),
                      const SizedBox(height: JSpace.x3),
                      Text(
                        '忘记：本场再见一次 · 模糊：稍后复习 · 认识：拉长间隔',
                        style: JText.sansStyle(size: 10, color: JColor.ink4, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({
    required this.rating,
    required this.suggested,
  });

  final ReviewRating rating;
  final bool suggested;

  Color get _color => switch (rating) {
        ReviewRating.again => JColor.verm,
        ReviewRating.hard => JColor.gold,
        ReviewRating.good => JColor.bamboo,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        color: suggested ? _color.withValues(alpha: 0.08) : Colors.transparent,
        border: Border.all(color: suggested ? _color : JColor.lineStrong, width: suggested ? 1.6 : 1),
        borderRadius: BorderRadius.circular(JRadius.xs),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: suggested ? _color : Colors.transparent,
              border: Border.all(color: suggested ? _color : JColor.lineStrong),
              borderRadius: BorderRadius.circular(1),
            ),
            child: Text(
              rating.shortLabel,
              style: JText.serifStyle(
                size: 14,
                weight: FontWeight.w600,
                color: suggested ? JColor.white : _color,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            rating.label,
            style: JText.sansStyle(size: 11, color: suggested ? _color : JColor.ink2, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }
}

class _CompletedView extends StatelessWidget {
  const _CompletedView({
    required this.title,
    required this.seen,
    required this.total,
    required this.again,
    required this.hard,
    required this.good,
  });

  final String title;
  final int seen;
  final int total;
  final int again;
  final int hard;
  final int good;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final remaining = state.dueTotal;
    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: JSpace.x7, vertical: JSpace.x8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SealMark(text: '毕', size: 62, filled: false),
                  const SizedBox(height: JSpace.x5),
                  Text(
                    total == 0 ? '今日没有到期题目' : '今日温故完成',
                    style: JText.h1.copyWith(fontSize: 27),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: JSpace.x2),
                  Text(
                    total == 0 ? '可以去练习页学新题，或做一场模考。' : '共处理 $seen 题，记忆计划已更新。',
                    style: JText.body,
                    textAlign: TextAlign.center,
                  ),
                  if (total > 0) ...[
                    const SizedBox(height: JSpace.x6),
                    Row(
                      children: [
                        Expanded(child: _DoneStat(value: '$good', label: '认识', color: JColor.bamboo)),
                        Container(width: 1, height: 30, color: JColor.line),
                        Expanded(child: _DoneStat(value: '$hard', label: '模糊', color: JColor.gold)),
                        Container(width: 1, height: 30, color: JColor.line),
                        Expanded(child: _DoneStat(value: '$again', label: '忘记', color: JColor.verm)),
                      ],
                    ),
                  ],
                  if (remaining > 0) ...[
                    const SizedBox(height: JSpace.x4),
                    Text(
                      '还有 $remaining 题到期，可以继续复习。',
                      style: JText.sansStyle(size: 11, color: JColor.ink3),
                    ),
                  ],
                  const SizedBox(height: JSpace.x7),
                  if (remaining > 0)
                    SealButton(
                      label: '继续复习',
                      onPressed: () {
                        Navigator.of(context).pushReplacement(MaterialPageRoute(
                          builder: (_) => ReviewSessionScreen(questions: state.todayQuestions),
                        ));
                      },
                    ),
                  if (remaining > 0) const SizedBox(height: JSpace.x3),
                  SealButton(
                    label: '返回首页',
                    filled: remaining == 0,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DoneStat extends StatelessWidget {
  const _DoneStat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: JText.serifStyle(size: 22, weight: FontWeight.w600, color: color)),
        const SizedBox(height: 3),
        Text(label, style: JText.sansStyle(size: 10.5, color: JColor.ink3)),
      ],
    );
  }
}
