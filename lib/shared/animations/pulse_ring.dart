import 'package:flutter/material.dart';

class PulseRing extends StatefulWidget {
  final Color color;
  final double size;
  final Widget child;

  const PulseRing({
    super.key,
    required this.color,
    required this.size,
    required this.child,
  });

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final t2 = (_controller.value + 0.5) % 1.0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  _ring(t),
                  _ring(t2),
                ],
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }

  Widget _ring(double progress) {
    final scale = 0.65 + (0.45 * progress);
    final opacity = (1.0 - progress).clamp(0.0, 1.0) * 0.45;
    return Transform.scale(
      scale: scale,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.color.withValues(alpha: opacity),
            width: 2.5,
          ),
        ),
      ),
    );
  }
}
