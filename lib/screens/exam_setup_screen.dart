import 'dart:math';
import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import '../state/app_scope.dart';
import '../widgets/bits.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';
import 'exam_screen.dart';

class ExamSetupScreen extends StatefulWidget {
  const ExamSetupScreen({super.key});

  @override
  State<ExamSetupScreen> createState() => _ExamSetupScreenState();
}

class _ExamSetupScreenState extends State<ExamSetupScreen> {
  int _count = 20;

  static const _options = [(20, 30), (50, 60), (100, 120)];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final total = state.questions.length;
    final plan = _plan(state.questions, _count);

    return Scaffold(
      backgroundColor: JColor.paper,
      bottomNavigationBar: _ExamStartBar(
        count: _count,
        minutes: _options.firstWhere((o) => o.$1 == _count).$2,
        onStart: total == 0 ? null : () => _start(context),
      ),
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              JidiBar(title: '模拟考试'),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x4, JSpace.x5, JSpace.x6),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('闭卷模拟', style: JText.h1.copyWith(fontSize: 30)),
                              const SizedBox(height: 6),
                              Text(
                                '计时作答，交卷后统一评阅',
                                style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 1),
                              ),
                            ],
                          ),
                        ),
                        const SealMark(text: '考', size: 48, filled: false, angle: 0.05),
                      ],
                    ),
                    const SizedBox(height: JSpace.x5),
                    const HairLine(),
                    const SizedBox(height: JSpace.x5),
                    SectionTitle(title: '选择卷制', trailing: Text('题库共 $total 题', style: JText.sansStyle(size: 11.5, color: JColor.ink3))),
                    Row(
                      children: _options.map((o) {
                        final selected = _count == o.$1;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: o.$1 == 100 ? 0 : 8),
                            child: Pressable(
                              onTap: () => setState(() => _count = o.$1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                decoration: BoxDecoration(
                                  color: selected ? JColor.vermSoft.withValues(alpha: 0.5) : JColor.paperCard,
                                  border: Border.all(color: selected ? JColor.verm : JColor.line, width: selected ? 1.4 : 1),
                                  borderRadius: BorderRadius.circular(JRadius.sm),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '${o.$1}',
                                      style: JText.serifStyle(
                                        size: 26,
                                        weight: FontWeight.w600,
                                        color: selected ? JColor.verm : JColor.ink,
                                        height: 1.1,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text('题', style: JText.sansStyle(size: 11, color: selected ? JColor.verm : JColor.ink3)),
                                    const SizedBox(height: 8),
                                    Container(width: 18, height: 1, color: selected ? JColor.verm.withValues(alpha: 0.5) : JColor.line),
                                    const SizedBox(height: 6),
                                    Text('${o.$2} 分钟', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: JSpace.x6),
                    SectionTitle(title: '试卷构成'),
                    PaperCard(
                      padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: JSpace.x2),
                      child: Column(
                        children: [
                          _CompositionRow(label: '单选题', count: plan.single, per: null, total: _count),
                          const Divider(height: 1, color: JColor.line),
                          _CompositionRow(label: '多选题', count: plan.multi, per: null, total: _count),
                          const Divider(height: 1, color: JColor.line),
                          _CompositionRow(label: '判断题', count: plan.judge, per: null, total: _count),
                          const Divider(height: 1, color: JColor.line),
                          _CompositionRow(label: '合计', count: plan.single + plan.multi + plan.judge, per: null, total: _count, bold: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: JSpace.x2),
                    Text(
                      '成绩按正确率折算为百分制；未作答按错误计。',
                      style: JText.sansStyle(size: 11.5, color: JColor.ink3, height: 1.6),
                    ),
                    const SizedBox(height: JSpace.x5),
                    SectionTitle(title: '考场规则'),
                    ..._rules.map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Container(width: 4, height: 4, color: JColor.verm),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(r, style: JText.sansStyle(size: 11.5, color: JColor.ink2, height: 1.7)),
                              ),
                            ],
                          ),
                        )),
                    const SizedBox(height: JSpace.x4),
                    Text(
                      '未作答的题目按错误计；交卷前可随时返回检查。',
                      style: JText.sansStyle(size: 11.5, color: JColor.ink4, height: 1.6),
                    ),
                    const SizedBox(height: JSpace.x6),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _rules = [
    '开考后计时开始，时间到自动交卷。',
    '多选题错选、漏选、多选均不得分。',
    '答题卡可跳题、标记，交卷前请检查未答题。',
    '中途退出视为放弃本次考试，成绩不保留。',
  ];

  void _start(BuildContext context) {
    final state = AppScope.read(context);
    final questions = _buildPaper(state.questions, _count);
    final minutes = _options.firstWhere((o) => o.$1 == _count).$2;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ExamScreen(
        questions: questions,
        minutes: minutes,
        title: '综合模考 · $_count 题',
      ),
    ));
  }

  static _Plan _plan(List<Question> all, int count) {
    final single = all.where((q) => q.type == QuestionType.single).length;
    final multi = all.where((q) => q.type == QuestionType.multi).length;
    final total = all.length;
    if (total == 0) return const _Plan(single: 0, multi: 0, judge: 0);
    var s = (count * single / total).round();
    var m = (count * multi / total).round();
    var j = count - s - m;
    if (j < 0) {
      j = 0;
      m = max(0, count - s);
    }
    while (s + m + j > count) {
      if (s >= m && s >= j && s > 0) {
        s--;
      } else if (m >= j && m > 0) {
        m--;
      } else if (j > 0) {
        j--;
      } else {
        break;
      }
    }
    while (s + m + j < count) {
      s++;
    }
    return _Plan(single: s, multi: m, judge: j);
  }

  static List<Question> _buildPaper(List<Question> all, int count) {
    final plan = _plan(all, count);
    final rnd = Random(DateTime.now().millisecondsSinceEpoch);
    final out = <Question>[];
    void take(QuestionType type, int n) {
      final pool = all.where((q) => q.type == type).toList()..shuffle(rnd);
      out.addAll(pool.take(n));
    }

    take(QuestionType.single, plan.single);
    take(QuestionType.multi, plan.multi);
    take(QuestionType.judge, plan.judge);
    out.shuffle(rnd);
    return out;
  }
}

class _Plan {
  const _Plan({required this.single, required this.multi, required this.judge});
  final int single;
  final int multi;
  final int judge;
}

class _ExamStartBar extends StatelessWidget {
  const _ExamStartBar({required this.count, required this.minutes, required this.onStart});
  final int count;
  final int minutes;
  final VoidCallback? onStart;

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
                  Text('综合模考 · $count 题', style: JText.serifStyle(size: 15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('限时 $minutes 分钟', style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
                ],
              ),
            ),
            SealButton(label: '开始考试', height: 46, expand: false, onPressed: onStart),
          ],
        ),
      ),
    );
  }
}

class _CompositionRow extends StatelessWidget {
  const _CompositionRow({required this.label, required this.count, required this.per, required this.total, this.bold = false});
  final String label;
  final int count;
  final int? per;
  final int total;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Text(
            label,
            style: bold
                ? JText.serifStyle(size: 14, weight: FontWeight.w600)
                : JText.sansStyle(size: 12.5, color: JColor.ink2),
          ),
          const Spacer(),
          Text(
            '$count 题',
            style: JText.serifStyle(size: 13.5, weight: FontWeight.w600, color: bold ? JColor.verm : JColor.ink2),
          ),
          if (per != null) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 52,
              child: Text('每题 $per 分', textAlign: TextAlign.right, style: JText.sansStyle(size: 11, color: JColor.ink4)),
            ),
          ],
        ],
      ),
    );
  }
}
