import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/explanation.dart';
import '../models/question.dart';
import 'bits.dart';
import 'paper.dart';
import 'seal.dart';

/// 题目反馈区 / 评题页上的“看解析”入口。
class ExplanationLink extends StatelessWidget {
  const ExplanationLink({super.key, required this.question, required this.explanation});

  final Question question;
  final QuestionExplanation explanation;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => showExplanationSheet(context, question, explanation),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x3, vertical: 10),
        decoration: BoxDecoration(
          color: JColor.paper,
          border: Border.all(color: JColor.line),
          borderRadius: BorderRadius.circular(JRadius.xs),
        ),
        child: Row(
          children: [
            const Icon(Icons.menu_book_outlined, size: 16, color: JColor.verm),
            const SizedBox(width: JSpace.x2),
            Text(
              '看解析',
              style: JText.sansStyle(size: 12, color: JColor.ink, weight: FontWeight.w500, letterSpacing: 0.8),
            ),
            const SizedBox(width: JSpace.x2),
            Text(
              '教材辨析',
              style: JText.sansStyle(size: 10.5, color: JColor.ink4, letterSpacing: 0.5),
            ),
            const Spacer(),
            PageTag(page: explanation.sourcePage),
            const SizedBox(width: 2),
            const Icon(Icons.chevron_right_rounded, size: 17, color: JColor.ink4),
          ],
        ),
      ),
    );
  }
}

Future<void> showExplanationSheet(
  BuildContext context,
  Question question,
  QuestionExplanation explanation,
) {
  return showJidiSheet<void>(
    context,
    routeSettings: const RouteSettings(name: '/explanation'),
    child: _ExplanationBody(question: question, explanation: explanation),
  );
}

class _ExplanationBody extends StatelessWidget {
  const _ExplanationBody({required this.question, required this.explanation});

  final Question question;
  final QuestionExplanation explanation;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(JSpace.x5, JSpace.x2, JSpace.x5, JSpace.x7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SealMark(text: '析', size: 38, filled: false, angle: -0.04),
                const SizedBox(width: JSpace.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('教材辨析', style: JText.h2.copyWith(fontSize: 21)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          PageTag(page: explanation.sourcePage),
                          const SizedBox(width: JSpace.x2),
                          _StatusChip(verified: explanation.isVerified),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: JSpace.x4),
            _AnswerCard(question: question, explanation: explanation),
            if (question.isJudge && explanation.judge != null) ...[
              const SizedBox(height: JSpace.x4),
              const _SectionLabel('判断辨析'),
              const SizedBox(height: JSpace.x2),
              _JudgeAnalysis(analysis: explanation.judge!),
            ] else ...[
              const SizedBox(height: JSpace.x4),
              const _SectionLabel('逐项辨析'),
              const SizedBox(height: JSpace.x1),
              for (final o in question.effectiveOptions)
                if (explanation.options[o.key] != null)
                  _OptionAnalysis(option: o, analysis: explanation.options[o.key]!),
            ],
            if (explanation.examPoint.isNotEmpty) ...[
              const SizedBox(height: JSpace.x4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: JSpace.x3, vertical: JSpace.x2 + 2),
                decoration: BoxDecoration(
                  color: JColor.paperDeep.withValues(alpha: 0.55),
                  border: Border.all(color: JColor.line),
                  borderRadius: BorderRadius.circular(JRadius.xs),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline_rounded, size: 15, color: JColor.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '考点：${explanation.examPoint}',
                        style: JText.sansStyle(size: 10.5, color: JColor.ink3, height: 1.65),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: JSpace.x4),
            Text(
              '依据教材 P${explanation.sourcePage}。本解析为教材辨析，非官方解析；如与课堂要求不一致，以教材和任课教师为准。',
              style: JText.sansStyle(size: 10, color: JColor.ink4, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.question, required this.explanation});

  final Question question;
  final QuestionExplanation explanation;

  @override
  Widget build(BuildContext context) {
    final answer = question.isJudge ? '判断 ${explanation.answer}' : explanation.answer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(JSpace.x3, JSpace.x3, JSpace.x3, JSpace.x3),
      decoration: BoxDecoration(
        color: JColor.paperCard,
        border: Border.all(color: JColor.line),
        borderRadius: BorderRadius.circular(JRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('答案', style: JText.sansStyle(size: 11, color: JColor.ink4, letterSpacing: 1)),
              const SizedBox(width: JSpace.x2),
              Text(
                answer,
                style: JText.serifStyle(size: 22, weight: FontWeight.w600, color: JColor.verm, height: 1.1),
              ),
              const Spacer(),
              if (question.type == QuestionType.judge)
                Text(
                  explanation.judge?.isCorrect == true ? '题干正确' : '题干错误',
                  style: JText.sansStyle(size: 10.5, color: JColor.ink4, letterSpacing: 0.5),
                )
              else
                Text(question.typeShort, style: JText.sansStyle(size: 10.5, color: JColor.ink4, letterSpacing: 0.5)),
            ],
          ),
          const SizedBox(height: JSpace.x2),
          Text(
            explanation.summary,
            style: JText.serifStyle(size: 14, height: 1.75, color: JColor.ink2),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 13, color: JColor.verm),
        const SizedBox(width: 6),
        Text(text, style: JText.sansStyle(size: 11.5, color: JColor.ink2, weight: FontWeight.w500, letterSpacing: 1)),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.verified});
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final color = verified ? JColor.bamboo : JColor.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 0.8),
        borderRadius: BorderRadius.circular(JRadius.xs),
      ),
      child: Text(
        verified ? '教材已核' : '待核对',
        style: JText.sansStyle(size: 9.5, color: color, letterSpacing: 0.5),
      ),
    );
  }
}

