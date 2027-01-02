import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../services/database_service.dart';
import '../../services/plus_service.dart';
import '../../utils/calculations.dart';
import '../../utils/dates.dart';
import '../../utils/number_input.dart';
import '../../utils/request_sequencer.dart';
import '../../utils/steer.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'days.dart';

const planAimKey = 'plan_aim';
const _changedKey = 'plan_changed', _seenKey = 'plan_seen';

/// How often there can be a new number, in days.
const _every = 7;

typedef MyPlan = ({
  Steer steer,
  int aim,
  double goal,

  /// The formula is one for adults.
  bool young,

  /// Before this day the last change has not shown in the weight yet.
  DateTime? next,
});

/// The plan as it stands on [today].
Future<MyPlan> loadPlan(FitnessProvider fitness, DateTime today) async {
  final days = await loadDays(addDays(today, -steerDays), today);
  final profile = await DatabaseService().fetchUserProfile();
  final prefs = await SharedPreferences.getInstance();
  final kg = days.weight.values.lastOrNull, to = fitness.weightGoal;
  final there = kg == null || to == null ? 0.0 : to - kg;
  var aim =
      prefs.getInt(planAimKey) ??
      (there < -0.5
          ? 0
          : there > 0.5
          ? 2
          : 1);
  final cm = profile.heightCm;
  final light = kg != null && cm != null && bmi(kg, cm) < 18.5;
  // Nobody under the usual weights, or under their own goal, is helped to lose
  // more.
  if (aim == 0 && (light || to != null && there >= 0)) aim = 1;
  final changed = DateTime.tryParse(prefs.getString(_changedKey) ?? '');
  final next = changed == null ? null : addDays(changed, _every);
  final goal = fitness.macroTargets['calories'] ?? 0;
  return (
    steer: steer(
      eaten: days.calories,
      weight: days.weight,
      today: today,
      goal: goal,
      aim: aim,
    ),
    aim: aim,
    goal: goal,
    young: (profile.age ?? 18) < 18,
    next: next != null && next.isAfter(today) ? next : null,
  );
}

/// Whether there is another number to show, which Home says once a week.
Future<bool> planHasNews(FitnessProvider fitness, DateTime today) async {
  final prefs = await SharedPreferences.getInstance();
  final seen = DateTime.tryParse(prefs.getString(_seenKey) ?? '');
  if (seen != null && addDays(seen, _every).isAfter(today)) return false;
  final plan = await loadPlan(fitness, today);
  final advice = plan.steer.advice;
  return advice != null &&
      !plan.young &&
      plan.next == null &&
      advice.kcal != plan.goal;
}

Future<void> planSeen(DateTime today) async =>
    (await SharedPreferences.getInstance()).setString(_seenKey, dateKey(today));

