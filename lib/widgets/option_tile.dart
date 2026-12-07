import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import 'paper.dart';

enum OptionState { normal, selected, correct, wrong, dimmed }

class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.option,
    required this.state,
    required this.onTap,
    this.multi = false,
    this.enabled = true,
    this.displayKey,
  });

  final QuestionOption option;
  final OptionState state;
  final VoidCallback? onTap;
  final bool multi;
  final bool enabled;
  final String? displayKey;

  @override
  Widget build(BuildContext context) {
    final (border, bg, letterBg, letterColor, textColor) = switch (state) {
      OptionState.normal => (JColor.line, JColor.paperCard, Colors.transparent, JColor.ink2, JColor.ink),
      OptionState.selected => (JColor.verm, JColor.vermSoft.withValues(alpha: 0.62), JColor.verm, JColor.white, JColor.ink),
      OptionState.correct => (JColor.bamboo, JColor.bambooSoft, JColor.bamboo, JColor.white, JColor.ink),
      OptionState.wrong => (JColor.verm, JColor.vermSoft, JColor.verm, JColor.white, JColor.ink),
      OptionState.dimmed => (JColor.line, JColor.paperCard, Colors.transparent, JColor.ink4, JColor.ink3),
    };

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border, width: state == OptionState.normal || state == OptionState.dimmed ? 1 : 1.4),
        borderRadius: BorderRadius.circular(JRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: letterBg,
              border: Border.all(color: letterBg == Colors.transparent ? JColor.lineStrong : letterBg),
              borderRadius: BorderRadius.circular(JRadius.xs),
            ),
            child: Text(
              displayKey ?? option.key,
              style: JText.serifStyle(
                size: 14,
                weight: FontWeight.w600,
                color: letterColor,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: JSpace.x3),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                option.text,
                style: JText.serifStyle(
                  size: 15.5,
                  height: 1.65,
                  color: textColor,
                  letterSpacing: 0.15,
                ),
              ),
            ),
          ),
          if (state == OptionState.selected && multi)
            const Padding(
              padding: EdgeInsets.only(left: 6, top: 4),
              child: Icon(Icons.check_rounded, size: 17, color: JColor.verm),
            ),
          if (state == OptionState.correct)
            const Padding(
              padding: EdgeInsets.only(left: 6, top: 4),
              child: Icon(Icons.check_rounded, size: 17, color: JColor.bamboo),
            ),
          if (state == OptionState.wrong)
            const Padding(
              padding: EdgeInsets.only(left: 6, top: 4),
              child: Icon(Icons.close_rounded, size: 17, color: JColor.verm),
            ),
        ],
      ),
    );

    if (!enabled) return Opacity(opacity: state == OptionState.dimmed ? 0.62 : 1, child: content);
    return Pressable(onTap: onTap, scale: 0.99, child: content);
  }
}
