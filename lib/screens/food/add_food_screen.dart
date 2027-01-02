import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/food_provider.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/food_database.dart';
import '../../services/pet_service.dart';
import '../../services/plus_service.dart';
import '../../utils/dishes.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/ai_consent.dart';
import '../recipes/recipes_screen.dart';
import 'barcode_screen.dart';
import 'describe_meal_sheet.dart';
import 'food_sheets.dart';

/// Adds [food] to the open day and says so, with the way back.
Future<FoodEntry> logFood(BuildContext context, Food food, String meal) async {
  final l = AppLocalizations.of(context);
  final provider = context.read<FoodProvider>();
  final entry = await provider.add(food, meal: meal);
  if (!context.mounted) return entry;
  showMessage(
    context,
    '${food.name}: ${formatNumber(food.calories)} ${l.kcal}',
    onUndo: () => provider.remove(entry),
  );
  return entry;
}

/// Estimates a meal from words or a photo, lets the person correct it, and
/// logs it.
Future<void> describeMeal(BuildContext context, {required String meal}) async {
  final l = AppLocalizations.of(context);
  final guess = await showSheet<Food>(
    context,
    const DescribeMealSheet(),
    title: l.describeMeal,
    world: World.food,
  );
  if (guess == null || !context.mounted) return;
  final food = await showSheet<Food>(
    context,
    FoodFormSheet(initial: guess, note: l.estimateNote),
  );
  if (food != null && context.mounted) await logFood(context, food, meal);
  if (context.mounted) await offerPlus(context);
}

/// Finds a food and adds it to the open day of the diary.
class AddFoodScreen extends StatefulWidget {
  final String? meal;

  const AddFoodScreen({super.key, this.meal});

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  final _search = TextEditingController();
  final _database = FoodDatabase();
  late String _meal = widget.meal ?? context.read<FoodProvider>().suggestedMeal;

  List<Food> _known = [];
  // Null until products are searched for; [_error] when that failed.
  List<Food>? _products;
  String? _error;
  bool _loading = false;

  /// How many were on the day when the screen opened.
  late final int _before;

  final _scroll = ScrollController();
  final _focus = FocusNode();
  static const _top = 224.0;
  final _pet = Pet(
    x: 92,
    y: 284,
    scale: 0.77,
    flip: true,
    shadow: false,
    tail: false,
    instead: 'pot',
    insteadSize: 0.9,
  );

