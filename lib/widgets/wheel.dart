import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../utils/number_input.dart';
import '../utils/world.dart';
import 'ui.dart';

/// A number that is turned with the thumb. Tap the number to type it, which
/// also gives the values between two marks.
class Wheel extends StatefulWidget {
  final double min, max, step;
  final double value;

  /// How many steps lie between two labels.
  final int every;
  final String unit;
  final String label;
  final ValueChanged<double> onChanged;

  const Wheel({
    super.key,
    required this.min,
    required this.max,
    required this.step,
    required this.value,
    this.every = 10,
    required this.unit,
    required this.label,
    required this.onChanged,
  });

  @override
  State<Wheel> createState() => _WheelState();
}

class _WheelState extends State<Wheel> {
  static const _gap = 13.0;

  late double _value = widget.value.clamp(widget.min, widget.max);
  late int _index = _indexOf(_value);
  late final _scroll = ScrollController(initialScrollOffset: _index * _gap)
    ..addListener(_moved);

  int get _last => ((widget.max - widget.min) / widget.step).round();
  int _indexOf(double value) =>
      ((value - widget.min) / widget.step).round().clamp(0, _last);
  double _valueOf(int index) => widget.min + index * widget.step;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _set(double value) {
    setState(() => _value = value);
    widget.onChanged(value);
  }

  void _moved() {
    final index = (_scroll.offset / _gap).round().clamp(0, _last);
    if (index == _index) return;
    HapticFeedback.selectionClick();
    _index = index;
    _set(_valueOf(index));
  }

  void _go(int index) => _scroll.jumpTo(index.clamp(0, _last) * _gap);

  Future<void> _type() async {
    final value = await askNumber(
      context,
      title: widget.label,
      unit: widget.unit,
      initial: _value,
      whole: widget.step % 1 == 0,
      max: widget.max,
    );
    if (value == null || !mounted) return;
    final exact = value.clamp(widget.min, widget.max).toDouble();
    _go(_indexOf(exact));
    _set(exact);
  }

  String _say(double value) =>
      '${formatNumber(value, decimals: 1)} ${widget.unit}';

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return Column(
      children: [
        Pressable(
          label: '${AppLocalizations.of(context).typeNumber}. ${_say(_value)}',
          onTap: _type,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatNumber(_value, decimals: 1),
                  style: const TextStyle(
                    fontSize: 100,
                    height: 1,
                    letterSpacing: -5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  widget.unit,
                  style: const TextStyle(
                    fontSize: 34,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          slider: true,
          label: widget.label,
          value: _say(_value),
          increasedValue: _say(_valueOf((_index + 1).clamp(0, _last))),
          decreasedValue: _say(_valueOf((_index - 1).clamp(0, _last))),
          onIncrease: () => _go(_index + 1),
          onDecrease: () => _go(_index - 1),
          excludeSemantics: true,
          child: SizedBox(
            height: 88,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  ListView.builder(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    physics: const _Notches(_gap),
                    padding: EdgeInsets.symmetric(
                      horizontal: (box.maxWidth - _gap) / 2,
                    ),
                    itemExtent: _gap,
                    itemCount: _last + 1,
                    itemBuilder: (context, i) => _tick(world, i),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: 6,
                      height: 44,
                      decoration: BoxDecoration(
                        color: world.ink,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tick(World world, int i) {
    final marked = (_valueOf(i) / widget.step).round() % widget.every == 0;
    return Column(
      children: [
        Container(
          width: 4,
          height: marked ? 44 : 26,
          decoration: BoxDecoration(
            color: world.deeper,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        if (marked)
          Expanded(
            child: OverflowBox(
              maxWidth: 90,
              child: Text(
                formatNumber(_valueOf(i), decimals: 1),
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Stops on a mark however it is thrown.
class _Notches extends ScrollPhysics {
  final double gap;

  const _Notches(this.gap, {super.parent});

  @override
  _Notches applyTo(ScrollPhysics? ancestor) =>
      _Notches(gap, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final far = FrictionSimulation(0.05, position.pixels, velocity).finalX;
    final to = ((far / gap).round() * gap).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((to - position.pixels).abs() < 0.1 && velocity.abs() < 1) return null;
    return ScrollSpringSimulation(
      const SpringDescription(mass: 1, stiffness: 120, damping: 22),
      position.pixels,
      to,
      velocity,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
