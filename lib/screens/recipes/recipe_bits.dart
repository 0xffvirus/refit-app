import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe.dart';
import '../../providers/food_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../food/add_food_screen.dart';
import '../food/food_sheets.dart';

/// A recipe's own photo, or the drawing of the dish when it has none.
class RecipeArt extends StatelessWidget {
  final Recipe recipe;
  final double size;
  final double radius;

  const RecipeArt(this.recipe, {super.key, this.size = 48, this.radius = 14});

  @override
  Widget build(BuildContext context) => recipe.photos.isEmpty
      ? ObjectArt(foodArt(recipe.name), size: size)
      : ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox.square(
            dimension: size,
            child: RecipePhoto(recipe.photos.first),
          ),
        );
}

/// One photo from the store, or of a shared recipe from its address, filling
/// its box.
class RecipePhoto extends StatelessWidget {
  final String name;

  const RecipePhoto(this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    final shared = name.startsWith('https://');
    final file = shared ? null : context.watch<RecipeProvider>().photo(name);
    final empty = ColoredBox(
      color: World.of(context).light,
      child: const Center(child: ObjectArt('camera', size: 48)),
    );
    if (shared) {
      return Image.network(
        name,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        frameBuilder: (_, child, frame, _) => frame == null ? empty : child,
        errorBuilder: (_, _, _) => empty,
      );
    }
    if (file == null) return empty;
    return Image.file(
      file,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      // A backup without its photos, or a file that got lost.
      errorBuilder: (_, _, _) => empty,
    );
  }
}

/// A hill, and a pale sun behind what stands on it.
class RecipeGround extends CustomPainter {
  final World world;

  /// Where the hill starts.
  final double ground;
  final bool mirror;
  final bool sun;

  const RecipeGround(
    this.world,
    this.ground, {
    required this.mirror,
    this.sun = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final w = size.width;
    if (sun) {
      canvas.drawCircle(
        Offset(w * 0.385, ground - w * 0.3),
        w * 0.38,
        Paint()..color = world.light,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, ground)
        ..cubicTo(w * 0.28, ground - 24, w * 0.64, ground + 30, w, ground - 2)
        ..lineTo(w, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = world.deep,
    );
  }

  @override
  bool shouldRepaint(RecipeGround old) =>
      old.world != world ||
      old.ground != ground ||
      old.mirror != mirror ||
      old.sun != sun;
}

/// A label with a number that goes up and down.
class CountRow extends StatelessWidget {
  final String label;
  final Widget? picture;
  final String? text;
  final double value;
  final double min, max, step;
  final ValueChanged<double> onChanged;

  const CountRow({
    super.key,
    required this.label,
    this.picture,
    this.text,
    required this.value,
    this.min = 1,
    this.max = 20,
    this.step = 1,
    required this.onChanged,
  });

  void _go(double to) {
    HapticFeedback.selectionClick();
    onChanged(to.clamp(min, max));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = text ?? formatNumber(value);
    Widget button(String icon, String label, double to) => Pressable(
      label: label,
      radius: 18,
      onTap: to < min || to > max ? null : () => _go(to),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: World.of(context).light,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(child: AppIcon(icon, size: 24)),
      ),
    );
    final name = Row(
      children: [
        if (picture != null) ...[picture!, const SizedBox(width: 12)],
        Expanded(
          child: ExcludeSemantics(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 20,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button('minus', l.fewer, value - step),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, maxWidth: 84),
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  shown,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
        button('plus', l.moreOf, value + step),
      ],
    );
    return Semantics(
      container: true,
      label: '$label, $shown',
      explicitChildNodes: true,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          picture == null ? 20 : 16,
          8,
          8,
          8,
        ),
        // Large words get a line of their own.
        child: MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [name, const SizedBox(height: 8), buttons],
              )
            : Row(
                children: [
                  Expanded(child: name),
                  const SizedBox(width: 8),
                  buttons,
                ],
              ),
      ),
    );
  }
}

/// How far along a few pages one is.
class PageMarks extends StatelessWidget {
  final int at, of;

  const PageMarks(this.at, this.of, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        for (var i = 0; i < of; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 10,
              decoration: BoxDecoration(
                color: i <= at ? World.of(context).ink : World.of(context).deep,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// The round icon at the top of a recipe screen.
class TopIcon extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;

  const TopIcon(this.icon, this.label, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    radius: 18,
    onTap: onTap,
    child: SizedBox.square(
      dimension: 48,
      child: Center(child: AppIcon(icon, size: 27)),
    ),
  );
}

/// The bookmark of a recipe that comes with the app.
class KeepButton extends StatelessWidget {
  final Recipe recipe;
  final Color color;

  const KeepButton(this.recipe, {super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recipes = context.watch<RecipeProvider>();
    final kept = recipes.saved.contains(recipe.id);
    return Pressable(
      label: l.keepRecipe,
      selected: kept,
      radius: 28,
      onTap: () {
        HapticFeedback.lightImpact();
        recipes.setSaved(recipe, !kept);
        showMessage(
          context,
          kept ? l.removed(recipe.name) : l.recipeKept(recipe.name),
          onUndo: () => recipes.setSaved(recipe, kept),
        );
      },
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Center(child: AppIcon(kept ? 'marked' : 'mark', size: 32)),
      ),
    );
  }
}

/// Asks how much of it was eaten and logs that.
Future<bool> logRecipe(BuildContext context, Recipe recipe) async {
  final portion = await showSheet<Portion>(
    context,
    PortionSheet(
      food: recipe.portion,
      meal: context.read<FoodProvider>().suggestedMeal,
    ),
    title: recipe.name,
    world: World.food,
  );
  if (portion == null || !context.mounted) return false;
  await logFood(context, portion.food, portion.meal);
  return true;
}