/// How much to eat from now on, worked out from what was eaten and what the
/// weight did.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  final _loads = RequestSequencer();
  MyPlan? _plan;

  DateTime get _today => addDays(DateTime.now(), 0);

  @override
  void initState() {
    super.initState();
    planSeen(_today);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watch<FitnessProvider>();
    context.watch<FoodProvider>();
    _load();
  }

  Future<void> _load() async {
    final token = _loads.next();
    final plan = await loadPlan(context.read<FitnessProvider>(), _today);
    if (mounted && _loads.isCurrent(token)) setState(() => _plan = plan);
  }

  Future<void> _aim(int aim) async {
    HapticFeedback.selectionClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(planAimKey, aim);
    if (mounted) await _load();
  }

  Future<void> _use(int kcal) async {
    final l = AppLocalizations.of(context);
    final fitness = context.read<FitnessProvider>();
    final prefs = await SharedPreferences.getInstance();
    final was = Map.of(fitness.macroTargets);
    final changed = prefs.getString(_changedKey);
    Future<void> set(Map<String, double> to) => fitness.updateMacroTargets(
      calories: to['calories']!,
      protein: to['protein']!,
      carbs: to['carbs']!,
      fat: to['fat']!,
    );
    // Protein and fat belong to the body, so carbs take the change.
    final left = kcal - was['protein']! * 4 - was['fat']! * 9;
    final parts = was['protein']! + was['fat']! + was['carbs']! > 0;
    await prefs.setString(_changedKey, dateKey(_today));
    await set({
      ...was,
      'calories': kcal.toDouble(),
      if (parts) 'carbs': left < 0 ? 0 : (left / 4).roundToDouble(),
    });
    Future<void> undo() async {
      changed == null
          ? await prefs.remove(_changedKey)
          : await prefs.setString(_changedKey, changed);
      await set(was);
    }

    if (mounted) {
      showMessage(
        context,
        l.goalIs('${formatNumber(kcal)} ${l.kcal}'),
        onUndo: undo,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locked = context.watch<PlusService>().locked;
    final plan = _plan;
    final advice = plan == null || plan.young ? null : plan.steer.advice;
    final kcal = advice?.kcal;
    final fresh = advice != null && plan!.next == null && kcal != plan.goal;
    const world = World.food;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        bottomNavigationBar: locked || fresh
            ? Foot(world, [
                Expanded(
                  child: BigButton(
                    locked ? l.withPlus : l.useIt,
                    onPressed: () {
                      if (!needsPlus(context)) _use(kcal!);
                    },
                  ),
                ),
              ])
            : null,
        body: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      TopIcon(
                        'back',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      TopTitle(l.livePlan),
                    ],
                  ),
                ),
                if (plan != null)
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        8,
                        20,
                        24 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      children: [
                        ..._words(l, plan, locked),
                        if (!plan.young) ...[
                          const SizedBox(height: 28),
                          Text(l.planAim, style: const TextStyle(fontSize: 20)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final (i, label) in l.aimLabels.indexed) ...[
                                if (i > 0) const SizedBox(width: 3),
                                Expanded(
                                  child: Choice(
                                    label: label,
                                    selected: plan.aim == i,
                                    onTap: () => _aim(i),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 28),
                          Text(
                            l.planHow,
                            style: TextStyle(
                              fontSize: 18,
                              height: 1.35,
                              color: world.quiet,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _words(AppLocalizations l, MyPlan plan, bool locked) {
    final (:foodDays, :weights, :advice) = plan.steer;
    if (plan.young) return [_title(l, l.livePlan), _note(l.planAdults)];
    if (advice == null) {
      return [
        _title(l, l.planLearning),
        _note(l.planLearningNote),
        const SizedBox(height: 20),
        _Count(l.daysWithFood, foodDays, foodDaysNeeded),
        const SizedBox(height: 14),
        _Count(l.weightsOverDays, weights, weightsNeeded),
      ];
    }
    if (locked) {
      return [
        _title(l, l.planReady),
        _note(l.planReadyNote(foodDays, weights)),
      ];
    }
    final by = advice.kcal - plan.goal.round();
    final change = '${weightOf(advice.perWeek.abs())} ${l.kg}';
    return [
      if (plan.next case final next?) ...[
        _big(l, plan.goal.round()),
        _note(l.planWaits(l.shortMonthDay(next))),
      ] else ...[
        _big(l, advice.kcal),
        _note(
          plan.goal <= 0
              ? l.planFirst
              : by == 0
              ? l.planStays
              : l.planMoves(formatNumber(by.abs()), by > 0),
        ),
      ],
      if (advice.kcal == 1200) _note(l.caloriesFloor),
      const SizedBox(height: 20),
      _note(
        l.planWhy(
          formatNumber(advice.ate),
          // Under this it is only the scales.
          advice.perWeek.abs() < 0.05 ? null : change,
          advice.perWeek > 0,
          formatNumber(advice.burns),
        ),
      ),
    ];
  }

  Widget _title(AppLocalizations l, String text) => Semantics(
    header: true,
    child: Text(
      text,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      style: askStyle(l, 52),
    ),
  );

  Widget _big(AppLocalizations l, int kcal) => Semantics(
    header: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: BigNumber(formatNumber(kcal), l.kcalADay, size: 92),
    ),
  );

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(text, style: const TextStyle(fontSize: 22, height: 1.35)),
  );
}

/// How many of what is needed are there.
class _Count extends StatelessWidget {
  final String label;
  final int has, needs;

  const _Count(this.label, this.has, this.needs);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = World.of(context);
    final n = has > needs ? needs : has;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 20)),
              ),
              Text(
                l.doneOf(n, needs),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < needs; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: i < n ? world.ink : world.deep,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
