import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tokens.dart';

class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.value,
    this.size = 148,
    this.stroke = 6,
    this.color = JColor.verm,
    this.center,
  });

  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value: v, stroke: stroke, color: color),
          child: Center(child: center),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.stroke, required this.color});
  final double value;
  final double stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = JColor.line;
    canvas.drawCircle(center, radius, track);
    if (value <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, paint);
    // 起笔处的方印点
    final dot = Paint()..color = color;
    canvas.drawRect(Rect.fromCenter(center: Offset(center.dx, center.dy - radius), width: stroke + 2, height: stroke + 2), dot);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.stroke != stroke || old.color != color;
}

class WeekBarChart extends StatelessWidget {
  const WeekBarChart({super.key, required this.values, this.height = 128});
  final List<int> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxValue = math.max(1, values.fold<int>(0, math.max));
    final labels = List.generate(values.length, (i) {
      final d = DateTime.now().subtract(Duration(days: values.length - 1 - i));
      const names = ['一', '二', '三', '四', '五', '六', '日'];
      return names[d.weekday - 1];
    });
    if (values.every((v) => v == 0)) {
      return SizedBox(
        height: height,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('近七日还没有作答', style: JText.serifStyle(size: 14, color: JColor.ink3, letterSpacing: 1)),
                    const SizedBox(height: 4),
                    Text('做几道题，这里会留下墨痕', style: JText.sansStyle(size: 11, color: JColor.ink4, letterSpacing: 0.5)),
                  ],
                ),
              ),
            ),
            Row(
              children: List.generate(values.length, (i) {
                final isToday = i == values.length - 1;
                return Expanded(
                  child: Column(
                    children: [
                      Container(width: 14, height: 2, color: isToday ? JColor.verm.withValues(alpha: 0.6) : JColor.lineStrong),
                      const SizedBox(height: 7),
                      Text(
                        labels[i],
                        style: JText.sansStyle(
                          size: 11.5,
                          color: isToday ? JColor.verm : JColor.ink3,
                          weight: isToday ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final isToday = i == values.length - 1;
          final factor = values[i] / maxValue;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  values[i] == 0 ? '' : '${values[i]}',
                  style: JText.sansStyle(size: 11, color: isToday ? JColor.verm : JColor.ink3, height: 1.2),
                ),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: factor),
                  duration: Duration(milliseconds: 380 + i * 40),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => Container(
                    width: 16,
                    height: math.max(2, (height - 42) * v),
                    decoration: BoxDecoration(
                      color: isToday ? JColor.verm : JColor.ink3.withValues(alpha: 0.38),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(1)),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  labels[i],
                  style: JText.sansStyle(
                    size: 11.5,
                    color: isToday ? JColor.verm : JColor.ink3,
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

class MasteryRow extends StatelessWidget {
  const MasteryRow({
    super.key,
    required this.label,
    required this.done,
    required this.total,
    required this.correct,
    required this.color,
  });

  final String label;
  final int done;
  final int total;
  final int correct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : correct / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 4, height: 4, color: color),
              const SizedBox(width: 6),
              Text(label, style: JText.sansStyle(size: 13.5, weight: FontWeight.w500, color: JColor.ink)),
              const Spacer(),
              Text(
                '$correct / $total',
                style: JText.serifStyle(size: 13, weight: FontWeight.w600, color: JColor.ink2),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 40,
                child: Text(
                  '${(ratio * 100).round()}%',
                  textAlign: TextAlign.right,
                  style: JText.sansStyle(size: 11.5, color: JColor.ink3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(1),
            child: SizedBox(
              height: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: JColor.line),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: ratio),
                    duration: const Duration(milliseconds: 520),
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
          ),
        ],
      ),
    );
  }
}

class StatBlock extends StatelessWidget {
  const StatBlock({super.key, required this.value, required this.label, this.suffix});
  final String value;
  final String label;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: JText.serifStyle(size: 26, weight: FontWeight.w600, height: 1.1)),
            if (suffix != null) ...[
              const SizedBox(width: 2),
              Text(suffix!, style: JText.sansStyle(size: 11, color: JColor.ink3)),
            ],
          ],
        ),
        const SizedBox(height: 3),
        Text(label, style: JText.sansStyle(size: 11.5, color: JColor.ink3, letterSpacing: 0.6)),
      ],
    );
  }
}
