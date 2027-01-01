import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_scene.dart';
import 'body_screen.dart';
import 'hill.dart';
import 'progress_screen.dart';
import 'weight_screen.dart';
import 'weight_sheet.dart';

typedef WeightPoint = (DateTime, double);

/// The weights of the last [days], or all of them when that leaves fewer than
/// two. Oldest first.
List<WeightPoint> weightPoints(Map<String, double> weight, [int? days]) {
  final all = [
    for (final MapEntry(:key, :value) in weight.entries)
      (DateTime.parse(key), value),
  ];
  if (days == null) return all;
  final from = addDays(DateTime.now(), -days);
  final recent = [
    for (final p in all)
      if (!p.$1.isBefore(from)) p,
  ];
  return recent.length < 2 ? all : recent;
}

/// What the [at]th point says under its number: its date, or for the last one
/// how far it is from the first.
String weightNote(AppLocalizations l, List<WeightPoint> points, int? at) {
  if (points.length < 2) return l.firstWeight;
  if (at != null && at != points.length - 1) return l.longDate(points[at].$1);
  final change = points.last.$2 - points.first.$2;
  final since = l.shortMonthDay(points.first.$1);
  return change.abs() < 0.05
      ? l.sameWeight(since)
      : l.weightThan(
          '${formatNumber(change.abs(), decimals: 1)} ${l.kg}',
          change < 0,
          since,
        );
}

/// The last three months as a hill with a ball on it.
class WeightStory extends StatefulWidget {
  final Map<String, double> weight;

  const WeightStory(this.weight, {super.key});

  @override
  State<WeightStory> createState() => _WeightStoryState();
}

class _WeightStoryState extends State<WeightStory> {
  late var _points = weightPoints(widget.weight, 90);
  int? _at;

  @override
  void didUpdateWidget(WeightStory old) {
    super.didUpdateWidget(old);
    if (old.weight == widget.weight) return;
    _points = weightPoints(widget.weight, 90);
    _at = null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_points.isEmpty) {
      return Story(
        World.calm,
        title: l.noWeight,
        note: l.noWeightNote,
        buttons: [
          (l.logWeight, () => logWeight(context)),
          (l.body, () => open(context, const BodyScreen())),
        ],
        drawing: (_) => const _Scales(),
      );
    }
    final shown = _points[_at ?? _points.length - 1];
    return Story(
      World.calm,
      title: '${formatNumber(shown.$2, decimals: 1)} ${l.kg}',
      note: weightNote(l, _points, _at),
      words: 0.24,
      bleeds: true,
      buttons: [
        (l.logWeight, () => logWeight(context)),
        (l.more, () => open(context, const WeightScreen())),
        (l.body, () => open(context, const BodyScreen())),
      ],
      drawing: (low) => Hill(
        points: _points,
        goal: context.watch<FitnessProvider>().weightGoal,
        low: low,
        onPick: (i) => setState(() => _at = i),
      ),
    );
  }
}

/// Him with the scales, before there is a hill.
class _Scales extends StatefulWidget {
  const _Scales();

  @override
  State<_Scales> createState() => _ScalesState();
}

class _ScalesState extends State<_Scales> {
  final _pet = Pet(x: 195, y: 0, instead: 'scales')
    ..be(Habitually.hold, item: 'scales');

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _pet
        ..x = box.maxWidth / 2
        ..y = box.maxHeight - 34
        ..scale = ((box.maxHeight - 34) / 290).clamp(0.3, 1);
      return CustomPaint(
        painter: HabitGround(
          World.of(context),
          60,
          mirror: Directionality.of(context) == TextDirection.rtl,
        ),
        child: PetView(_pet),
      );
    },
  );
}
