import 'package:flutter/material.dart';
import '../core/tokens.dart';
import '../widgets/paper.dart';
import '../widgets/seal.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.error, this.onRetry});
  final String? error;
  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null;
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: JSpace.x7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SealMark(size: 76, text: '考', angle: -0.05),
                  const SizedBox(height: JSpace.x6),
                  Text('EXAM', style: JText.serifStyle(size: 42, weight: FontWeight.w600, letterSpacing: 6)),
                  const SizedBox(height: JSpace.x2),
                  Text(
                    '习近平新时代中国特色社会主义思想概论',
                    style: JText.sansStyle(size: 12, color: JColor.ink3, letterSpacing: 1.4),
                  ),
                  const SizedBox(height: JSpace.x1),
                  Text(
                    '2026 春 · 客观题题库',
                    style: JText.sansStyle(size: 11, color: JColor.ink4, letterSpacing: 2),
                  ),
                  const SizedBox(height: JSpace.x9),
                  if (!hasError)
                    AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          final t = ((_c.value + i * 0.22) % 1.0);
                          final o = 0.15 + 0.65 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0);
                          return Container(
                            width: 4,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            color: JColor.verm.withValues(alpha: o),
                          );
                        }),
                      ),
                    )
                  else ...[
                    Text('题库未能展开', style: JText.h3),
                    const SizedBox(height: JSpace.x3),
                    Text(
                      '请返回重试。若问题持续，可重新安装应用。',
                      textAlign: TextAlign.center,
                      style: JText.body.copyWith(color: JColor.ink3),
                    ),
                    const SizedBox(height: JSpace.x6),
                    SealButton(label: '重新加载', expand: false, onPressed: widget.onRetry),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
