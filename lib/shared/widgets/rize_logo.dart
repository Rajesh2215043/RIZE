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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RizeLogoPainter(
              primary: scheme.primary,
              onSurface: scheme.onSurface,
              outline: scheme.outline,
              progress: animationProgress,
            ),
          ),
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.2),
          Text(
            'RIZE',
            style: TextStyle(
              fontSize: size * 0.34,
              fontWeight: FontWeight.w800,
              letterSpacing: 6,
              color: scheme.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}

class _RizeLogoPainter extends CustomPainter {
  final Color primary;
  final Color onSurface;
  final Color outline;
  final double progress;

  _RizeLogoPainter({
    required this.primary,
    required this.onSurface,
    required this.outline,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Minimal outer dial ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..color = outline.withValues(alpha: 0.9 * progress);
    canvas.drawCircle(Offset(cx, cy), w * 0.39, ringPaint);

    // Subtle alarm crown ears at 10 & 2 o'clock
    final earPaint = Paint()
      ..color = primary.withValues(alpha: progress)
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.16, h * 0.22),
      Offset(w * 0.26, h * 0.13),
      earPaint,
    );
    canvas.drawLine(
      Offset(w * 0.84, h * 0.22),
      Offset(w * 0.74, h * 0.13),
      earPaint,
    );

    final riseOffset = (1.0 - progress) * h * 0.1;

    // Rising sun semi-disc in Solar Gold / primary
    final sunRadius = w * 0.24;
    final sunCenter = Offset(cx, h * 0.57 + riseOffset);
    canvas.drawArc(
      Rect.fromCircle(center: sunCenter, radius: sunRadius),
      3.14159265,
      3.14159265,
      true,
      Paint()..color = primary.withValues(alpha: progress),
    );

    // Crisp ascending chevron peak
    final chevron = Path()
      ..moveTo(w * 0.24, h * 0.67 + riseOffset)
      ..lineTo(cx, h * 0.33 + riseOffset)
      ..lineTo(w * 0.76, h * 0.67 + riseOffset)
      ..lineTo(w * 0.66, h * 0.67 + riseOffset)
      ..lineTo(cx, h * 0.45 + riseOffset)
      ..lineTo(w * 0.34, h * 0.67 + riseOffset)
      ..close();
    canvas.drawPath(
      chevron,
      Paint()..color = onSurface.withValues(alpha: progress),
    );

    // Clean horizon line
    final horizonPaint = Paint()
      ..color = onSurface.withValues(alpha: 0.92 * progress)
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.23, h * 0.76),
      Offset(w * 0.77, h * 0.76),
      horizonPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RizeLogoPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.onSurface != onSurface ||
        oldDelegate.outline != outline;
  }
}