class _AnalysisTag extends StatelessWidget {
  const _AnalysisTag({required this.analysis});
  final OptionExplanation analysis;

  @override
  Widget build(BuildContext context) {
    final color = analysis.isCorrect ? JColor.bamboo : JColor.verm;
    final label = analysis.isCorrect ? '正确' : (analysis.tag.isEmpty ? '错误' : analysis.tag);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.8),
        borderRadius: BorderRadius.circular(JRadius.xs),
      ),
      child: Text(
        label,
        style: JText.sansStyle(size: 9.5, color: color, letterSpacing: 0.3),
      ),
    );
  }
}

class _OptionAnalysis extends StatelessWidget {
  const _OptionAnalysis({required this.option, required this.analysis});

  final QuestionOption option;
  final OptionExplanation analysis;

  @override
  Widget build(BuildContext context) {
    final color = analysis.isCorrect ? JColor.bamboo : JColor.verm;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: JSpace.x2 + 2),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: JColor.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(JRadius.xs),
            ),
            child: Text(
              option.key,
              style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.white, height: 1),
            ),
          ),
          const SizedBox(width: JSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.text,
                  style: JText.serifStyle(size: 14, height: 1.55, color: JColor.ink),
                ),
                const SizedBox(height: 5),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AnalysisTag(analysis: analysis),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        analysis.text,
                        style: JText.sansStyle(size: 11, color: JColor.ink3, height: 1.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JudgeAnalysis extends StatelessWidget {
  const _JudgeAnalysis({required this.analysis});
  final OptionExplanation analysis;

  @override
  Widget build(BuildContext context) {
    final color = analysis.isCorrect ? JColor.bamboo : JColor.verm;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(JSpace.x3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        border: Border(left: BorderSide(color: color, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                analysis.isCorrect ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 6),
              Text(
                analysis.isCorrect ? '题干正确' : '题干错误',
                style: JText.serifStyle(size: 14, weight: FontWeight.w600, color: color),
              ),
              const SizedBox(width: 6),
              _AnalysisTag(analysis: analysis),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            analysis.text,
            style: JText.sansStyle(size: 11.5, color: JColor.ink2, height: 1.7),
          ),
        ],
      ),
    );
  }
}
