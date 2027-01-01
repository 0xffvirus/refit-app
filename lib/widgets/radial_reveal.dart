import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

/// One-shot circular reveal that expands from [origin] (bottom-center by
/// default — where the AI tab button lives) with an accent rim that fades
/// as it passes. Plays once when [play] is true; honors reduced motion.
class RadialReveal extends StatefulWidget {
  const RadialReveal({super.key, required this.child, required this.play});

  final Widget child;

  /// Re-run the reveal whenever this flips false → true.
  final bool play;

  @override
  State<RadialReveal> createState() => _RadialRevealState();
}

class _RadialRevealState extends State<RadialReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void didUpdateWidget(RadialReveal old) {
    super.didUpdateWidget(old);
    if (widget.play && !old.play) {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        if (t >= 1.0) return child!;
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipPath(
              clipper: _CircleClipper(progress: t),
              child: child,
            ),
            CustomPaint(painter: _RimPainter(progress: t)),
          ],
        );
      },
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  _CircleClipper({required this.progress});

  final double progress;

  static Offset origin(Size size) =>
      Offset(size.width / 2, size.height - 40);

  static double maxRadius(Size size) {
    final o = origin(size);
    return math.sqrt(size.width * size.width + o.dy * o.dy) + 40;
  }

  @override
  Path getClip(Size size) {
    final radius = maxRadius(size) * progress;
    return Path()..addOval(Rect.fromCircle(center: origin(size), radius: radius));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.progress != progress;
}

class _RimPainter extends CustomPainter {
  _RimPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = _CircleClipper.maxRadius(size) * progress;
    // Rim is brightest early and fades by ~70% progress.
    final opacity = (1 - progress / 0.7).clamp(0.0, 1.0);
    if (opacity <= 0 || radius <= 0) return;
    final paint = Paint()
      ..color = AppColors.accent.withValues(alpha: opacity * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(_CircleClipper.origin(size), radius, paint);
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.progress != progress;
}
