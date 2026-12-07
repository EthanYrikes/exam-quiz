import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';

enum SheetCellState { unanswered, answered, current, correct, wrong }

class AnswerSheetGrid extends StatelessWidget {
  const AnswerSheetGrid({
    super.key,
    required this.questions,
    required this.stateOf,
    required this.flagged,
    required this.onTap,
  });

  final List<Question> questions;
  final SheetCellState Function(Question q, int index) stateOf;
  final Set<String> flagged;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: questions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 1.12,
      ),
      itemBuilder: (context, i) {
        final q = questions[i];
        final state = stateOf(q, i);
        final (bg, border, fg, width) = switch (state) {
          SheetCellState.unanswered => (JColor.paperCard, JColor.line, JColor.ink2, 1.0),
          SheetCellState.answered => (JColor.ink, JColor.ink, JColor.paper, 1.0),
          SheetCellState.current => (JColor.paperCard, JColor.verm, JColor.verm, 1.8),
          SheetCellState.correct => (JColor.bamboo, JColor.bamboo, JColor.white, 1.0),
          SheetCellState.wrong => (JColor.verm, JColor.verm, JColor.white, 1.0),
        };
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  border: Border.all(color: border, width: width),
                  borderRadius: BorderRadius.circular(JRadius.xs),
                ),
                child: Text(
                  '${i + 1}',
                  style: JText.serifStyle(size: 15, weight: FontWeight.w600, color: fg, height: 1),
                ),
              ),
            ),
            if (flagged.contains(q.id))
              Positioned(
                top: 3,
                right: 3,
                child: Container(width: 4, height: 4, color: JColor.gold),
              ),
          ],
        );
      },
    );
  }
}

class SheetLegend extends StatelessWidget {
  const SheetLegend({super.key, this.showResult = false});
  final bool showResult;

  @override
  Widget build(BuildContext context) {
    final items = showResult
        ? const [
            (JColor.bamboo, '答对'),
            (JColor.verm, '答错'),
            (JColor.paperCard, '未答'),
          ]
        : const [
            (JColor.ink, '已答'),
            (JColor.paperCard, '未答'),
            (JColor.gold, '标记'),
          ];
    return Row(
      children: [
        for (final item in items) ...[
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: item.$1,
              border: Border.all(color: item.$1 == JColor.paperCard ? JColor.line : item.$1),
            ),
          ),
          const SizedBox(width: 5),
          Text(item.$2, style: JText.sansStyle(size: 11.5, color: JColor.ink3)),
          const SizedBox(width: JSpace.x4),
        ],
      ],
    );
  }
}
