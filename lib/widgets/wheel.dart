import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../pet/pet.dart';
import '../pet/pet_view.dart';
import '../services/sounds.dart';
import '../utils/dates.dart';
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

  /// Turns the wheel, when there is room for him.
  final Pet? pet;

  /// The number in other words, such as feet and inches. It is then only
  /// turned, not typed.
  final String Function(double value)? say;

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
    this.pet,
    this.say,
  });

  @override
  State<Wheel> createState() => _WheelState();
}

class _WheelState extends State<Wheel> {
  late double _value = widget.value.clamp(widget.min, widget.max);

  /// Quarters need two places.
  late final _decimals = widget.step * 10 % 1 == 0 ? 1 : 2;

  void _set(double value) {
    widget.pet?.turn((value - _value) / widget.step);
    setState(() => _value = value);
    widget.onChanged(value);
  }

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
    _set(value.clamp(widget.min, widget.max).toDouble());
  }

  String _say(double value) =>
      widget.say?.call(value) ??
      '${formatNumber(value, decimals: _decimals)} ${widget.unit}';

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Pressable(
        label: widget.say == null
            ? '${AppLocalizations.of(context).typeNumber}. ${_say(_value)}'
            : _say(_value),
        onTap: widget.say == null ? _type : null,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                widget.say?.call(_value) ??
                    formatNumber(_value, decimals: _decimals),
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
                widget.say == null ? widget.unit : '',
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
      if (widget.pet case final pet?)
        Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: pet.y),
              child: _ruler,
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: LayoutBuilder(
                  builder: (context, box) =>
                      PetView(pet..x = box.maxWidth / 2 - 50),
                ),
              ),
            ),
          ],
        )
      else
        _ruler,
    ],
  );

  Widget get _ruler => Ruler(
    min: widget.min,
    max: widget.max,
    step: widget.step,
    every: widget.every,
    value: _value,
    label: widget.label,
    say: _say,
    onChanged: _set,
  );
}

/// Asks for a number with a [Wheel]. Null when nothing was saved.
Future<double?> askWheel(
  BuildContext context, {
  required String title,
  required String unit,
  required double min,
  required double max,
  required double step,
  required double value,
  int every = 10,
  String? note,
  String? button,
  Pet? pet,
  String Function(double value)? say,
  World world = World.calm,
}) {
  var chosen = value.clamp(min, max).toDouble();
  return showSheet<double>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wheel(
            min: min,
            max: max,
            step: step,
            value: chosen,
            every: every,
            unit: unit,
            label: title,
            pet: pet,
            say: say,
            onChanged: (v) => chosen = v,
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                note,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, height: 1.3),
              ),
            ),
          const SizedBox(height: 16),
          BigButton(
            button ?? AppLocalizations.of(sheet).save,
            onPressed: () => Navigator.pop(sheet, chosen),
          ),
        ],
      ),
    ),
    title: title,
    world: world,
  );
}

/// Asks for a time of day in minutes after midnight, between the hours [min]
/// and [max]. Null when nothing was saved, and no time in the answer when
/// [remove] was chosen.
Future<({int? at})?> askTime(
  BuildContext context, {
  required String title,
  required int at,
  int min = 0,
  int max = 24,
  String? remove,
  World world = World.calm,
}) => showSheet<({int? at})>(
  context,
  _TimeSheet(title: title, at: at, min: min, max: max, remove: remove),
  title: title,
  world: world,
);

class _TimeSheet extends StatefulWidget {
  final String title;
  final int at, min, max;
  final String? remove;

  const _TimeSheet({
    required this.title,
    required this.at,
    required this.min,
    required this.max,
    required this.remove,
  });

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late int _at = widget.at;

  static String _clock(num minutes) =>
      clockTime(DateTime(2000, 1, 1, 0, minutes.round()));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _clock(_at),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                fontSize: 100,
                height: 1,
                letterSpacing: -5,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Ruler(
          min: widget.min.toDouble(),
          // Midnight is where the day starts.
          max: widget.max == 24 ? 24 - 1 / 12 : widget.max.toDouble(),
          step: 1 / 12,
          every: 12,
          value: _at / 60,
          label: widget.title,
          say: (hours) => _clock(hours * 60),
          onChanged: (hours) => setState(() => _at = (hours * 60).round()),
        ),
        const SizedBox(height: 16),
        BigButton(l.save, onPressed: () => Navigator.pop(context, (at: _at))),
        if (widget.remove case final remove?) ...[
          const SizedBox(height: 6),
          BigButton(
            remove,
            quiet: true,
            onPressed: () => Navigator.pop(context, (at: null)),
          ),
        ],
      ],
    );
  }
}

/// The marks of a [Wheel] by themselves. [value] may lie between two marks.
class Ruler extends StatefulWidget {
  final double min, max, step;
  final double value;
  final int every;
  final String label;
  final String Function(double value) say;
  final ValueChanged<double> onChanged;

  /// Labels above the marks, and the needle in the accent of the world.
  final bool inverted;

  const Ruler({
    super.key,
    required this.min,
    required this.max,
    required this.step,
    required this.value,
    required this.every,
    required this.label,
    required this.say,
    required this.onChanged,
    this.inverted = false,
  });

  @override
  State<Ruler> createState() => _RulerState();
}

class _RulerState extends State<Ruler> {
  static const _gap = 13.0;

  late int _index = _indexOf(widget.value);
  late final _scroll = ScrollController(initialScrollOffset: _index * _gap)
    ..addListener(_moved);

  int get _last => ((widget.max - widget.min) / widget.step).round();
  int _indexOf(double value) =>
      ((value - widget.min) / widget.step).round().clamp(0, _last);
  double _valueOf(int index) => widget.min + index * widget.step;

  @override
  void didUpdateWidget(Ruler old) {
    super.didUpdateWidget(old);
    final index = _indexOf(widget.value);
    if (index == _index) return;
    _index = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scroll.jumpTo(_index * _gap);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _moved() {
    final index = (_scroll.offset / _gap).round().clamp(0, _last);
    if (index == _index) return;
    HapticFeedback.selectionClick();
    Sounds.play(Sound.tick);
    _index = index;
    widget.onChanged(_valueOf(index));
  }

  void _go(int index) => _scroll.jumpTo(index.clamp(0, _last) * _gap);

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return Semantics(
      slider: true,
      label: widget.label,
      value: widget.say(widget.value),
      increasedValue: widget.say(_valueOf((_index + 1).clamp(0, _last))),
      decreasedValue: widget.say(_valueOf((_index - 1).clamp(0, _last))),
      onIncrease: () => _go(_index + 1),
      onDecrease: () => _go(_index - 1),
      excludeSemantics: true,
      child: SizedBox(
        height: 88,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            alignment: widget.inverted
                ? Alignment.bottomCenter
                : Alignment.topCenter,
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
                  width: widget.inverted ? 8 : 6,
                  height: widget.inverted ? 52 : 44,
                  decoration: BoxDecoration(
                    color: widget.inverted ? world.pet : world.ink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tick(World world, int i) {
    final marked = (_valueOf(i) / widget.step).round() % widget.every == 0;
    final parts = [
      Container(
        width: 4,
        height: marked ? 44 : 26,
        decoration: BoxDecoration(
          color: marked && widget.inverted ? world.field : world.deeper,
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
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: widget.inverted ? world.field : null,
              ),
            ),
          ),
        ),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: widget.inverted ? 8 : 0),
      child: Column(
        mainAxisAlignment: widget.inverted
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: widget.inverted ? parts.reversed.toList() : parts,
      ),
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
