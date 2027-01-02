import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/pet_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/dishes.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipes_screen.dart';
import 'add_food_screen.dart';
import 'food_sheets.dart';

/// What was eaten on one day, standing on a table he sits at. Below it: what is
/// eaten often, and the day by meal.
class FoodDiaryScreen extends StatefulWidget {
  final DateTime? date;

  const FoodDiaryScreen({super.key, this.date});

  @override
  State<FoodDiaryScreen> createState() => _FoodDiaryScreenState();
}

class _FoodDiaryScreenState extends State<FoodDiaryScreen> {
  late final FoodProvider _food = context.read<FoodProvider>();
  final _pet = Pet(
    x: 292,
    y: 414,
    scale: 0.84,
    flip: true,
    shadow: false,
    tail: false,
  );
  List<Food> _known = const [];

  /// What already stands on the table of [_day]. The rest drops onto it.
  Set<String> _laid = {};
  DateTime? _day;

  @override
  void initState() {
    super.initState();
    _food.addListener(_loadKnown);
    Future.microtask(() => _food.setDate(widget.date));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // He sits behind the table. Small, he would vanish there, so he stands on it.
    _pet.y = context.watch<PetService>().mode == PetMode.full ? 414 : 340;
  }

  @override
  void dispose() {
    _food.removeListener(_loadKnown);
    _pet.dispose();
    // Home shows the same provider, so leave it on today.
    Future.microtask(() => _food.setDate(null));
    super.dispose();
  }

  Future<void> _loadKnown() async {
    final known = await DatabaseService().fetchKnownFoods(limit: 9);
    if (mounted) setState(() => _known = known);
  }

  Future<void> _edit(FoodEntry entry) async {
    final food = Food(
      name: entry.name.isEmpty
          ? AppLocalizations.of(context).earlierTotal
          : entry.name,
      calories: entry.calories,
      protein: entry.protein,
      carbs: entry.carbs,
      fat: entry.fat,
    );
    final changed = await showSheet<Portion>(
      context,
      PortionSheet(
        food: food,
        meal: entry.meal,
        onDelete: () => _remove(entry),
        onEdit: () => _retype(entry, food),
      ),
      title: food.name,
      world: World.food,
    );
    if (changed != null) {
      await _food.update(entry, changed.food, meal: changed.meal);
    }
  }

  Future<void> _retype(FoodEntry entry, Food food) async {
    final typed = await showSheet<Food>(context, FoodFormSheet(initial: food));
    if (typed != null) await _food.update(entry, typed);
  }

  Future<void> _remove(FoodEntry entry) async {
    await _food.remove(entry);
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    showMessage(
      context,
      l.removed(entry.name.isEmpty ? l.earlierTotal : entry.name),
      onUndo: () => _food.restore([entry]),
    );
  }

  Future<void> _copy([String? meal]) async {
    final copies = await _food.copyYesterday(meal);
    if (!mounted || copies.isEmpty) return;
    showMessage(
      context,
      AppLocalizations.of(context).addedCount(copies.length),
      onUndo: () async {
        for (final e in copies) {
          await _food.remove(e);
        }
      },
    );
  }