  @override
  void initState() {
    super.initState();
    _loadKnown();
    _before = context.read<FoodProvider>().entries.length;
    _focus.addListener(() {
      if (!_focus.hasFocus || !_scroll.hasClients) return;
      if (_scroll.offset < _top) {
        _scroll.animateTo(
          _top,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // He looks over the counter. Small, he stands on it.
    _pet.y = context.watch<PetService>().mode == PetMode.full ? 284 : 218;
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _focus.dispose();
    _pet.dispose();
    super.dispose();
  }

  Future<void> _loadKnown() async {
    final query = _search.text.trim();
    final known = await DatabaseService().fetchKnownFoods(
      query: query,
      limit: query.isEmpty ? 12 : 20,
    );
    if (mounted && query == _search.text.trim()) setState(() => _known = known);
  }

  void _onQuery(String _) {
    setState(() {
      _products = null;
      _error = null;
    });
    _loadKnown();
  }

  Future<void> _searchProducts() async {
    final l = AppLocalizations.of(context);
    final query = _search.text.trim();
    if (query.isEmpty || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    List<Food>? found;
    try {
      found = await _database.search(query, arabic: l.isArabic);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (query != _search.text.trim()) return; // typed on meanwhile
      _products = found;
      _error = found == null
          ? l.offline
          : found.isEmpty
          ? l.noProducts
          : null;
    });
  }

  Future<void> _scan() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => BarcodeScreen(meal: _meal)),
    );
    if (mounted) _loadKnown();
  }

  Future<void> _portion(Food food) async {
    final portion = await showSheet<Portion>(
      context,
      PortionSheet(food: food, meal: _meal),
      title: food.name,
      world: World.food,
    );
    if (portion == null || !mounted) return;
    setState(() => _meal = portion.meal);
    await _add(portion.food);
  }

  Future<void> _enter() async {
    final name = _search.text.trim();
    final typed = await showSheet<Food>(context, FoodFormSheet(name: name));
    if (typed != null) await _add(typed);
  }

  Future<void> _recipes() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const RecipesScreen()),
    );
    if (mounted) _loadKnown();
  }

  Future<void> _describe() async {
    await describeMeal(context, meal: _meal);
    if (mounted) _loadKnown();
  }

  Future<void> _add(Food food) async {
    if (!mounted) return;
    HapticFeedback.lightImpact();
    final waits =
        FastingService.instance.phaseAt(DateTime.now())?.fasting ?? false;
    _pet.act(waits ? PetAct.nod : PetAct.eat, item: foodArt(food.name));
    await logFood(context, food, _meal);
    if (mounted) _loadKnown();
  }

  Future<void> _pickMeal() async {
    final l = AppLocalizations.of(context);
    final meals = context.read<FoodProvider>().meals;
    final meal = await showSheet<String>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            for (final m in meals)
              ItemRow(
                title: l.mealName(m),
                trailing: m == _meal ? const AppIcon('check', size: 26) : null,
                onTap: () => Navigator.pop(sheet, m),
              ),
          ],
        ),
      ),
      title: l.whichMeal,
      world: World.food,
    );
    if (meal != null && mounted) setState(() => _meal = meal);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = _search.text.trim();
    final common = dishes(arabic: l.isArabic, query: query);
    final names = {for (final f in _known) f.name};
    final rest = [
      for (final f in common)
        if (!names.contains(f.name)) f,
    ];
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final added = context.watch<FoodProvider>().entries.length - _before;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: World.food.field,
        bottomNavigationBar: InWorld(World.kitchen, child: _doors(l, bottom)),
        body: InWorld(
          World.food,
          child: SafeArea(
            bottom: false,
            child: ColoredBox(
              // What shows when the short list is pulled up.
              color: World.kitchen.field,
              child: CustomScrollView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(child: _header(l, added)),
                  PinnedHeaderSliver(
                    child: InWorld(World.kitchen, child: _field(l)),
                  ),
                  SliverToBoxAdapter(
                    child: InWorld(
                      World.kitchen,
                      child: Container(
                        // Few results still let the header scroll away.
                        constraints: BoxConstraints(
                          minHeight: query.isEmpty
                              ? 0
                              : MediaQuery.sizeOf(context).height,
                        ),
                        alignment: Alignment.topCenter,
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 32),
                        child: query.isEmpty
                            ? _shelves(l, rest)
                            : _results(l, query, rest),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l, int added) => ClipRect(
    child: Container(
      color: World.food.field,
      height: _top,
      child: Stack(
        children: [
          PositionedDirectional(
            end: 0,
            top: 0,
            width: 190,
            height: 230,
            child: GestureDetector(
              onTap: () => _pet.act(PetAct.poke),
              child: PetView(_pet),
            ),
          ),
          // The counter, whose rounded edge he looks over.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 34,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: World.kitchen.field,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 8,
            top: 0,
            child: IconButton(
              tooltip: l.close,
              icon: AppIcon('close', size: 28, color: World.food.ink),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          PositionedDirectional(
            start: 22,
            top: 52,
            width: 200,
            bottom: 34,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: SizedBox(
                      width: 200,
                      child: Semantics(
                        header: true,
                        child: Text(
                          l.whatDidYouEat,
                          style: TextStyle(
                            fontSize: 44,
                            height: l.isArabic ? 1.25 : 0.95,
                            letterSpacing: l.isArabic ? 0 : -1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Pressable(
                  onTap: _pickMeal,
                  radius: 12,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l.forMeal(_meal),
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const AppIcon('down', size: 22),
                        if (added > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: World.food.ink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              formatNumber(added),
                              semanticsLabel: l.addedCount(added),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: World.food.field,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _field(AppLocalizations l) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
    child: Column(
      children: [
        TextField(
          controller: _search,
          focusNode: _focus,
          onChanged: _onQuery,
          onSubmitted: (_) => _searchProducts(),
          textInputAction: TextInputAction.search,
          style: TextStyle(color: World.kitchen.ink, fontSize: 20),
          cursorColor: World.kitchen.ink,
          decoration: InputDecoration(
            hintText: l.searchFood,
            hintStyle: TextStyle(color: World.kitchen.quiet),
            fillColor: World.kitchen.deep,
            focusedBorder: UnderlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide(color: World.food.field, width: 2),
            ),
            prefixIcon: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: AppIcon('search', size: 24, color: World.kitchen.ink),
              ),
            ),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l.delete,
                    icon: AppIcon('close', size: 22, color: World.kitchen.ink),
                    onPressed: () {
                      _search.clear();
                      _onQuery('');
                    },
                  ),
          ),
        ),
        SizedBox(
          height: 8,
          child: _loading
              ? Center(
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: World.food.field,
                    backgroundColor: World.kitchen.deep,
                  ),
                )
              : null,
        ),
      ],
    ),
  );

  /// The other ways in, under the thumb.
  Widget _doors(AppLocalizations l, double bottom) {
    final doors = [
      ('barcode', l.doorScan, l.scanBarcode, _scan),
      if (context.watch<PlusService>().hasAi)
        ('mic', l.doorSay, l.describeMeal, _describe),
      ('edit', l.doorType, l.typeItIn, _enter),
      ('list', l.recipes, l.recipes, _recipes),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 8, 12, max(12, bottom - 10)),
      child: Row(
        children: [
          for (final (i, (icon, text, label, onTap)) in doors.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: Pressable(
                label: label,
                onTap: onTap,
                child: Container(
                  height: 78,
                  decoration: BoxDecoration(
                    color: World.food.field,
                    borderRadius: BorderRadiusDirectional.horizontal(
                      start: Radius.circular(i == 0 ? 26 : 8),
                      end: Radius.circular(i == doors.length - 1 ? 26 : 8),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(icon, size: 28, color: World.food.ink),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 18,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: World.food.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _shelves(AppLocalizations l, List<Food> rest) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_known.isNotEmpty) ...[
        _heading(l.eatAgain),
        _grid(_known.take(6).toList()),
      ],
      _heading(l.dishes),
      _grid(_mixed(rest)),
      _note(l.dishesNote),
    ],
  );

  Widget _results(AppLocalizations l, String query, List<Food> rest) {
    final products = _products ?? const <Food>[];
    final nothing = _known.isEmpty && rest.isEmpty && products.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (nothing && _products == null && _error == null)
          _heading(l.notHereYet(query)),
        if (_known.isNotEmpty) _foods(_known),
        if (_known.isNotEmpty && rest.isNotEmpty) const SizedBox(height: 3),
        if (rest.isNotEmpty) _foods(rest),
        const SizedBox(height: 16),
        if (_error != null) _note(_error!),
        if (products.isEmpty)
          BigButton(
            l.searchOnline(query),
            small: true,
            onPressed: _searchProducts,
          )
        else ...[
          _heading(l.products),
          _foods(products),
          _note(l.offCredit),
        ],
        if (nothing) ...[
          const SizedBox(height: 6),
          BigButton(l.typeItIn, small: true, quiet: true, onPressed: _enter),
        ],
      ],
    );
  }

  /// The same drawing not three times in a row.
  List<Food> _mixed(List<Food> foods) {
    final seen = <String, int>{};
    final turns = [
      for (final f in foods)
        (f, seen.update(foodArt(f.name), (n) => n + 1, ifAbsent: () => 0)),
    ];
    mergeSort(turns, compare: (a, b) => a.$2.compareTo(b.$2));
    return [for (final (food, _) in turns) food];
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 28,
          height: 1.25,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
    child: Text(
      text,
      style: TextStyle(fontSize: 17, color: World.kitchen.quiet),
    ),
  );

  Widget _grid(List<Food> foods) => Column(
    children: [
      for (var i = 0; i < foods.length; i += 3)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + 3; j++)
                Expanded(
                  child: j < foods.length
                      ? FoodTile(foods[j], onTap: () => _add(foods[j]))
                      : const SizedBox(),
                ),
            ],
          ),
        ),
    ],
  );

  Widget _foods(List<Food> foods) {
    final l = AppLocalizations.of(context);
    return Panel.rows(
      children: [
        for (final food in foods)
          ItemRow(
            art: foodArt(food.name),
            title: food.name,
            subtitle:
                '${formatNumber(food.calories)} ${l.kcal}'
                '${food.per100g ? ' / 100 ${l.gram}' : ''}',
            onTap: () => _portion(food),
            trailing: food.per100g
                ? null
                : IconButton(
                    icon: AppIcon('plus', size: 24, color: World.kitchen.ink),
                    tooltip: '${l.log} ${food.name}',
                    onPressed: () => _add(food),
                  ),
          ),
      ],
    );
  }
}
