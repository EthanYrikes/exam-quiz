import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'book_shelf_screen.dart';
import 'exam_setup_screen.dart';
import 'quiz_screen.dart';
import 'review_session_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final book = state.currentBook;
    final now = DateTime.now();
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    final date = '${now.month} 月 ${now.day} 日 · 星期${weekdays[now.weekday - 1]}';
    final total = state.questions.length;
    final answered = state.answeredCount;
    final continueQ = state.continueQuestion;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x5, JSpace.x9),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.8),
                      ),
                    ),
                    BarAction(icon: Icons.search_rounded, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()))),
                    BarAction(
                      icon: Icons.menu_book_outlined,
                      tooltip: '书架',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BookShelfScreen())),
                    ),
                    BarAction(icon: Icons.settings_outlined, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
                  ],
                ),
                const SizedBox(height: JSpace.x4),
                Reveal(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EXAM', style: JText.serifStyle(size: 46, weight: FontWeight.w600, letterSpacing: 4, height: 1.15)),
                            const SizedBox(height: 6),
                            Text(
                              book?.title ?? '习近平新时代中国特色社会主义思想概论',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: JText.sansStyle(size: 12, color: JColor.ink2, letterSpacing: 0.7, height: 1.5),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    book?.subtitle ?? '2023 年版',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: JText.sansStyle(size: 10.5, color: JColor.ink4, letterSpacing: 0.6),
                                  ),
                                ),
                                const SizedBox(width: JSpace.x2),
                                Pressable(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const BookShelfScreen()),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('切换书目', style: JText.sansStyle(size: 10.5, color: JColor.verm, letterSpacing: 0.5)),
                                      const Icon(Icons.chevron_right_rounded, size: 14, color: JColor.verm),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2, right: 2),
                        child: SealMark(
                          text: book?.seal ?? '学',
                          size: 46,
                          filled: false,
                          angle: 0.05,
                          color: JColor.verm,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: JSpace.x5),
                const HairLine(),
                const SizedBox(height: JSpace.x5),
                Reveal(
                  delay: const Duration(milliseconds: 70),
                  child: _TodayCard(
                    dueCount: state.plannedReviewCount,
                    dueTotal: state.dueTotal,
                    newCount: state.plannedNewCount,
                    onStart: () {
                      final today = state.todayQuestions;
                      if (today.isEmpty) {
                        onOpenTab(1);
                        return;
                      }
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ReviewSessionScreen(questions: today),
                      ));
                    },
                  ),
                ),
                const SizedBox(height: JSpace.x3),
                Reveal(
                  delay: const Duration(milliseconds: 110),
                  child: _ContinueRow(
                    question: continueQ,
                    index: state.continueIndex,
                    onTap: () {
                      if (state.questions.isEmpty) return;
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => QuizScreen(
                          questions: state.questions,
                          startIndex: state.continueIndex,
                          title: '顺序练习',
                          trackProgress: true,
                        ),
                      ));
                    },
                  ),
                ),
                const SizedBox(height: JSpace.x3),
                if (state.explainedQuestions.isNotEmpty)
                  Reveal(
                    delay: const Duration(milliseconds: 120),
                    child: _ExplanationSampleCard(
                      count: state.explainedQuestions.length,
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => QuizScreen(
                            questions: state.explainedQuestions,
                            title: '教材辨析样例',
                          ),
                        ));
                      },
                    ),
                  ),
                const SizedBox(height: JSpace.x7),
                Reveal(
                  delay: const Duration(milliseconds: 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(
                        title: '分题型练习',
                        trailing: TextButton(
                          onPressed: () => onOpenTab(1),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text('全部题型', style: JText.sansStyle(size: 12, color: JColor.ink3, letterSpacing: 0.5)),
                        ),
                      ),
                      PaperCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _TypeRow(
                              numeral: '壹',
                              type: QuestionType.single,
                              stat: state.typeStat(QuestionType.single),
                              onTap: () => _startType(context, QuestionType.single),
                            ),
                            const Divider(height: 1, thickness: 1, color: JColor.line, indent: JSpace.x5, endIndent: JSpace.x5),
                            _TypeRow(
                              numeral: '贰',
                              type: QuestionType.multi,
                              stat: state.typeStat(QuestionType.multi),
                              onTap: () => _startType(context, QuestionType.multi),
                            ),
                            const Divider(height: 1, thickness: 1, color: JColor.line, indent: JSpace.x5, endIndent: JSpace.x5),
                            _TypeRow(
                              numeral: '叁',
                              type: QuestionType.judge,
                              stat: state.typeStat(QuestionType.judge),
                              onTap: () => _startType(context, QuestionType.judge),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: JSpace.x7),
                Reveal(
                  delay: const Duration(milliseconds: 190),
                  child: _ExamCard(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamSetupScreen()))),
                ),
                const SizedBox(height: JSpace.x6),
                Reveal(
                  delay: const Duration(milliseconds: 240),
                  child: PaperCard(
                    padding: const EdgeInsets.symmetric(vertical: JSpace.x5, horizontal: JSpace.x2),
                    child: Row(
                      children: [
                        Expanded(child: _StatCell(value: '$answered', suffix: '/$total', label: '已练题数')),
                        const _VLine(),
                        Expanded(child: _StatCell(value: totalAttemptsLabel(state), suffix: '', label: '总体正确率')),
                        const _VLine(),
                        Expanded(child: _StatCell(value: '${state.streak}', suffix: '天', label: '连续学习')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: JSpace.x8),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 18, height: 1, color: JColor.lineStrong),
                      const SizedBox(width: 10),
                      Text('学而时习之，不亦说乎', style: JText.serifStyle(size: 11.5, color: JColor.ink4, letterSpacing: 2.4)),
                      const SizedBox(width: 10),
                      Container(width: 18, height: 1, color: JColor.lineStrong),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  static String totalAttemptsLabel(AppState state) => '${(state.accuracy * 100).round()}%';

  void _startType(BuildContext context, QuestionType type) {
    final state = AppScope.read(context);
    final list = state.repo.ofType(type);
    if (list.isEmpty) return;
    var start = list.indexWhere((q) => (state.data.records[q.id]?.attempts ?? 0) == 0);
    if (start < 0) start = 0;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(questions: list, startIndex: start, title: '${type.label} · 专项'),
    ));
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.dueCount,
    required this.dueTotal,
    required this.newCount,
    required this.onStart,
  });

  final int dueCount;
  final int dueTotal;
  final int newCount;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final done = dueCount == 0 && newCount == 0;
    return Pressable(
      onTap: onStart,
      scale: 0.99,
      child: Container(
        decoration: BoxDecoration(
          color: JColor.paperCard,
          border: Border.all(color: JColor.line),
          borderRadius: BorderRadius.circular(JRadius.sm),
        ),
        child: Stack(
          children: [
            Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 3, color: JColor.verm)),
            Padding(
              padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x4, JSpace.x5, JSpace.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('今日温故', style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1.6)),
                      const Spacer(),
                      SealMark(
                        text: done ? '毕' : '温',
                        size: 36,
                        filled: false,
                        angle: 0.04,
                        color: done ? JColor.bamboo : JColor.verm,
                      ),
                    ],
                  ),
                  const SizedBox(height: JSpace.x3),
                  if (done)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('今日已完成', style: JText.serifStyle(size: 28, weight: FontWeight.w600, letterSpacing: 1)),
                        const SizedBox(height: 4),
                        Text('明天再来，或去练习页自选题目。', style: JText.sansStyle(size: 11, color: JColor.ink3)),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: _TodayStat(value: '$dueCount', label: '到期复习'),
                        ),
                        Container(width: 1, height: 42, color: JColor.line),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: JSpace.x4),
                            child: _TodayStat(value: '$newCount', label: '今日新学'),
                          ),
                        ),
                      ],
                    ),
                  if (!done && dueTotal > dueCount) ...[
                    const SizedBox(height: JSpace.x2),
                    Text(
                      '今日到期 $dueTotal 题，本次先复习 $dueCount 题；复习多时自动少排新学。',
                      style: JText.sansStyle(size: 10, color: JColor.ink4, height: 1.5),
                    ),
                  ],
                  const SizedBox(height: JSpace.x3),
                  const HairLine(),
                  const SizedBox(height: JSpace.x2 + 2),
                  Row(
                    children: [
                      Text(
                        done ? '去练习' : '先复习，再新学',
                        style: JText.sansStyle(size: 11, color: JColor.ink3, letterSpacing: 0.5),
                      ),
                      const Spacer(),
                      Text(
                        done ? '去练习' : '开始',
                        style: JText.sansStyle(size: 12, color: JColor.verm, weight: FontWeight.w500, letterSpacing: 1.5),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.arrow_forward_rounded, size: 14, color: JColor.verm),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayStat extends StatelessWidget {
  const _TodayStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: JText.serifStyle(size: 32, weight: FontWeight.w600, height: 1.05)),
            const SizedBox(width: 4),
            Text('题', style: JText.sansStyle(size: 10, color: JColor.ink4)),
          ],
        ),
        const SizedBox(height: 3),
        Text(label, style: JText.sansStyle(size: 10.5, color: JColor.ink3, letterSpacing: 0.8)),
      ],
    );
  }
}

