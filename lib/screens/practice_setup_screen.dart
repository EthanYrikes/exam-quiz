import 'dart:math';
import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'quiz_screen.dart';
import 'search_screen.dart';

class PracticeSetupScreen extends StatefulWidget {
  const PracticeSetupScreen({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  State<PracticeSetupScreen> createState() => _PracticeSetupScreenState();
}

class _PracticeSetupScreenState extends State<PracticeSetupScreen> {
  QuestionType? _type;
  bool _random = false;
  int _randomCount = 20;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pool = state.repo.ofType(_type);
    final total = state.questions.length;
    final selectedCount = _random ? min(_randomCount, pool.length) : pool.length;
    final estimate = max(1, (selectedCount * 25 / 60).round());

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x5, JSpace.x6),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('练习', style: JText.h1.copyWith(fontSize: 30)),
                                const SizedBox(height: 6),
                                Text(
                                  '按题型与顺序，一题一题过',
                                  style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1),
                                ),
                              ],
                            ),
                          ),
                          BarAction(icon: Icons.search_rounded, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()))),
                          const SizedBox(width: 2),
                          const SealMark(text: '习', size: 42, filled: false, angle: 0.05),
                        ],
                      ),
                      const SizedBox(height: JSpace.x5),
                      const HairLine(),
                      const SizedBox(height: JSpace.x5),
                      SectionTitle(title: '题型', trailing: Text('共 $total 题', style: JText.sansStyle(size: 11.5, color: JColor.ink3))),
                      _TypeTabs(
                        value: _type,
                        statOf: state.typeStat,
                        total: total,
                        onChanged: (v) => setState(() => _type = v),
                      ),
                      const SizedBox(height: JSpace.x6),
                      SectionTitle(title: '方式'),
                      _ModeCard(
                        numeral: '序',
                        title: '顺序练习',
                        description: '从上次停顿处继续，依教材页码推进',
                        selected: !_random,
                        onTap: () => setState(() => _random = false),
                      ),
                      const SizedBox(height: 10),
                      _ModeCard(
                        numeral: '随',
                        title: '随机练习',
                        description: '打乱顺序抽题，检验真实掌握度',
                        selected: _random,
                        onTap: () => setState(() => _random = true),
                      ),
                      if (_random) ...[
                        const SizedBox(height: JSpace.x5),
                        Text('抽取题数', style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1)),
                        const SizedBox(height: JSpace.x2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [10, 20, 50, 999].map((n) {
                            final label = n == 999 ? '全部' : '$n';
                            final selected = _randomCount == n;
                            return Pressable(
                              onTap: () => setState(() => _randomCount = n),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                                decoration: BoxDecoration(
                                  color: selected ? JColor.ink : JColor.paperCard,
                                  border: Border.all(color: selected ? JColor.ink : JColor.line),
                                  borderRadius: BorderRadius.circular(JRadius.xs),
                                ),
                                child: Text(
                                  label,
                                  style: JText.sansStyle(
                                    size: 12.5,
                                    color: selected ? JColor.paper : JColor.ink2,
                                    weight: selected ? FontWeight.w500 : FontWeight.w400,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: JSpace.x7),
                      Container(
                        padding: const EdgeInsets.all(JSpace.x4),
                        decoration: BoxDecoration(
                          color: JColor.paperDeep.withValues(alpha: 0.55),
                          border: Border(left: BorderSide(color: JColor.gold.withValues(alpha: 0.7), width: 2)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('注', style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.gold)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '多选题须全部选对才计为正确；错选、漏选、多选均不得分。',
                                style: JText.sansStyle(size: 11.5, color: JColor.ink2, height: 1.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: JSpace.x8),
                      Center(
                        child: Column(
                          children: [
                            Container(width: 1, height: 26, color: JColor.lineStrong),
                            const SizedBox(height: JSpace.x3),
                            Text(
                              '温故而知新',
                              style: JText.serifStyle(size: 12.5, color: JColor.ink4, letterSpacing: 4),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          _StartBar(
            count: selectedCount,
            minutes: estimate,
            typeLabel: _type?.label ?? '全部题型',
            random: _random,
            onStart: () => _start(context, pool),
          ),
        ],
      ),
    );
  }

  void _start(BuildContext context, List<Question> pool) {
    if (pool.isEmpty) return;
    final state = AppScope.read(context);
    final list = List.of(pool);
    int start = 0;
    if (!_random) {
      start = list.indexWhere((q) => (state.data.records[q.id]?.attempts ?? 0) == 0);
      if (start < 0) start = 0;
    } else {
      list.shuffle(Random(DateTime.now().millisecondsSinceEpoch));
      final take = min(_randomCount, list.length);
      list.removeRange(take, list.length);
    }
    final title = '${_type?.label ?? '全部题型'} · ${_random ? '随机 ${list.length} 题' : '顺序'}';
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
        questions: list,
        startIndex: start,
        title: title,
        trackProgress: !_random && _type == null,
      ),
    ));
  }
}

class _TypeTabs extends StatelessWidget {
  const _TypeTabs({required this.value, required this.statOf, required this.total, required this.onChanged});
  final QuestionType? value;
  final TypeStat Function(QuestionType) statOf;
  final int total;
  final ValueChanged<QuestionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = <(QuestionType?, String, int)>[
      (null, '全部', total),
      (QuestionType.single, '单选', statOf(QuestionType.single).total),
      (QuestionType.multi, '多选', statOf(QuestionType.multi).total),
      (QuestionType.judge, '判断', statOf(QuestionType.judge).total),
    ];
    return Row(
      children: items.map((item) {
        final selected = value == item.$1;
        return Expanded(
          child: Pressable(
            onTap: () => onChanged(item.$1),
            child: Container(
              padding: const EdgeInsets.only(top: 8, bottom: 9),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: selected ? JColor.verm : JColor.line, width: selected ? 2 : 1)),
              ),
              child: Column(
                children: [
                  Text(
                    item.$2,
                    style: JText.serifStyle(
                      size: 15,
                      weight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? JColor.ink : JColor.ink3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.$3}',
                    style: JText.sansStyle(size: 11.5, color: selected ? JColor.verm : JColor.ink4),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.numeral,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String numeral;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.995,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(JSpace.x4),
        decoration: BoxDecoration(
          color: selected ? JColor.vermSoft.withValues(alpha: 0.45) : JColor.paperCard,
          border: Border.all(color: selected ? JColor.verm : JColor.line, width: selected ? 1.3 : 1),
          borderRadius: BorderRadius.circular(JRadius.sm),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? JColor.verm : Colors.transparent,
                border: Border.all(color: selected ? JColor.verm : JColor.lineStrong),
                borderRadius: BorderRadius.circular(JRadius.xs),
              ),
              child: Text(
                numeral,
                style: JText.serifStyle(
                  size: 19,
                  weight: FontWeight.w600,
                  color: selected ? JColor.white : JColor.ink3,
                ),
              ),
            ),
            const SizedBox(width: JSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: JText.h3.copyWith(fontSize: 16.5)),
                  const SizedBox(height: 3),
                  Text(description, style: JText.sansStyle(size: 11.5, color: JColor.ink3, height: 1.5)),
                ],
              ),
            ),
            const SizedBox(width: JSpace.x2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? JColor.verm : JColor.lineStrong, width: 1.2),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: JColor.verm),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _StartBar extends StatelessWidget {
  const _StartBar({
    required this.count,
    required this.minutes,
    required this.typeLabel,
    required this.random,
    required this.onStart,
  });

  final int count;
  final int minutes;
  final String typeLabel;
  final bool random;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: JColor.paper,
        border: Border(top: BorderSide(color: JColor.line)),
      ),
      padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x3, JSpace.x5, JSpace.x3),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$typeLabel · ${random ? '随机' : '顺序'}', style: JText.serifStyle(size: 15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('共 $count 题 · 约 $minutes 分钟', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                ],
              ),
            ),
            SealButton(label: '开始练习', height: 46, expand: false, onPressed: count == 0 ? null : onStart),
          ],
        ),
      ),
    );
  }
}
