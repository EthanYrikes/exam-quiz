import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tokens.dart';
import 'paper.dart';

enum NavGlyph { home, practice, wrong, stats }

class NavIcon extends StatelessWidget {
  const NavIcon({super.key, required this.glyph, required this.color, this.size = 22});
  final NavGlyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _NavPainter(glyph: glyph, color: color));
  }
}

class _NavPainter extends CustomPainter {
  _NavPainter({required this.glyph, required this.color});
  final NavGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.save();
    canvas.scale(s, s);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (glyph) {
      case NavGlyph.home:
        final path = Path()
          ..moveTo(3, 10)
          ..lineTo(12, 3.2)
          ..lineTo(21, 10)
          ..moveTo(5.4, 8.6)
          ..lineTo(5.4, 20)
          ..lineTo(18.6, 20)
          ..lineTo(18.6, 8.6)
          ..moveTo(9.8, 20)
          ..lineTo(9.8, 13.4)
          ..lineTo(14.2, 13.4)
          ..lineTo(14.2, 20);
        canvas.drawPath(path, p);
        break;
      case NavGlyph.practice:
        final path = Path()
          ..moveTo(12, 6.6)
          ..cubicTo(9.2, 4.6, 5.4, 4.4, 2.8, 5.8)
          ..lineTo(2.8, 18.8)
          ..cubicTo(5.4, 17.4, 9.2, 17.6, 12, 19.6)
          ..cubicTo(14.8, 17.6, 18.6, 17.4, 21.2, 18.8)
          ..lineTo(21.2, 5.8)
          ..cubicTo(18.6, 4.4, 14.8, 4.6, 12, 6.6)
          ..close();
        canvas.drawPath(path, p);
        canvas.drawLine(const Offset(12, 6.6), const Offset(12, 19.6), p);
        break;
      case NavGlyph.wrong:
        final path = Path()
          ..moveTo(6, 3.4)
          ..lineTo(14.6, 3.4)
          ..lineTo(19, 7.8)
          ..lineTo(19, 20.6)
          ..lineTo(6, 20.6)
          ..close()
          ..moveTo(14.6, 3.4)
          ..lineTo(14.6, 7.8)
          ..lineTo(19, 7.8);
        canvas.drawPath(path, p);
        canvas.drawLine(const Offset(9.4, 12.2), const Offset(14.8, 17.2), p);
        canvas.drawLine(const Offset(14.8, 12.2), const Offset(9.4, 17.2), p);
        break;
      case NavGlyph.stats:
        canvas.drawLine(const Offset(3.4, 20), const Offset(20.6, 20), p);
        canvas.drawLine(const Offset(6, 20), const Offset(6, 12.5), p);
        canvas.drawLine(const Offset(12, 20), const Offset(12, 6.5), p);
        canvas.drawLine(const Offset(18, 20), const Offset(18, 9.8), p);
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NavPainter old) => old.glyph != glyph || old.color != color;
}

class JidiNavBar extends StatelessWidget {
  const JidiNavBar({super.key, required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (NavGlyph.home, '首页'),
    (NavGlyph.practice, '练习'),
    (NavGlyph.wrong, '错题'),
    (NavGlyph.stats, '统计'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: JColor.paper,
        border: Border(top: BorderSide(color: JColor.line)),
      ),
      padding: EdgeInsets.only(bottom: math.max(0, bottom - 2)),
      child: SizedBox(
        height: 58,
        child: Row(
          children: List.generate(_items.length, (i) {
            final active = i == index;
            final color = active ? JColor.verm : JColor.ink3;
            return Expanded(
              child: Pressable(
                onTap: () => onChanged(i),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        NavIcon(glyph: _items[i].$1, color: color, size: 22),
                        const SizedBox(height: 4),
                        Text(
                          _items[i].$2,
                          style: JText.sansStyle(
                            size: 11.5,
                            color: color,
                            weight: active ? FontWeight.w500 : FontWeight.w400,
                            letterSpacing: 1.2,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                    if (active)
                      Positioned(
                        top: 3,
                        child: Container(width: 12, height: 2, color: JColor.verm),
                      ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