class _ContinueRow extends StatelessWidget {
  const _ContinueRow({required this.question, required this.index, required this.onTap});
  final Question? question;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: 12),
        decoration: BoxDecoration(
          color: JColor.paperCard.withValues(alpha: 0.6),
          border: Border.all(color: JColor.line),
          borderRadius: BorderRadius.circular(JRadius.sm),
        ),
        child: Row(
          children: [
            Text('继续上次', style: JText.sansStyle(size: 10.5, color: JColor.ink3, letterSpacing: 0.8)),
            const SizedBox(width: JSpace.x3),
            Text(
              '第 ${index + 1} 题',
              style: JText.serifStyle(size: 15, weight: FontWeight.w600, height: 1),
            ),
            const SizedBox(width: JSpace.x2),
            if (question != null) TypeTag(type: question!.type, dense: true),
            const Spacer(),
            Text('接着做', style: JText.sansStyle(size: 11, color: JColor.ink3, letterSpacing: 0.5)),
            const Icon(Icons.chevron_right_rounded, size: 17, color: JColor.ink4),
          ],
        ),
      ),
    );
  }
}

class _ExplanationSampleCard extends StatelessWidget {
  const _ExplanationSampleCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: PaperCard(
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: JSpace.x3),
        child: Row(
          children: [
            const SealMark(text: '析', size: 36, filled: false, angle: -0.04),
            const SizedBox(width: JSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '教材辨析',
                        style: JText.serifStyle(size: 15.5, weight: FontWeight.w600),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: JColor.vermSoft.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(1),
                        ),
                        child: Text('全库', style: JText.sansStyle(size: 9.5, color: JColor.verm, letterSpacing: 0.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '全库 $count 题 · 每个选项为什么对、为什么错',
                    style: JText.sansStyle(size: 10.5, color: JColor.ink3, height: 1.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: JColor.verm),
          ],
        ),
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({required this.numeral, required this.type, required this.stat, required this.onTap});
  final String numeral;
  final QuestionType type;
  final TypeStat stat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = stat.total == 0 ? 0.0 : stat.attempted / stat.total;
    return Pressable(
      onTap: onTap,
      scale: 0.995,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x5, vertical: 15),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                numeral,
                style: JText.serifStyle(size: 24, weight: FontWeight.w600, color: JColor.verm.withValues(alpha: 0.82)),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(type.label, style: JText.h3.copyWith(fontSize: 16.5)),
                      const SizedBox(width: JSpace.x2),
                      Text('${stat.total} 题', style: JText.sansStyle(size: 11.5, color: JColor.ink4, letterSpacing: 0.5)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(1),
                    child: SizedBox(
                      height: 2,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: JColor.line),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: ratio,
                            child: const ColoredBox(color: JColor.ink3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: JSpace.x4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('已练 ${stat.attempted}', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                const SizedBox(height: 3),
                Text(
                  '${(ratio * 100).round()}%',
                  style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.ink2),
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 18, color: JColor.ink4),
          ],
        ),
      ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      child: Container(
        padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x5, JSpace.x5, JSpace.x5),
        decoration: BoxDecoration(
          color: JColor.ink,
          borderRadius: BorderRadius.circular(JRadius.sm),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('模拟考试', style: JText.serifStyle(size: 23, weight: FontWeight.w600, color: JColor.paper, letterSpacing: 1.5)),
                  const SizedBox(height: 7),
                  Text(
                    '20 / 50 / 100 题 · 计时交卷 · 逐题回顾',
                    style: JText.sansStyle(size: 11.5, color: JColor.paper.withValues(alpha: 0.55), letterSpacing: 0.5),
                  ),
                  const SizedBox(height: JSpace.x4),
                  Row(
                    children: [
                      Text('进入考场', style: JText.sansStyle(size: 11.5, color: JColor.paper.withValues(alpha: 0.85), letterSpacing: 1.6)),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 13, color: JColor.paper.withValues(alpha: 0.85)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: JSpace.x4),
            const SealMark(text: '考', size: 52, angle: 0.06, color: JColor.verm),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.value, required this.suffix, required this.label});
  final String value;
  final String suffix;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: JText.serifStyle(size: 23, weight: FontWeight.w600, height: 1.1)),
            if (suffix.isNotEmpty)
              Text(suffix, style: JText.sansStyle(size: 11, color: JColor.ink4)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.8)),
      ],
    );
  }
}

class _VLine extends StatelessWidget {
  const _VLine();
  @override
  Widget build(BuildContext context) => Container(width: 1, height: 26, color: JColor.line);
}
