import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../models/record.dart';
import '../state/app_scope.dart';
import '../widgets/charts.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'exam_setup_screen.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final total = state.questions.length;
    final week = state.last7Days().map((e) => e.answered).toList();
    final exams = state.data.exams.take(5).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x5, JSpace.x8),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('统计', style: JText.h1.copyWith(fontSize: 30)),
                    const SizedBox(height: 6),
                    Text('学习留痕，日有所进', style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1)),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 2, right: 10),
                child: SealMark(text: '录', size: 42, filled: false, angle: 0.05),
              ),
            ],
          ),
          const SizedBox(height: JSpace.x5),
          PaperCard(
            padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x4, JSpace.x4),
            child: Row(
              children: [
                ScoreRing(
                  value: state.accuracy,
                  size: 118,
                  stroke: 4,
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${(state.accuracy * 100).round()}%', style: JText.serifStyle(size: 27, weight: FontWeight.w600, height: 1)),
                      const SizedBox(height: 2),
                      Text('正确率', style: JText.sansStyle(size: 11.5, color: JColor.ink4, letterSpacing: 1)),
                    ],
                  ),
                ),
                const SizedBox(width: JSpace.x4),
                Expanded(
                  child: Column(
                    children: [
                      _StatLine(label: '已练题数', value: '${state.answeredCount}', suffix: ' / $total'),
                      const Divider(height: 15, color: JColor.line),
                      _StatLine(label: '连续学习', value: '${state.streak}', suffix: ' 天'),
                      const Divider(height: 15, color: JColor.line),
                      _StatLine(label: '今日作答', value: '${state.today.answered}', suffix: ' 题'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: JSpace.x6),
          SectionTitle(
            title: '记忆',
            trailing: Text(
              state.suspendedWrongCount > 0 ? '熟知 ${state.suspendedWrongCount} 题' : 'SM-2 lite',
              style: JText.sansStyle(size: 11.5, color: JColor.ink3),
            ),
          ),
          PaperCard(
            padding: const EdgeInsets.fromLTRB(JSpace.x4, JSpace.x4, JSpace.x4, JSpace.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('记忆持久度', style: JText.sansStyle(size: 11.5, color: JColor.ink2, weight: FontWeight.w500)),
                    const Spacer(),
                    Text(
                      '${state.memoryBuckets.fold<int>(0, (a, b) => a + b)} 题在复习中',
                      style: JText.sansStyle(size: 10, color: JColor.ink4),
                    ),
                  ],
                ),
                const SizedBox(height: JSpace.x2),
                _MemoryBuckets(values: state.memoryBuckets),
                const SizedBox(height: JSpace.x3),
                const HairLine(),
                const SizedBox(height: JSpace.x3),
                Row(
                  children: [
                    Text('未来 7 天到期', style: JText.sansStyle(size: 11.5, color: JColor.ink2, weight: FontWeight.w500)),
                    const Spacer(),
                    Text(
                      '共 ${state.dueForecast7.fold<int>(0, (a, b) => a + b)} 题',
                      style: JText.sansStyle(size: 10, color: JColor.ink4),
                    ),
                  ],
                ),
                const SizedBox(height: JSpace.x2),
                _DueForecast(values: state.dueForecast7),
              ],
            ),
          ),
          const SizedBox(height: JSpace.x6),
          SectionTitle(
            title: '近七日',
            trailing: Text('共 ${week.fold<int>(0, (a, b) => a + b)} 题', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
          ),
          PaperCard(
            padding: const EdgeInsets.fromLTRB(JSpace.x3, JSpace.x4, JSpace.x3, JSpace.x3),
            child: WeekBarChart(values: week),
          ),
          const SizedBox(height: JSpace.x6),
          const SectionTitle(title: '分题型掌握'),
          PaperCard(
            padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: JSpace.x2),
            child: Column(
              children: [
                for (final type in QuestionType.values) ...[
                  MasteryRow(
                    label: type.label,
                    done: state.typeStat(type).attempted,
                    total: state.typeStat(type).total,
                    correct: state.typeStat(type).correct,
                    color: switch (type) {
                      QuestionType.single => JColor.verm,
                      QuestionType.multi => JColor.gold,
                      QuestionType.judge => JColor.ink2,
                    },
                  ),
                  if (type != QuestionType.values.last) const Divider(height: 1, color: JColor.line),
                ],
              ],
            ),
          ),
          const SizedBox(height: JSpace.x6),
          SectionTitle(
            title: '模考记录',
            trailing: exams.isEmpty
                ? null
                : TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamSetupScreen())),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('再考一次', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                  ),
          ),
          if (exams.isEmpty)
            PaperCard(
              padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: JSpace.x5),
              child: Row(
                children: [
                  Text('还没有模考记录', style: JText.sansStyle(size: 12, color: JColor.ink3)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamSetupScreen())),
                    child: Text('去模考', style: JText.sansStyle(size: 11.5, color: JColor.verm, letterSpacing: 1)),
                  ),
                ],
              ),
            )
          else
            PaperCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < exams.length; i++) ...[
                    _ExamRow(record: exams[i]),
                    if (i != exams.length - 1)
                      const Divider(height: 1, color: JColor.line, indent: JSpace.x4, endIndent: JSpace.x4),
                  ],
                ],
              ),
            ),
          const SizedBox(height: JSpace.x6),
          Center(
            child: Text(
              '题库 ${state.questions.length} 题 · 单选 ${state.typeStat(QuestionType.single).total} · 多选 ${state.typeStat(QuestionType.multi).total} · 判断 ${state.typeStat(QuestionType.judge).total}',
              style: JText.sansStyle(size: 11.5, color: JColor.ink4, letterSpacing: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value, required this.suffix});
  final String label;
  final String value;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.5)),
        const Spacer(),
        Text(value, style: JText.serifStyle(size: 20, weight: FontWeight.w600, height: 1)),
        Text(suffix, style: JText.sansStyle(size: 11.5, color: JColor.ink4)),
      ],
    );
  }
}

