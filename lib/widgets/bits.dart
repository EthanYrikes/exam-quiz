import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../models/question.dart';
import 'paper.dart';
import 'seal.dart';

class JidiBar extends StatelessWidget {
  const JidiBar({
    super.key,
    this.title,
    this.leading,
    this.actions = const [],
    this.showDivider = false,
    this.transparent = false,
  });

  final String? title;
  final Widget? leading;
  final List<Widget> actions;
  final bool showDivider;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return SafeArea(
      bottom: false,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x2),
        decoration: BoxDecoration(
          color: transparent ? Colors.transparent : JColor.paper,
          border: showDivider ? const Border(bottom: BorderSide(color: JColor.line)) : null,
        ),
        child: Row(
          children: [
            if (leading != null)
              leading!
            else if (canPop)
              _BarIcon(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop())
            else
              const SizedBox(width: JSpace.x2),
            const SizedBox(width: JSpace.x1),
            if (title != null)
              Expanded(
                child: Text(
                  title!,
                  style: JText.sansStyle(size: 16, weight: FontWeight.w500, color: JColor.ink, letterSpacing: 0.6),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              const Spacer(),
            ...actions,
            const SizedBox(width: JSpace.x2),
          ],
        ),
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: 21, color: JColor.ink),
      ),
    );
  }
}

class BarAction extends StatelessWidget {
  const BarAction({super.key, required this.icon, required this.onTap, this.tooltip, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final button = Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: 21, color: color ?? JColor.ink2),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class TypeTag extends StatelessWidget {
  const TypeTag({super.key, required this.type, this.dense = false});
  final QuestionType type;
  final bool dense;

  Color get _color => switch (type) {
        QuestionType.single => JColor.verm,
        QuestionType.multi => JColor.gold,
        QuestionType.judge => JColor.ink2,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 8, vertical: dense ? 2 : 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.07),
        border: Border.all(color: _color.withValues(alpha: 0.45), width: 0.8),
        borderRadius: BorderRadius.circular(JRadius.xs),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 4, height: 4, color: _color),
          const SizedBox(width: 4),
          Text(
            type.label,
            style: JText.sansStyle(
              size: dense ? 10.5 : 11.5,
              weight: FontWeight.w500,
              color: _color,
              letterSpacing: 0.8,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class PageTag extends StatelessWidget {
  const PageTag({super.key, required this.page});
  final String? page;

  @override
  Widget build(BuildContext context) {
    if (page == null || page!.isEmpty) {
      return Text(
        '页码未标注',
        style: JText.sansStyle(size: 11.5, color: JColor.ink4, letterSpacing: 0.3),
      );
    }
    return Text(
      '教材 P$page',
      style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.5),
    );
  }
}

class JidiProgress extends StatelessWidget {
  const JidiProgress({
    super.key,
    required this.value,
    this.height = 3,
    this.color = JColor.verm,
    this.track = JColor.line,
  });

  final double value;
  final double height;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(1),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.clamp(0, 1)),
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                child: ColoredBox(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.size = 40, this.filled = false, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool filled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? (color ?? JColor.verm) : JColor.paperCard,
          border: Border.all(color: filled ? (color ?? JColor.verm) : JColor.line),
        ),
        child: Icon(icon, size: size * 0.46, color: filled ? JColor.white : (color ?? JColor.ink2)),
      ),
    );
  }
}

Future<bool> showJidiConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
  String cancelLabel = '取消',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    routeSettings: const RouteSettings(name: '/confirm'),
    barrierColor: JColor.ink.withValues(alpha: 0.32),
    builder: (ctx) => Dialog(
      backgroundColor: JColor.paperCard,
      insetPadding: const EdgeInsets.symmetric(horizontal: JSpace.x7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JRadius.md),
        side: const BorderSide(color: JColor.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(JSpace.x6, JSpace.x6, JSpace.x6, JSpace.x5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: JText.h2.copyWith(fontSize: 20)),
            const SizedBox(height: JSpace.x3),
            Text(message, style: JText.body.copyWith(height: 1.7)),
            const SizedBox(height: JSpace.x6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(cancelLabel, style: JText.sansStyle(size: 14, color: JColor.ink3, letterSpacing: 1)),
                ),
                const SizedBox(width: JSpace.x2),
                SealButton(
                  label: confirmLabel,
                  expand: false,
                  height: 42,
                  danger: danger,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

void showJidiToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: JText.sansStyle(size: 13.5, color: JColor.white, height: 1.5)),
        backgroundColor: JColor.ink,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(JSpace.x4, 0, JSpace.x4, JSpace.x6),
        padding: const EdgeInsets.symmetric(horizontal: JSpace.x4, vertical: JSpace.x3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JRadius.xs)),
        duration: const Duration(milliseconds: 1800),
      ),
    );
}

Future<T?> showJidiSheet<T>(
  BuildContext context, {
  required Widget child,
  bool isScrollControlled = true,
  RouteSettings? routeSettings,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    routeSettings: routeSettings,
    backgroundColor: JColor.paper,
    barrierColor: JColor.ink.withValues(alpha: 0.32),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(JRadius.lg)),
      side: BorderSide(color: JColor.line),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: JSpace.x2),
          Container(width: 36, height: 3, decoration: BoxDecoration(color: JColor.lineStrong, borderRadius: BorderRadius.circular(2))),
          Flexible(child: child),
        ],
      ),
    ),
  );
}
