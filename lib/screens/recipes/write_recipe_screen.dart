import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/dishes.dart';
import '../../utils/number_input.dart';
import '../../utils/pantry.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../food/food_sheets.dart';
import 'recipe_bits.dart';

/// Three questions: what it is, what went in and how it is made. The calories
/// add themselves up. Returns the saved [Recipe].
class WriteRecipeScreen extends StatefulWidget {
  /// The one to change, or null for a new one.
  final Recipe? recipe;

  const WriteRecipeScreen({super.key, this.recipe});

  @override
  State<WriteRecipeScreen> createState() => _WriteRecipeScreenState();
}

class _WriteRecipeScreenState extends State<WriteRecipeScreen> {
  static const _worlds = [World.food, World.calm, World.done];

  late final _recipes = context.read<RecipeProvider>();
  late Recipe _draft =
      widget.recipe ??
      _recipes.draft ??
      Recipe(
        id: const Uuid().v4(),
        name: '',
        portions: 4,
        ingredients: const [],
        steps: const [],
        createdAt: DateTime.now(),
      );
  late final _name = TextEditingController(text: _draft.name);
  final _find = TextEditingController();
  final _step = TextEditingController();
  final _stepFocus = FocusNode();

  int _page = 0;
  int _shown = 0;
  bool _saving = false;
  bool _wholePantry = false;

  @override
  void dispose() {
    _name.dispose();
    _find.dispose();
    _step.dispose();
    _stepFocus.dispose();
    super.dispose();
  }

  void _set(Recipe draft) {
    setState(() => _draft = draft);
    // Stopping halfway loses nothing.
    if (widget.recipe == null) _recipes.draft = draft;
  }

  bool get _ready => switch (_page) {
    0 => _draft.name.trim().isNotEmpty,
    1 => _draft.ingredients.isNotEmpty,
    _ => _draft.steps.isNotEmpty || _step.text.trim().isNotEmpty,
  };

