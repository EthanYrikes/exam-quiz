import 'package:flutter/material.dart';
import '../core/tokens.dart';

class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child, this.texture = true});

  final Widget child;
  final bool texture;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: JColor.paper)),
        if (texture)
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.55,
                child: Image.asset(
                  'assets/images/paper_tile.png',
                  repeat: ImageRepeat.repeat,
                  fit: BoxFit.none,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    JColor.paper.withValues(alpha: 0.0),
                    JColor.ink.withValues(alpha: 0.018),
                  ],
                  stops: const [0, 0.4, 1],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(JSpace.x5),
    this.margin,
    this.color = JColor.paperCard,
    this.border = true,
    this.radius = JRadius.sm,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color color;
  final bool border;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: JColor.line, width: 1) : null,
        boxShadow: [
          BoxShadow(color: JColor.ink.withValues(alpha: 0.035), offset: const Offset(0, 2), blurRadius: 0),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return content;
    return _Pressable(onTap: onTap!, child: content);
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.onTap, this.scale = 0.99});
  final Widget child;
  final VoidCallback onTap;
  final double scale;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// 统一的按压反馈容器
class Pressable extends StatelessWidget {
  const Pressable({super.key, required this.child, required this.onTap, this.scale = 0.985, this.enabled = true});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled || onTap == null) return child;
    return _Pressable(onTap: onTap!, scale: scale, child: child);
  }
}
