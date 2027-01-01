import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/recipes.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'cook_screen.dart';
import 'recipe_bits.dart';
import 'write_recipe_screen.dart';

/// One recipe: cook for more people and every amount follows.
class RecipeScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeScreen(this.recipe, {super.key});

  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  static const _hero = 330.0;

  late Recipe _recipe = widget.recipe;
  late int _for = _recipe.portions;

  /// What is already on the counter.
  final _ticked = <int>{};
  final _pet = Pet(x: 312, y: 300, scale: 0.6, flip: true, instead: null);

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  void _cook([int step = 0]) =>
      open(context, CookScreen(_recipe, portions: _for, step: step));

  Future<void> _more() async {
    final l = AppLocalizations.of(context);
    final change = await showSheet<bool>(
      context,
      Builder(
        builder: (sheet) => Panel.rows(
          children: [
            ItemRow(
              art: 'pen',
              title: l.changeRecipe,
              onTap: () => Navigator.pop(sheet, true),
            ),
            ItemRow(
              art: 'letter',
              title: l.delete,
              onTap: () => Navigator.pop(sheet, false),
            ),
          ],
        ),
      ),
      title: _recipe.name,
    );
    if (change == null || !mounted) return;
    if (change) {
      final changed = await Navigator.push<Recipe>(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => WriteRecipeScreen(recipe: _recipe),
        ),
      );
      if (changed == null || !mounted) return;
      setState(() {
        _recipe = changed;
        _for = changed.portions;
        _ticked.clear();
      });
      return;
    }
    final recipes = context.read<RecipeProvider>();
    await recipes.remove(_recipe);
    if (!mounted) return;
    showMessage(
      context,
      l.removed(_recipe.name),
      onUndo: () => recipes.save(_recipe),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = recipeWorld(_recipe);
    final safe = MediaQuery.viewPaddingOf(context);
    final scaled = _for / _recipe.portions;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        bottomNavigationBar: ColoredBox(
          color: world.deep,
          child: InWorld(
            world,
            paint: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, max(16, safe.bottom)),
              child: Row(
                children: [
                  if (!_recipe.isOwn) ...[
                    KeepButton(_recipe, color: world.field),
                    const SizedBox(width: 6),
                  ],
                  BigButton(
                    l.logIt,
                    quiet: true,
                    color: world.field,
                    onPressed: () async {
                      if (await logRecipe(context, _recipe)) {
                        _pet.act(PetAct.eat, item: foodArt(_recipe.name));
                      }
                    },
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: BigButton(
                      l.cook,
                      onPressed: _recipe.steps.isEmpty ? null : _cook,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _top(l, world),
                ColoredBox(
                  color: world.deep,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _facts(l, world),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 14),
                          child: Text(
                            l.inOnePortion,
                            style: const TextStyle(fontSize: 17),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: world.field,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: CountRow(
                            label: l.cookFor,
                            value: _for.toDouble(),
                            onChanged: (v) => setState(() => _for = v.round()),
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final (i, item) in _recipe.ingredients.indexed)
                          _ingredient(l, i, item, scaled),
                        const SizedBox(height: 18),
                        for (final (i, step) in _recipe.steps.indexed)
                          _step(l, world, i, step),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _top(AppLocalizations l, World world) {
    final photos = _recipe.photos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              TopIcon(
                'back',
                MaterialLocalizations.of(context).backButtonTooltip,
                () => Navigator.maybePop(context),
              ),
              const Spacer(),
              if (_recipe.isOwn) TopIcon('more', l.more, _more),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: Semantics(
            header: true,
            child: Text(
              _recipe.name,
              style: TextStyle(
                fontSize: 44,
                height: l.isArabic ? 1.25 : 1,
                letterSpacing: l.isArabic ? 0 : -1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        SizedBox(
          height: _hero - 90,
          child: LayoutBuilder(
            builder: (context, box) {
              _pet
                ..x = box.maxWidth * (photos.isEmpty ? 0.8 : 0.88)
                ..y = box.maxHeight - 22
                ..scale = photos.isEmpty ? 0.6 : 0.4;
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: RecipeGround(
                        world,
                        box.maxHeight - 64,
                        mirror: l.isArabic,
                      ),
                    ),
                  ),
                  if (photos.isEmpty)
                    PositionedDirectional(
                      start: 16,
                      bottom: 4,
                      child: ObjectArt(foodArt(_recipe.name), size: 212),
                    )
                  else
                    Positioned.fill(
                      bottom: 16,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: photos.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, i) => Semantics(
                          image: true,
                          label: l.photoNumber(i + 1),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(32),
                            child: SizedBox(
                              width:
                                  box.maxWidth - (photos.length > 1 ? 72 : 32),
                              child: RecipePhoto(photos[i]),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _facts(AppLocalizations l, World world) {
    final portion = _recipe.portion;
    final facts = [
      (formatNumber(portion.calories), l.kcal),
      ('${formatNumber(portion.protein)} ${l.gram}', l.protein),
      ('${formatNumber(portion.carbs)} ${l.gram}', l.carbs),
      ('${formatNumber(portion.fat)} ${l.gram}', l.fats),
    ];
    return Row(
      children: [
        for (final (i, (value, name)) in facts.indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: world.field,
                borderRadius: BorderRadiusDirectional.horizontal(
                  start: Radius.circular(i == 0 ? 26 : 8),
                  end: Radius.circular(i == facts.length - 1 ? 26 : 8),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 25,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(name, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _ingredient(
    AppLocalizations l,
    int i,
    Ingredient item,
    double scaled,
  ) {
    final done = _ticked.contains(i);
    return Pressable(
      selected: done,
      radius: 14,
      scale: 0.98,
      onTap: () => setState(() => done ? _ticked.remove(i) : _ticked.add(i)),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: done ? 0.5 : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  child: Text(
                    item.amount == null
                        ? ''
                        : l.ingredientAmount(item.amount! * scaled, item.unit),
                    style: const TextStyle(
                      fontSize: 21,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 21,
                      height: 1.2,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(AppLocalizations l, World world, int i, RecipeStep step) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Pressable(
          radius: 12,
          scale: 0.98,
          onTap: () => _cook(i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: world.field,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(i == 0 ? 26 : 8),
                bottom: Radius.circular(i == _recipe.steps.length - 1 ? 26 : 8),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    formatNumber(i + 1),
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: step.text,
                      children: [
                        if (step.minutes > 0)
                          TextSpan(
                            text: '  ${l.minutes(step.minutes)}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 20, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