  Future<void> _next() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_page < 2) return setState(() => _page++);
    _addStep();
    setState(() => _saving = true);
    final recipe = _draft.copyWith(name: _draft.name.trim());
    try {
      await _recipes.save(recipe);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
    if (widget.recipe == null) _recipes.draft = null;
    if (!mounted) return;
    Navigator.pop(context, recipe);
  }

  Future<void> _pick() async {
    final l = AppLocalizations.of(context);
    try {
      final files = await ImagePicker().pickMultiImage(
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      final names = [for (final f in files) await _recipes.addPhoto(f.path)];
      if (names.isEmpty || !mounted) return;
      _shown = _draft.photos.length;
      _set(_draft.copyWith(photos: [..._draft.photos, ...names]));
    } catch (_) {
      // No permission, or a file that isn't a picture.
      if (mounted) showMessage(context, l.photoFailed);
    }
  }

  void _dropPhoto(AppLocalizations l) {
    final before = _draft.photos;
    _set(_draft.copyWith(photos: [...before]..removeAt(_shown)));
    _shown = max(0, min(_shown, _draft.photos.length - 1));
    showMessage(
      context,
      l.removed(l.photo),
      onUndo: () {
        if (mounted) _set(_draft.copyWith(photos: before));
      },
    );
  }

  void _addStep() {
    final text = _step.text.trim();
    if (text.isEmpty) return;
    _step.clear();
    _set(_draft.copyWith(steps: [..._draft.steps, RecipeStep(text)]));
  }

  void _replace(int i, Ingredient? item) => _set(
    _draft.copyWith(
      ingredients: [
        for (final (k, old) in _draft.ingredients.indexed)
          if (k != i) old else ?item,
      ],
    ),
  );

  void _add(Ingredient item) {
    _find.clear();
    _set(_draft.copyWith(ingredients: [..._draft.ingredients, item]));
  }

  Future<void> _addOther(AppLocalizations l) async {
    final food = await showSheet<Food>(
      context,
      FoodFormSheet(name: _find.text.trim(), note: l.valuesForAll),
    );
    if (food == null || !mounted) return;
    _add(
      Ingredient(
        name: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = _worlds[_page];
    final safe = MediaQuery.viewPaddingOf(context);
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _page--);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: world.field,
          body: InWorld(
            world,
            child: Theme(
              data: _fields(Theme.of(context), world),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 8,
                        end: 20,
                      ),
                      child: Row(
                        children: [
                          TopIcon(
                            _page == 0 ? 'close' : 'back',
                            _page == 0 ? l.close : l.stepBack,
                            () => Navigator.maybePop(context),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: PageMarks(_page, 3)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        key: ValueKey(_page),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: switch (_page) {
                          0 => _cooked(l, world),
                          1 => _went(l, world),
                          _ => _made(l, world),
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        max(16, safe.bottom),
                      ),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _ready && !_saving ? 1 : 0.45,
                        child: BigButton(
                          _page == 2 ? l.save : l.next,
                          onPressed: _ready && !_saving ? _next : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Text fields in the colours of the page.
  ThemeData _fields(ThemeData theme, World world) => theme.copyWith(
    textSelectionTheme: TextSelectionThemeData(cursorColor: world.ink),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      fillColor: world.light,
      hintStyle: TextStyle(color: world.ink.withValues(alpha: 0.72)),
      labelStyle: TextStyle(color: world.ink),
      floatingLabelStyle: TextStyle(color: world.ink),
      focusedBorder: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: world.ink, width: 2),
      ),
    ),
    textTheme: theme.textTheme.apply(
      bodyColor: world.ink,
      displayColor: world.ink,
    ),
  );

  Widget _ask(AppLocalizations l, String question) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 0, 6, 16),
    child: Semantics(
      header: true,
      child: Text(
        question,
        style: TextStyle(
          fontSize: 44,
          height: l.isArabic ? 1.25 : 1,
          letterSpacing: l.isArabic ? 0 : -1.2,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );

  List<Widget> _cooked(AppLocalizations l, World world) => [
    _ask(l, l.whatDidYouCook),
    if (_draft.photos.isEmpty)
      Pressable(
        radius: 40,
        onTap: _pick,
        child: Container(
          height: 240,
          decoration: BoxDecoration(
            color: world.light,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ObjectArt('camera', size: 112),
              const SizedBox(height: 12),
              Text(
                l.addYourPhotos,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      )
    else
      ..._album(l, world),
    const SizedBox(height: 20),
    TextField(
      controller: _name,
      textCapitalization: TextCapitalization.sentences,
      maxLength: 60,
      decoration: InputDecoration(
        labelText: l.itsName,
        hintText: l.recipeNameHint,
        counterText: '',
      ),
      onChanged: (text) => _set(_draft.copyWith(name: text)),
    ),
  ];

  List<Widget> _album(AppLocalizations l, World world) => [
    ClipRRect(
      borderRadius: BorderRadius.circular(40),
      child: SizedBox(
        height: 300,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              image: true,
              label: l.photoNumber(_shown + 1),
              child: RecipePhoto(_draft.photos[_shown]),
            ),
            PositionedDirectional(
              start: 12,
              end: 12,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_shown == 0)
                    _tag(l.theCover, null)
                  else
                    _tag(l.makeCover, () {
                      final photos = [..._draft.photos];
                      photos.insert(0, photos.removeAt(_shown));
                      _shown = 0;
                      _set(_draft.copyWith(photos: photos));
                    }),
                  Pressable(
                    label: '${l.delete}, ${l.photoNumber(_shown + 1)}',
                    radius: 18,
                    onTap: () => _dropPhoto(l),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: world.field,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(child: AppIcon('trash', size: 26)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 6),
    SizedBox(
      height: 72,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final (i, name) in _draft.photos.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Pressable(
                label: l.photoNumber(i + 1),
                selected: i == _shown,
                radius: 20,
                onTap: () => setState(() => _shown = i),
                child: Container(
                  width: 72,
                  padding: EdgeInsets.all(i == _shown ? 4 : 0),
                  decoration: BoxDecoration(
                    color: world.ink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(i == _shown ? 16 : 20),
                    child: RecipePhoto(name),
                  ),
                ),
              ),
            ),
          Pressable(
            label: l.addMorePhotos,
            radius: 20,
            onTap: _pick,
            child: Container(
              width: 72,
              decoration: BoxDecoration(
                color: world.light,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(child: AppIcon('plus', size: 28)),
            ),
          ),
        ],
      ),
    ),
  ];

  Widget _tag(String text, VoidCallback? onTap) {
    final label = Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: World.food.field,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ),
    );
    return onTap == null
        ? label
        : Pressable(radius: 18, onTap: onTap, child: label);
  }

  List<Widget> _went(AppLocalizations l, World world) {
    final portion = _draft.portion;
    final query = normalizeArabic(_find.text);
    final used = {for (final i in _draft.ingredients) i.key};
    final offers = [
      for (final item in pantry)
        if (!used.contains(item.key) &&
            (normalizeArabic(item.ar).contains(query) ||
                normalizeArabic(item.en).contains(query)))
          item,
    ];
    return [
      _ask(l, l.whatWentIn),
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
        child: Row(
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatNumber(portion.calories),
                  style: const TextStyle(
                    fontSize: 84,
                    height: 1,
                    letterSpacing: -3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              l.kcalAPortion(formatNumber(portion.protein)),
              style: const TextStyle(fontSize: 19, height: 1.3),
            ),
          ],
        ),
      ),
      Container(
        decoration: BoxDecoration(
          color: world.deep,
          borderRadius: BorderRadius.circular(26),
        ),
        child: CountRow(
          label: l.portionsLabel,
          value: _draft.portions.toDouble(),
          onChanged: (v) => _set(_draft.copyWith(portions: v.round())),
        ),
      ),
      const SizedBox(height: 10),
      for (final (i, item) in _draft.ingredients.indexed)
        Container(
          margin: const EdgeInsets.only(bottom: 3),
          decoration: BoxDecoration(
            color: world.deep,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(i == 0 ? 26 : 8),
              bottom: Radius.circular(
                i == _draft.ingredients.length - 1 ? 26 : 8,
              ),
            ),
          ),
          child: _item(l, i, item),
        ),
      const SizedBox(height: 12),
      TextField(
        controller: _find,
        decoration: InputDecoration(hintText: l.addIngredient),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final item in offers.take(
            query.isEmpty && !_wholePantry ? 9 : offers.length,
          ))
            Pressable(
              radius: 18,
              onTap: () => _add(
                item.take(item.start, name: item.name(arabic: l.isArabic)),
              ),
              child: Container(
                height: 56,
                padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 14, 0),
                decoration: BoxDecoration(
                  color: world.light,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.art case final art?) ObjectArt(art, size: 38),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        item.name(arabic: l.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (query.isEmpty && !_wholePantry)
            Pressable(
              radius: 18,
              onTap: () => setState(() => _wholePantry = true),
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: world.deep,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    l.more,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      if (query.isNotEmpty) ...[
        const SizedBox(height: 10),
        BigButton(
          l.addWithValues(_find.text.trim()),
          small: true,
          quiet: true,
          onPressed: () => _addOther(l),
        ),
      ],
    ];
  }

  Widget _item(AppLocalizations l, int i, Ingredient item) {
    final known = pantryItem(item.key);
    if (known == null || item.amount == null) {
      return ItemRow(
        art: 'pot',
        title: item.name,
        subtitle: '${formatNumber(item.calories)} ${l.kcal}',
        trailing: IconButton(
          tooltip: '${l.delete} ${item.name}',
          icon: AppIcon('close', size: 24, color: _worlds[_page].ink),
          onPressed: () => _replace(i, null),
        ),
      );
    }
    final step = item.amount! > 100 && known.piece == null ? 50.0 : known.step;
    return CountRow(
      picture: known.art == null ? null : ObjectArt(known.art!, size: 44),
      label: item.name,
      text: l.ingredientAmount(item.amount!, item.unit),
      value: item.amount!,
      min: 0,
      max: 5000,
      step: step,
      onChanged: (v) => _replace(
        i,
        v == 0 ? null : known.take(v, name: item.name, unit: item.unit),
      ),
    );
  }

  List<Widget> _made(AppLocalizations l, World world) => [
    _ask(l, l.howIsItMade),
    for (final (i, step) in _draft.steps.indexed)
      Container(
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 6, 8),
        decoration: BoxDecoration(
          color: world.light,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(i == 0 ? 26 : 8),
            bottom: Radius.circular(i == _draft.steps.length - 1 ? 26 : 8),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                formatNumber(i + 1),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Text(
                step.text,
                style: const TextStyle(fontSize: 20, height: 1.3),
              ),
            ),
            IconButton(
              tooltip: '${l.delete}, ${l.theStep} ${i + 1}',
              icon: AppIcon('close', size: 22, color: world.ink),
              onPressed: () {
                final before = _draft.steps;
                _set(_draft.copyWith(steps: [...before]..removeAt(i)));
                showMessage(
                  context,
                  l.removed(l.theStep),
                  onUndo: () {
                    if (mounted) _set(_draft.copyWith(steps: before));
                  },
                );
              },
            ),
          ],
        ),
      ),
    const SizedBox(height: 12),
    TextField(
      controller: _step,
      focusNode: _stepFocus,
      minLines: 2,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: l.theNextStep,
        hintText: l.stepHint,
      ),
      onChanged: (_) => setState(() {}),
    ),
    const SizedBox(height: 8),
    BigButton(
      l.addThisStep,
      small: true,
      quiet: true,
      onPressed: _step.text.trim().isEmpty
          ? null
          : () {
              _addStep();
              _stepFocus.requestFocus();
            },
    ),
    const SizedBox(height: 20),
    Material(
      color: world.light,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: ItemRow(
        title: l.howLong,
        subtitle: _draft.minutes == 0 ? l.ifYouKnow : null,
        value: _draft.minutes == 0 ? null : l.minutes(_draft.minutes),
        onTap: () async {
          final minutes = await askNumber(
            context,
            title: l.howLong,
            unit: l.minutesWord(0),
            initial: _draft.minutes == 0 ? null : _draft.minutes,
            whole: true,
            max: 1440,
          );
          if (minutes != null && mounted) {
            _set(_draft.copyWith(minutes: minutes.round()));
          }
        },
      ),
    ),
  ];
}
