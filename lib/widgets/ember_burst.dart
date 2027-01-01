import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

/// Accent-colored particle burst fired when a habit is completed. Wrap the
/// completing element and increment [trigger] to fire; particles radiate
/// from the element's center over ~550ms with a spring feel. No-op under
/// reduced motion.
class EmberBurst extends StatefulWidget {
  const EmberBurst({super.key, required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  State<EmberBurst> createState() => _EmberBurstState();
}

class _EmberBurstState extends State<EmberBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  int _playedTrigger = 0;

  @override
  void didUpdateWidget(EmberBurst old) {
    super.didUpdateWidget(old);
    if (widget.trigger != _playedTrigger &&
        !MediaQuery.of(context).disableAnimations) {
      _playedTrigger = widget.trigger;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              if (_controller.value == 0) return const SizedBox.shrink();
              // Zero-size canvas: particles paint outside its bounds
              // (CustomPaint doesn't clip) without inflating the layout.
              return CustomPaint(
                painter: _EmberPainter(progress: _controller.value),
                child: const SizedBox.shrink(),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EmberPainter extends CustomPainter {
  _EmberPainter({required this.progress});

  final double progress;

  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()..color = AppColors.accent;
    // Deterministic pseudo-random spread so tests render the same frame.
    final rnd = math.Random(7);
    for (var i = 0; i < _count; i++) {
      final angle = (i / _count) * 2 * math.pi + rnd.nextDouble() * 0.4;
      final speed = 26 + rnd.nextDouble() * 30;
      final startAt = rnd.nextDouble() * 0.15;
      final t = ((progress - startAt) / (1 - startAt)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      // Ease-out with slight overshoot reads as a springy pop.
      final eased = 1 - math.pow(1 - t, 3);
      final distance = speed * eased;
      final opacity = (1 - t).clamp(0.0, 1.0);
      final radius = 2.5 * (1 - t * 0.5);
      paint.color = AppColors.accent.withValues(alpha: opacity);
      canvas.drawCircle(
        center + Offset(math.cos(angle) * distance, math.sin(angle) * distance),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_EmberPainter old) => old.progress != progress;
}
