import 'package:flutter/material.dart';

/// The app's standard tap feedback: the child scales to 0.96 over 160ms
/// while pressed and springs back on release. Honors the system
/// reduced-motion setting.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _down() {
    if (MediaQuery.of(context).disableAnimations) return;
    _controller.forward();
  }

  void _up() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    final scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => _down(),
      onTapUp: widget.onTap == null ? null : (_) => _up(),
      onTapCancel: widget.onTap == null ? null : _up,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(scale: scale, child: widget.child),
    );
  }
}
