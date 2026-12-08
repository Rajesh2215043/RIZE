import 'package:flutter/material.dart';

class RizeLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final double animationProgress;

  const RizeLogo({
    super.key,
    this.size = 64,
    this.showWordmark = false,
    this.animationProgress = 1.0,
  });

  static const String assetPath = 'assets/images/rize_logo.png';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = animationProgress.clamp(0.0, 1.0);
    final radius = size * 0.24;
    final scale = 0.86 + (0.14 * progress);
    final yOffset = (1.0 - progress) * (size * 0.12);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, yOffset),
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: scheme.outline.withValues(alpha: 0.45),
                    width: (size * 0.022).clamp(0.8, 2.0),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  assetPath,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.2),
          Opacity(
            opacity: progress,
            child: Text(
              'RIZE',
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w800,
                letterSpacing: 6,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
