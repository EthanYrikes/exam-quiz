import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../models/session.dart';
import '../widgets/bits.dart';
import '../widgets/charts.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'quiz_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.session, this.autoSubmitted = false});
  final ExamSession session;
  final bool autoSubmitted;

  @override
  Widget build(BuildContext context) {
    final total = session.questions.length;
    final correct = session.correctCount;
    final wrong = session.answers.values.where((a) => !a.correct).length;
    final unanswered = total - session.answeredCount;
    final points = session.points;
    final (verdict, comment) = switch (points) {
      >= 90 => ('优秀', '几乎每一题，都落在了正确的位置。'),
      >= 80 => ('良好', '基础已经稳固，细节再收一收。'),
      >= 60 => ('及格', '已经过线，错题值得再看一遍。'),
      _ => ('未及格', '先把错题过一遍，再来一次。'),
    };
    final sealText = points >= 90 ? '优' : (points >= 60 ? '通过' : '再试');

    return Scaffold(
      backgroundColor: JColor.paper,
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 54,
                  child: Row(
                    children: [
                      BarAction(
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      ),
                      const Spacer(),
                      Text('成绩', style: JText.sansStyle(size: 14, weight: FontWeight.w500, color: JColor.ink, letterSpacing: 2)),
                      const Spacer(),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x5, JSpace.x8),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (autoSubmitted) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(color: JColor.goldSoft, border: Border(left: BorderSide(color: JColor.gold, width: 2))),
                        child: Text('考试时间已到，系统已自动交卷。', style: JText.sansStyle(size: 11.5, color: JColor.ink2)),
                      ),
                      const SizedBox(height: JSpace.x4),
                    ],
                    Center(
                      child: Column(
                        children: [
                          Text(session.title, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1.6)),
                          const SizedBox(height: JSpace.x4),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              ScoreRing(
                                value: session.accuracy,
                                size: 176,
                                stroke: 5,
                                color: points >= 60 ? JColor.verm : JColor.ink3,
                                center: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text('$points', style: JText.serifStyle(size: 60, weight: FontWeight.w600, height: 1, letterSpacing: 1)),
                                        Text(' 分', style: JText.sansStyle(size: 11, color: JColor.ink3, letterSpacing: 1)),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text('本卷得分', style: JText.sansStyle(size: 11, color: JColor.ink4, letterSpacing: 2)),
                                  ],
                                ),
                              ),
                              Positioned(
                                right: -2,
                                bottom: 2,
                                child: SealMark(
                                  text: sealText,
                                  size: 52,
                                  filled: points >= 60,
                                  color: points >= 60 ? JColor.verm : JColor.ink3,
                                  angle: 0.08,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: JSpace.x4),
                          Text(verdict, style: JText.serifStyle(size: 22, weight: FontWeight.w600, letterSpacing: 4)),
                          const SizedBox(height: 4),
                          Text(comment, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.5)),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    PaperCard(
                      padding: const EdgeInsets.symmetric(vertical: JSpace.x4, horizontal: JSpace.x2),
                      child: Row(
                        children: [
                          Expanded(child: _Stat(value: '$correct', label: '答对')),
                          _divider(),
                          Expanded(child: _Stat(value: '$wrong', label: '答错', color: wrong == 0 ? JColor.ink3 : JColor.verm)),
                          _divider(),
                          Expanded(child: _Stat(value: '$unanswered', label: '未答', color: JColor.ink3)),
                          _divider(),
                          Expanded(child: _Stat(value: _time(session.seconds), label: '用时', small: true)),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x6),
                    const SectionTitle(title: '分题型'),
                    PaperCard(
                      padding: const EdgeInsets.symmetric(horizontal: JSpace.x5, vertical: JSpace.x4),
                      child: Column(
                        children: session.byType.entries.map((e) {
                          final label = e.key.label;
                          final totalT = e.value.$1;
                          final correctT = e.value.$2;
                          final ratio = totalT == 0 ? 0.0 : correctT / totalT;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Text(label, style: JText.sansStyle(size: 12.5, color: JColor.ink2)),
                                    const Spacer(),
                                    Text('$correctT / $totalT', style: JText.serifStyle(size: 13, weight: FontWeight.w600)),
                                    SizedBox(
                                      width: 42,
                                      child: Text(
                                        '${(ratio * 100).round()}%',
                                        textAlign: TextAlign.right,
                                        style: JText.sansStyle(size: 11.5, color: JColor.ink3),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(1),
                                  child: SizedBox(
                                    height: 3,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        const ColoredBox(color: JColor.line),
                                        FractionallySizedBox(
                                          alignment: Alignment.centerLeft,
                                          widthFactor: ratio,
                                          child: ColoredBox(color: ratio >= 0.6 ? JColor.bamboo : JColor.verm),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: JSpace.x7),
                    SealButton(
                      label: '逐题回顾',
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => QuizScreen(
                          questions: session.questions,
                          title: '逐题回顾',
                          review: true,
                          initialAnswers: session.answers,
                        ),
                      )),
                    ),
                    const SizedBox(height: JSpace.x3),
                    SealButton(
                      label: unanswered > 0 ? '错题与未答' : '只看错题',
                      filled: false,
                      onPressed: (total - correct) == 0
                          ? null
                          : () {
                              final wrongQs = session.questions
                                  .where((q) => session.answers[q.id]?.correct != true)
                                  .toList();
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => QuizScreen(
                                  questions: wrongQs,
                                  title: '错题回顾',
                                  review: true,
                                  initialAnswers: session.answers,
                                ),
                              ));
                            },
                    ),
                    const SizedBox(height: JSpace.x3),
                    TextButton(
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      child: Text('返回首页', style: JText.sansStyle(size: 12.5, color: JColor.ink3, letterSpacing: 2)),
                    ),
                    const SizedBox(height: JSpace.x4),
                    Center(
                      child: Text('成绩已记入学习统计', style: JText.sansStyle(size: 11, color: JColor.ink4, letterSpacing: 1)),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 28, color: JColor.line);

  static String _time(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.color, this.small = false});
  final String value;
  final String label;
  final Color? color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: JText.serifStyle(
            size: small ? 16 : 22,
            weight: FontWeight.w600,
            color: color ?? JColor.ink,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(label, style: JText.sansStyle(size: 11, color: JColor.ink3, letterSpacing: 0.8)),
      ],
    );
  }
}
