import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tokens.dart';
import 'paper.dart';

class SealMark extends StatelessWidget {
  const SealMark({
    super.key,
    this.text = '考',
    this.size = 44,
    this.filled = true,
    this.vertical = false,
    this.angle = -0.045,
    this.color = JColor.verm,
  });

  final String text;
  final double size;
  final bool filled;
  final bool vertical;
  final double angle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final chars = text.characters.toList();
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.1),
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          border: Border.all(color: color, width: size > 30 ? 1.6 : 1.2),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: filled ? JColor.white.withValues(alpha: 0.55) : color.withValues(alpha: 0.5),
              width: 0.7,
            ),
          ),
          child: Center(
            child: vertical
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: chars
                        .map((c) => Text(
                              c,
                              style: TextStyle(
                                fontFamily: JText.serif,
                                fontSize: size * 0.28,
                                height: 1.02,
                                fontWeight: FontWeight.w600,
                                color: filled ? JColor.white : color,
                              ),
                            ))
                        .toList(),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: JText.serif,
                        fontSize: size * 0.34,
                        height: 1,
                        letterSpacing: -0.5,
                        fontWeight: FontWeight.w600,
                        color: filled ? JColor.white : color,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class SealButton extends StatelessWidget {
  const SealButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.filled = true,
    this.expand = true,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool filled;
  final bool expand;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = danger ? JColor.vermDark : JColor.verm;
    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: height,
      width: expand ? double.infinity : null,
      padding: EdgeInsets.symmetric(horizontal: expand ? JSpace.x4 : JSpace.x6),
      decoration: BoxDecoration(
        color: filled ? (enabled ? color : JColor.ink4) : Colors.transparent,
        border: filled ? null : Border.all(color: enabled ? color : JColor.lineStrong, width: 1),
        borderRadius: BorderRadius.circular(JRadius.xs),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: filled ? JColor.white : color),
            const SizedBox(width: JSpace.x2 + 2),
          ],
          Text(
            label,
            style: JText.sansStyle(
              size: 15.5,
              weight: FontWeight.w500,
              color: filled ? JColor.white : color,
              letterSpacing: 2.2,
            ),
          ),
        ],
      ),
    );
    return Pressable(
      enabled: enabled,
      onTap: onPressed,
      child: SizedBox(width: expand ? double.infinity : null, child: child),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.trailing, this.padding});

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: JSpace.x3),
      child: Row(
        children: [
          Container(width: 3, height: 15, color: JColor.verm),
          const SizedBox(width: JSpace.x2 + 1),
          Text(title, style: JText.h3),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

class HairLine extends StatelessWidget {
  const HairLine({super.key, this.indent = 0, this.endIndent = 0, this.color = JColor.line});
  final double indent;
  final double endIndent;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: EdgeInsets.only(left: indent, right: endIndent),
        color: color,
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = '空',
    this.action,
  });

  final String title;
  final String message;
  final String icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x8, vertical: JSpace.x10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: 0.5,
              child: SealMark(text: icon, size: 62, filled: false, angle: -0.04),
            ),
            const SizedBox(height: JSpace.x5),
            Text(title, style: JText.h3, textAlign: TextAlign.center),
            const SizedBox(height: JSpace.x2),
            Text(
              message,
              style: JText.body.copyWith(color: JColor.ink3, height: 1.7),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: JSpace.x6),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 入场淡入 + 轻微上移，用于首屏节奏
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero, this.offset = 10});
  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    final reduce = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (reduce || widget.delay == Duration.zero) {
      _show = true;
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) setState(() => _show = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _show ? 1 : 0,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _show ? Offset.zero : Offset(0, widget.offset / 100),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// 印章落章反馈：用于答对
class StampBurst extends StatefulWidget {
  const StampBurst({super.key, required this.text, required this.color, this.size = 46});
  final String text;
  final Color color;
  final double size;

  @override
  State<StampBurst> createState() => _StampBurstState();
}

class _StampBurstState extends State<StampBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return AnimatedBuilder(
      animation: curved,
      builder: (_, _) => Opacity(
        opacity: math.min(1, curved.value * 2.2),
        child: Transform.rotate(
          angle: -0.08,
          child: Transform.scale(
            scale: 0.72 + 0.28 * curved.value,
            child: SealMark(text: widget.text, size: widget.size, color: widget.color, angle: 0),
          ),
        ),
      ),
    );
  }
}