class _ExamRow extends StatelessWidget {
  const _ExamRow({required this.record});
  final ExamRecord record;

  @override
  Widget build(BuildContext context) {
    final d = record.at;
    final date = '${d.month}.${d.day.toString().padLeft(2, '0')}';
    final points = record.points;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: JSpace.x3 + 2),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text(date, style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.ink3)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.title, style: JText.sansStyle(size: 12, color: JColor.ink, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(
                  '答对 ${record.correct} / ${record.total}',
                  style: JText.sansStyle(size: 11.5, color: JColor.ink4),
                ),
              ],
            ),
          ),
          Text('$points', style: JText.serifStyle(size: 22, weight: FontWeight.w600, color: points >= 60 ? JColor.verm : JColor.ink3)),
          Text(' 分', style: JText.sansStyle(size: 9, color: JColor.ink4)),
        ],
      ),
    );
  }
}

class _MemoryBuckets extends StatelessWidget {
  const _MemoryBuckets({required this.values});
  final List<int> values;

  static const _labels = ['0–1 天', '1–3 天', '3–7 天', '7–30 天', '30 天+'];
  static const _colors = [JColor.verm, JColor.gold, JColor.ink3, JColor.bamboo, JColor.ink2];

  @override
  Widget build(BuildContext context) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) {
      return Text(
        '还没有记忆数据。完成今日温故后，这里会显示每道题的记忆持久度。',
        style: JText.sansStyle(size: 11, color: JColor.ink4, height: 1.6),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < values.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 62,
                  child: Text(_labels[i], style: JText.sansStyle(size: 10.5, color: JColor.ink3)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(1),
                    child: SizedBox(
                      height: 4,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: JColor.line),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: values[i] / total,
                            child: ColoredBox(color: _colors[i]),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${values[i]}',
                    textAlign: TextAlign.right,
                    style: JText.serifStyle(size: 12.5, weight: FontWeight.w600, color: _colors[i]),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DueForecast extends StatelessWidget {
  const _DueForecast({required this.values});
  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final maxValue = math.max(1, values.fold<int>(0, math.max));
    return SizedBox(
      height: 78,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final d = now.add(Duration(days: i));
          final label = i == 0 ? '今天' : (i == 1 ? '明天' : '${d.month}/${d.day}');
          final isToday = i == 0;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  values[i] == 0 ? '' : '${values[i]}',
                  style: JText.sansStyle(size: 9.5, color: isToday ? JColor.verm : JColor.ink3, height: 1.1),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 13,
                  height: math.max(2, 34 * values[i] / maxValue),
                  decoration: BoxDecoration(
                    color: isToday ? JColor.verm : JColor.ink3.withValues(alpha: 0.4),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(1)),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  style: JText.sansStyle(
                    size: 9,
                    color: isToday ? JColor.verm : JColor.ink4,
                    weight: isToday ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