  /// Takes in what is new since the last frame, and has him taste it.
  Set<String> _arrivals() {
    final ids = {for (final e in _food.entries) e.id};
    final sameDay = _day != null && isSameDay(_day!, _food.date);
    final fresh = sameDay ? ids.difference(_laid) : <String>{};
    _laid = ids;
    if (_food.loaded) _day = _food.date;
    if (fresh.isNotEmpty) {
      final name = _food.entries.lastWhere((e) => fresh.contains(e.id)).name;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // On a fast he waits for iftar with you.
        final waits =
            FastingService.instance.phaseAt(DateTime.now())?.fasting ?? false;
        _pet.act(waits ? PetAct.nod : PetAct.eat, item: foodArt(name));
      });
    }
    return fresh;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final food = context.watch<FoodProvider>();
    final fast = context.watch<FastingService>().isFastDay(food.date);
    final world = fast ? World.wine : World.food;
    final below = fast ? World.cellar : World.kitchen;
    final fresh = _arrivals();
    final order = food.meals;
    final laid = [...food.entries]
      ..sort((a, b) {
        final byMeal = order.indexOf(a.meal).compareTo(order.indexOf(b.meal));
        return byMeal != 0 ? byMeal : a.createdAt.compareTo(b.createdAt);
      });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: below.field,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            InWorld(
              world,
              child: Column(
                children: [
                  SizedBox(height: MediaQuery.viewPaddingOf(context).top),
                  _dayRow(l, food, world),
                  FittedBox(
                    fit: BoxFit.fitWidth,
                    child: SizedBox(
                      width: 390,
                      height: _Table.height,
                      child: _table(l, food, laid, fresh),
                    ),
                  ),
                ],
              ),
            ),
            InWorld(
              below,
              child: Padding(
                padding: EdgeInsets.only(
                  top: 16,
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                ),
                child: _below(l, food),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayRow(AppLocalizations l, FoodProvider food, World world) {
    final today = isSameDay(food.date, food.today);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          if (Navigator.canPop(context))
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: AppIcon('close', size: 26, color: world.ink),
              onPressed: () => Navigator.maybePop(context),
            ),
          IconButton(
            tooltip: l.previousDay,
            icon: AppIcon('back', size: 24, color: world.ink),
            onPressed: () => food.setDate(addDays(food.date, -1)),
          ),
          Text(
            today ? l.today : l.shortDate(food.date),
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          if (!today)
            IconButton(
              tooltip: l.nextDay,
              icon: AppIcon('chevron', size: 24, color: world.ink),
              onPressed: () => food.setDate(addDays(food.date, 1)),
            ),
        ],
      ),
    );
  }

  Widget _table(
    AppLocalizations l,
    FoodProvider food,
    List<FoodEntry> laid,
    Set<String> fresh,
  ) {
    final targets = context.watch<FitnessProvider>().macroTargets;
    final kcal = targets['calories'] ?? 0, protein = targets['protein'] ?? 0;
    // shortcut: the table holds 11 dishes, the list below shows every one.
    final dishes = laid.length > 11 ? laid.sublist(laid.length - 11) : laid;
    final n = dishes.length + 1;
    final size = n <= 3
        ? 112.0
        : n == 4
        ? 98.0
        : n <= 6
        ? 84.0
        : 70.0;
    final step = min(size + 10, (366 - size) / max(1, n - 1));

    Widget stand(int i, {required Key key, required Widget child}) =>
        AnimatedPositionedDirectional(
          key: key,
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 260,
          ),
          curve: Curves.easeOutCubic,
          start: 14 + i * step,
          top:
              _Table.edge +
              34 +
              (n > 4 ? (i.isOdd ? 22 : -2) : (i.isOdd ? 12 : 4)) -
              size * 112 / 120,
          width: size,
          height: size,
          child: child,
        );

    return Builder(
      builder: (context) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _WindowPainter(
                World.of(context),
                mirror: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: -_Table.cut,
            height: 404,
            child: GestureDetector(
              onTap: () => _pet.act(PetAct.poke),
              child: PetView(_pet),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TopPainter(World.of(context))),
            ),
          ),
          PositionedDirectional(
            start: 22,
            top: 4,
            width: 200,
            child: Pressable(
              onTap: () => showSheet<void>(context, const TargetsSheet()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatNumber(food.total.calories),
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 92,
                        height: 1,
                        letterSpacing: -4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 178,
                    child: Text(
                      '${kcal > 0 ? l.ofKcal(formatNumber(kcal)) : l.kcal}\n'
                      '${l.gramsOfProtein(formatNumber(food.total.protein), protein > 0 ? formatNumber(protein) : null)}',
                      style: const TextStyle(fontSize: 19, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final (i, e) in dishes.indexed)
            stand(
              i,
              key: ValueKey(e.id),
              child: _Dish(
                entry: e,
                size: size,
                drop: fresh.contains(e.id),
                onTap: () => _edit(e),
              ),
            ),
          stand(
            n - 1,
            key: const ValueKey('plate'),
            child: Pressable(
              label: l.addFood,
              onTap: () => open(context, const AddFoodScreen()),
              child: Stack(
                children: [
                  ObjectArt('plate', size: size),
                  Align(
                    alignment: const Alignment(0, 0.5),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: World.of(context).ink,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AppIcon(
                          'plus',
                          size: 24,
                          color: World.of(context).field,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _below(AppLocalizations l, FoodProvider food) {
    final meal = food.suggestedMeal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: _Heading(_known.isEmpty ? l.dishes : l.eatAgain),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final f in withUsual(_known, meal, arabic: l.isArabic))
                SizedBox(
                  width: 118,
                  child: FoodTile(
                    f,
                    size: 92,
                    onTap: () => logFood(context, f, meal),
                  ),
                ),
            ],
          ),
        ),
        for (final m in food.meals)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 28, 14, 0),
            child: _meal(l, food, m),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 28, 14, 0),
          child: Panel.rows(
            children: [
              ItemRow(
                art: 'recipe',
                title: l.recipes,
                subtitle: l.recipesDesc,
                onTap: () => open(context, const RecipesScreen()),
              ),
            ],
          ),
        ),
        if (food.entries.isEmpty && food.yesterday.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 24, 14, 0),
            child: BigButton(
              l.copyYesterday,
              quiet: true,
              small: true,
              onPressed: _copy,
            ),
          ),
      ],
    );
  }

  Widget _meal(AppLocalizations l, FoodProvider food, String meal) {
    List<FoodEntry> of(List<FoodEntry> all) => [
      for (final e in all)
        if (e.meal == meal) e,
    ];
    final entries = of(food.entries), before = of(food.yesterday);
    final kcal = entries.fold<double>(0, (sum, e) => sum + e.calories);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: Row(
            children: [
              Expanded(child: _Heading(l.mealName(meal))),
              if (kcal > 0)
                Text(
                  '${formatNumber(kcal)} ${l.kcal}',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
        Panel.rows(
          children: [
            for (final e in entries)
              Dismissible(
                key: ValueKey(e.id),
                direction: DismissDirection.endToStart,
                background: const DeleteBackground(),
                onDismissed: (_) => _remove(e),
                child: ItemRow(
                  art: foodArt(e.name),
                  title: e.name.isEmpty ? l.earlierTotal : e.name,
                  subtitle: clockTime(e.createdAt),
                  value: formatNumber(e.calories),
                  onTap: () => _edit(e),
                ),
              ),
            ItemRow(
              icon: Icons.add,
              title: entries.isEmpty ? l.addToMeal(meal) : l.addMore,
              onTap: () => open(context, AddFoodScreen(meal: meal)),
            ),
            if (entries.isEmpty && before.isNotEmpty)
              ItemRow(
                icon: Icons.replay,
                title: l.sameAsYesterday,
                subtitle: [
                  for (final e in before)
                    e.name.isEmpty ? l.earlierTotal : e.name,
                ].join(l.isArabic ? '، ' : ', '),
                onTap: () => _copy(meal),
              ),
          ],
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 30,
        height: 1.25,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// The scene is drawn 390 wide. [cut] is what the day row takes off its top.
abstract final class _Table {
  static const cut = 66.0;
  static const height = 404 - cut;
  static const edge = 332 - cut;
}

/// One thing eaten. It drops onto the table when it is new.
class _Dish extends StatelessWidget {
  final FoodEntry entry;
  final double size;
  final bool drop;
  final VoidCallback onTap;

  const _Dish({
    required this.entry,
    required this.size,
    required this.drop,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: drop ? 0 : 1, end: 1),
    duration: Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 420,
    ),
    curve: Curves.easeOutBack,
    builder: (context, v, child) => Opacity(
      opacity: (v * 2).clamp(0, 1),
      child: Transform.translate(offset: Offset(0, (v - 1) * 70), child: child),
    ),
    child: Pressable(
      label:
          '${entry.name.isEmpty ? AppLocalizations.of(context).earlierTotal : entry.name}, '
          '${formatNumber(entry.calories)} ${AppLocalizations.of(context).kcal}',
      onTap: onTap,
      child: ObjectArt(foodArt(entry.name), size: size),
    ),
  );
}

/// The window behind him.
class _WindowPainter extends CustomPainter {
  final World world;
  final bool mirror;

  _WindowPainter(this.world, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..translate(0, -_Table.cut)
      ..drawPath(
        svgPath('M206 352V182A84 84 0 0 1 374 182V352Z'),
        Paint()..color = world.deep,
      )
      ..drawPath(
        svgPath('M218 352V182A72 72 0 0 1 362 182V352Z'),
        Paint()..color = world.light,
      );
  }

  @override
  bool shouldRepaint(_WindowPainter old) =>
      old.world != world || old.mirror != mirror;
}

class _TopPainter extends CustomPainter {
  final World world;

  _TopPainter(this.world);

  @override
  void paint(Canvas canvas, Size size) {
    void band(double from, double to, Color color) => canvas.drawRect(
      Rect.fromLTRB(0, from, size.width, to),
      Paint()..color = color,
    );
    band(_Table.edge, size.height + 1, world.deeper);
    band(_Table.edge, _Table.edge + 5, world.light.withValues(alpha: 0.5));
    band(size.height - 12, size.height + 1, world.shadow);
  }

  @override
  bool shouldRepaint(_TopPainter old) => old.world != world;
}

/// The day's calories and macros, against the targets when there are any.
class FoodTotals extends StatelessWidget {
  final Food total;
  final VoidCallback? onTap;

  const FoodTotals({super.key, required this.total, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final targets = context.watch<FitnessProvider>().macroTargets;
    final target = targets['calories'] ?? 0;

    Widget macro(String label, double grams, double goal) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            '${formatNumber(grams)} ${l.gram}',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              fontFeatures: tabularFigures,
            ),
          ),
          if (goal > 0) ...[
            const SizedBox(height: 4),
            ProgressLine(grams / goal, color: AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(
              l.ofTarget(formatNumber(goal)),
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );

    return Panel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigNumber(
            formatNumber(total.calories),
            target > 0
                ? '${l.ofTarget(formatNumber(target))} ${l.kcal}'
                : l.kcal,
            size: 32,
          ),
          if (target > 0) ...[
            const SizedBox(height: 8),
            ProgressLine(total.calories / target, color: AppColors.food),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              macro(l.protein, total.protein, targets['protein'] ?? 0),
              const SizedBox(width: 16),
              macro(l.carbs, total.carbs, targets['carbs'] ?? 0),
              const SizedBox(width: 16),
              macro(l.fats, total.fat, targets['fat'] ?? 0),
            ],
          ),
        ],
      ),
    );
  }
}
