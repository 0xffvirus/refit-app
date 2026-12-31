import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../providers/food_provider.dart';
import '../../services/database_service.dart';
import '../../services/food_database.dart';
import '../../services/plus_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dishes.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';
import 'barcode_screen.dart';
import 'describe_meal_sheet.dart';
import 'food_sheets.dart';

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

  @override
  void initState() {
    super.initState();
    _loadKnown();
  }

  @override
  void dispose() {
    _search.dispose();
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
    final l = AppLocalizations.of(context);
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScreen()),
    );
    if (code == null || !mounted) return;
    setState(() => _loading = true);
    Food? food;
    var failed = false;
    try {
      food = await _database.product(code, arabic: l.isArabic);
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (failed) return showMessage(context, l.offline);
    if (food == null) return _enter(note: l.productNotFound);
    await _portion(food);
  }

  Future<void> _portion(Food food) async =>
      _add(await showSheet<Food>(context, PortionSheet(food: food)));

  Future<void> _enter({String? note}) async =>
      _add(await showSheet<Food>(context, FoodFormSheet(note: note)));

  Future<void> _describe() async {
    final l = AppLocalizations.of(context);
    final food = await showSheet<Food>(context, const DescribeMealSheet());
    if (food == null || !mounted) return;
    await _add(
      await showSheet<Food>(
        context,
        FoodFormSheet(initial: food, note: l.estimateNote),
      ),
    );
  }

  Future<void> _add(Food? food) async {
    if (food == null || !mounted) return;
    final l = AppLocalizations.of(context);
    final provider = context.read<FoodProvider>();
    final entry = await provider.add(food, meal: _meal);
    if (!mounted) return;
    showMessage(
      context,
      '${food.name}: ${formatNumber(food.calories)} ${l.kcal}',
      onUndo: () => provider.remove(entry),
    );
    _loadKnown();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final meals = context.watch<FoodProvider>().meals;
    final query = _search.text.trim();
    final common = dishes(arabic: l.isArabic, query: query);
    final names = {for (final f in _known) f.name};

    return Scaffold(
      appBar: AppBar(title: Text(l.addFood)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: _onQuery,
                  onSubmitted: (_) => _searchProducts(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l.searchFood,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner, size: 22),
                      tooltip: l.scanBarcode,
                      onPressed: _loading ? null : _scan,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final (i, meal) in meals.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Choice(
                          label: l.mealName(meal),
                          selected: _meal == meal,
                          onTap: () => setState(() => _meal = meal),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(
                  height: 8,
                  child: _loading
                      ? const Center(
                          child: LinearProgressIndicator(minHeight: 2),
                        )
                      : null,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Panel.rows(
                  children: [
                    if (query.isNotEmpty)
                      ItemRow(
                        icon: Icons.travel_explore_outlined,
                        title: l.searchOnline(query),
                        onTap: _searchProducts,
                      ),
                    if (context.watch<PlusService>().hasAi)
                      ItemRow(
                        icon: Icons.photo_camera_outlined,
                        title: l.describeMeal,
                        onTap: _describe,
                      ),
                    ItemRow(
                      icon: Icons.edit_outlined,
                      title: l.typeItIn,
                      onTap: _enter,
                    ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                if (_products case final products?
                    when products.isNotEmpty) ...[
                  SectionLabel(l.products),
                  _foods(products),
                  _note(l.offCredit),
                ],
                if (_known.isNotEmpty) ...[
                  SectionLabel(l.eatenBefore),
                  _foods(_known),
                ],
                if (common.isNotEmpty) ...[
                  SectionLabel(l.dishes),
                  _foods([
                    for (final f in common)
                      if (!names.contains(f.name)) f,
                  ]),
                  _note(l.dishesNote),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
    ),
  );

  Widget _foods(List<Food> foods) {
    final l = AppLocalizations.of(context);
    return Panel.rows(
      children: [
        for (final food in foods)
          ItemRow(
            title: food.name,
            subtitle:
                '${formatNumber(food.calories)} ${l.kcal}'
                '${food.per100g ? ' / 100 ${l.gram}' : ''}',
            onTap: () => _portion(food),
            trailing: food.per100g
                ? null
                : IconButton(
                    icon: const Icon(Icons.add, size: 20),
                    tooltip: '${l.add} ${food.name}',
                    onPressed: () => _add(food),
                  ),
          ),
      ],
    );
  }
}
