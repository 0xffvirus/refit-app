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
import '../../utils/dishes.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/recipes.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../today/ask_card.dart';
import 'recipe_bits.dart';
import 'recipe_screen.dart';
import 'write_recipe_screen.dart';

/// One recipe fills the screen with its colour. Flick up for the next.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  final _pages = PageController();
  final _pet = Pet(x: 0, y: 0, scale: 0.6, flip: true, instead: null);
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    _pet.dispose();
    super.dispose();
  }

  void _open(Recipe recipe) => open(context, RecipeScreen(recipe));

  Future<void> _find(List<Recipe> all, {bool saved = false}) async {
    final recipe = await showSheet<Recipe>(
      context,
      _FindSheet(all, saved: saved),
      title: AppLocalizations.of(context).findRecipe,
    );
    if (recipe == null || !mounted) return;
    _pages.jumpToPage(all.indexWhere((r) => r.id == recipe.id));
    _open(recipe);
  }

  Future<void> _write() async {
    final written = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const WriteRecipeScreen(),
      ),
    );
    // The newest stands first.
    if (written == null || !mounted) return;
    _pages.jumpToPage(0);
    _pet.act(PetAct.cheer);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final all = [
      ...context.watch<RecipeProvider>().own,
      ...appRecipes(arabic: l.isArabic),
    ];
    _at = min(_at, all.length - 1);
    final world = recipeWorld(all[_at]);
    final safe = MediaQuery.viewPaddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: world.field,
        body: LayoutBuilder(
          builder: (context, box) {
            final ground = box.maxHeight - max(16, safe.bottom) - 196;
            _pet
              ..x = box.maxWidth * 0.82
              ..y = ground + 8;
            return Stack(
              children: [
                PageView.builder(
                  controller: _pages,
                  scrollDirection: Axis.vertical,
                  itemCount: all.length,
                  onPageChanged: (i) {
                    setState(() => _at = i);
                    _pet.kick(Joint.sq, -2.5);
                    _pet.kick(Joint.eF, 6);
                  },
                  itemBuilder: (context, i) => _Card(
                    all[i],
                    ground: ground,
                    onOpen: () => _open(all[i]),
                  ),
                ),
                // He stays while the dishes go by, and lifts his feet for them.
                Positioned.fill(
                  child: IgnorePointer(
                    child: InWorld(
                      world,
                      paint: false,
                      child: AnimatedBuilder(
                        animation: _pages,
                        builder: (context, child) {
                          final page = _pages.hasClients ? _pages.page ?? 0 : 0;
                          return Transform.translate(
                            offset: Offset(0, -26 * sin(page % 1 * pi)),
                            child: child,
                          );
                        },
                        child: PetView(_pet),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 8,
                  end: 8,
                  top: safe.top,
                  child: InWorld(
                    world,
                    paint: false,
                    child: Row(
                      children: [
                        TopIcon(
                          'back',
                          MaterialLocalizations.of(context).backButtonTooltip,
                          () => Navigator.maybePop(context),
                        ),
                        const Spacer(),
                        TopIcon('search', l.findRecipe, () => _find(all)),
                        TopIcon(
                          'mark',
                          l.savedOnes,
                          () => _find(all, saved: true),
                        ),
                        TopIcon('plus', l.writeRecipe, _write),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Recipe recipe;
  final double ground;
  final VoidCallback onOpen;

  const _Card(this.recipe, {required this.ground, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = recipeWorld(recipe);
    final safe = MediaQuery.viewPaddingOf(context);
    final portion = recipe.portion;
    final top = safe.top + 52;
    final width = MediaQuery.sizeOf(context).width;
    // A photo fills more than a drawing does.
    final art = min(
      width * (recipe.photos.isEmpty ? 0.68 : 0.95),
      ground - top - (recipe.photos.isEmpty ? 90 : 130),
    );
    return InWorld(
      world,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: RecipeGround(
                world,
                ground - 34,
                mirror: l.isArabic,
                sun: recipe.photos.isEmpty,
              ),
            ),
          ),
          PositionedDirectional(
            start: 22,
            end: 22,
            top: top,
            height: max(84, ground - art - top),
            child: FittedWords(
              title: recipe.name,
              note: '',
              size: 68,
              arabic: l.isArabic,
            ),
          ),
          if (recipe.photos.isEmpty)
            PositionedDirectional(
              start: 10,
              top: ground - art * 0.94,
              child: Pressable(
                onTap: onOpen,
                label: recipe.name,
                child: ObjectArt(foodArt(recipe.name), size: art),
              ),
            )
          else
            PositionedDirectional(
              start: 16,
              end: 16,
              top: ground - art + 8,
              height: art - 24,
              child: Pressable(
                onTap: onOpen,
                label: recipe.name,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: RecipePhoto(recipe.photos.first),
                ),
              ),
            ),
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: max(16, safe.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      spacing: 20,
                      children: [
                        _fact(formatNumber(portion.calories), l.kcal),
                        _fact(
                          '${formatNumber(portion.protein)} ${l.gram}',
                          l.isArabic ? l.protein : l.protein.toLowerCase(),
                        ),
                        if (recipe.minutes > 0)
                          _fact(
                            formatNumber(recipe.minutes),
                            l.minutesWord(recipe.minutes),
                          ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (!recipe.isOwn) ...[
                      KeepButton(recipe, color: world.field),
                      const SizedBox(width: 6),
                    ],
                    Expanded(child: BigButton(l.makeThis, onPressed: onOpen)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fact(String value, String unit) => Text.rich(
    TextSpan(
      text: value,
      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
      children: [
        TextSpan(
          text: ' $unit',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w400),
        ),
      ],
    ),
  );
}

enum _Cut { saved, own, quick, protein }

class _FindSheet extends StatefulWidget {
  final List<Recipe> all;
  final bool saved;

  const _FindSheet(this.all, {required this.saved});

  @override
  State<_FindSheet> createState() => _FindSheetState();
}

class _FindSheetState extends State<_FindSheet> {
  String _query = '';
  late _Cut? _cut = widget.saved ? _Cut.saved : null;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final saved = context.watch<RecipeProvider>().saved;
    final query = normalizeArabic(_query.trim());
    final found = [
      for (final r in widget.all)
        if (normalizeArabic(r.name).contains(query) &&
            switch (_cut) {
              null => true,
              _Cut.saved => saved.contains(r.id),
              _Cut.own => r.isOwn,
              _Cut.quick => r.minutes > 0 && r.minutes <= 30,
              _Cut.protein => r.portion.protein >= 30,
            })
          r,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (text) => setState(() => _query = text),
          decoration: InputDecoration(hintText: l.aDish),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 3.4,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (cut, label) in [
              (_Cut.saved, l.savedOnes),
              (_Cut.own, l.yours),
              (_Cut.quick, l.quickOnes),
              (_Cut.protein, l.highProtein),
            ])
              Choice(
                label: label,
                selected: _cut == cut,
                onTap: () => setState(() => _cut = _cut == cut ? null : cut),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (found.isEmpty)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(l.noRecipe, style: const TextStyle(fontSize: 19)),
          )
        else
          Panel.rows(
            children: [
              for (final r in found)
                ItemRow(
                  picture: RecipeArt(r, size: 56),
                  title: r.name,
                  subtitle: r.minutes > 0 ? l.minutes(r.minutes) : null,
                  value: '${formatNumber(r.portion.calories)} ${l.kcal}',
                  onTap: () => Navigator.pop(context, r),
                ),
            ],
          ),
      ],
    );
  }
}
