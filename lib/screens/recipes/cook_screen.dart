import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/recipe.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/sounds.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/recipes.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'recipe_bits.dart';

/// One step at a time, large enough to read from the stove. Ends with logging
/// what was eaten.
class CookScreen extends StatefulWidget {
  final Recipe recipe;
  final int portions;
  final int step;

  const CookScreen(
    this.recipe, {
    super.key,
    required this.portions,
    this.step = 0,
  });

  @override
  State<CookScreen> createState() => _CookScreenState();
}

class _CookScreenState extends State<CookScreen> {
  late final _pages = PageController(initialPage: widget.step);
  late int _at = widget.step;
  final _pet = Pet(x: 0, y: 0, scale: 0.72, flip: true, instead: null);

  /// When the timer of this step runs out. It keeps time while the phone
  /// sleeps.
  // shortcut: nothing rings when the app is closed, add a notification if
  // people ask for it.
  DateTime? _rings;
  Timer? _clock;
  bool _rung = false;

  bool get _done => _at >= widget.recipe.steps.length;

  @override
  void dispose() {
    _clock?.cancel();
    _pages.dispose();
    _pet.dispose();
    super.dispose();
  }

  void _go(int to) => MediaQuery.disableAnimationsOf(context)
      ? _pages.jumpToPage(to)
      : _pages.animateToPage(
          to,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );

  void _turned(int page) {
    _clock?.cancel();
    setState(() {
      _at = page;
      _rings = null;
      _rung = false;
    });
    if (_done) _pet.act(PetAct.cheer);
  }

  void _time(int minutes) {
    _clock?.cancel();
    if (_rings != null) {
      setState(() => _rings = null);
      return;
    }
    setState(() {
      _rung = false;
      _rings = DateTime.now().add(Duration(minutes: minutes));
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (clock) {
      if (DateTime.now().isBefore(_rings!)) return setState(() {});
      clock.cancel();
      HapticFeedback.heavyImpact();
      Sounds.play(Sound.rest);
      _pet.act(PetAct.hop);
      setState(() {
        _rings = null;
        _rung = true;
      });
    });
  }

  Future<void> _log() async {
    if (await logRecipe(context, widget.recipe) && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recipe = widget.recipe;
    final world = recipeWorld(recipe);
    final safe = MediaQuery.viewPaddingOf(context);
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
              child: _bar(l, world),
            ),
          ),
        ),
        body: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, end: 20),
                  child: Row(
                    children: [
                      TopIcon(
                        'close',
                        l.close,
                        () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: PageMarks(_at, recipe.steps.length)),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: _turned,
                    children: [
                      for (final (i, step) in recipe.steps.indexed)
                        _step(l, world, i, step),
                      _end(l),
                    ],
                  ),
                ),
                SizedBox(
                  height: min(260, MediaQuery.sizeOf(context).height * 0.3),
                  child: _stove(l, world),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(AppLocalizations l, World world, int i, RecipeStep step) =>
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formatNumber(i + 1),
              semanticsLabel: l.stepOf(i + 1, widget.recipe.steps.length),
              style: const TextStyle(
                fontSize: 84,
                height: 1.05,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              step.text,
              style: TextStyle(
                fontSize: 32,
                height: l.isArabic ? 1.4 : 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final k in step.uses)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: world.deep,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text.rich(_used(l, widget.recipe.ingredients[k])),
                  ),
              ],
            ),
          ],
        ),
      );

  TextSpan _used(AppLocalizations l, Ingredient item) => TextSpan(
    style: const TextStyle(fontSize: 19),
    children: [
      if (item.amount case final amount?)
        TextSpan(
          text:
              '${l.ingredientAmount(amount * widget.portions / widget.recipe.portions, item.unit)} ',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      TextSpan(text: item.name),
    ],
  );

  Widget _end(AppLocalizations l) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.enjoyIt,
            style: const TextStyle(
              fontSize: 64,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '${widget.recipe.name}${l.isArabic ? '، ' : ', '}'
          '${l.portionCount(widget.portions.toDouble())}',
          style: const TextStyle(fontSize: 22),
        ),
      ],
    ),
  );

  Widget _stove(AppLocalizations l, World world) => LayoutBuilder(
    builder: (context, box) {
      final foot = box.maxHeight - 18;
      _pet
        ..x = box.maxWidth * 0.78
        ..y = foot;
      final size = min(190.0, box.maxHeight * 0.84);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: RecipeGround(
                world,
                box.maxHeight - 62,
                mirror: l.isArabic,
              ),
            ),
          ),
          PositionedDirectional(
            start: 32,
            bottom: 10,
            child: !_done
                ? ObjectArt('pot', size: size)
                : widget.recipe.photos.isEmpty
                ? ObjectArt(foodArt(widget.recipe.name), size: size)
                // The plate, with the photo of it on top.
                : Container(
                    width: size,
                    height: size,
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFFDF6),
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: RecipePhoto(widget.recipe.photos.first),
                    ),
                  ),
          ),
          Positioned.fill(
            child: GestureDetector(
              onTap: () => _pet.act(PetAct.poke),
              child: PetView(_pet),
            ),
          ),
        ],
      );
    },
  );

  Widget _bar(AppLocalizations l, World world) {
    final minutes = _done ? 0 : widget.recipe.steps[_at].minutes;
    final left = _rings?.difference(DateTime.now()).inSeconds ?? 0;
    return Row(
      children: [
        if (_at > 0) ...[
          Pressable(
            label: l.stepBack,
            radius: 28,
            onTap: () => _go(_at - 1),
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: world.field,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Center(child: AppIcon('back', size: 28)),
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (minutes > 0) ...[
          Expanded(
            flex: 2,
            child: Semantics(
              label: _rings == null && !_rung ? l.startTimer(minutes) : null,
              child: BigButton(
                _rung
                    ? l.ready
                    : _rings == null
                    ? l.minutes(minutes)
                    : '${left ~/ 60}:${'${left % 60}'.padLeft(2, '0')}',
                quiet: true,
                color: _rings == null ? world.field : world.light,
                onPressed: () => _time(minutes),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          flex: 3,
          child: BigButton(
            _done
                ? l.logWhatIAte
                : _at == widget.recipe.steps.length - 1
                ? l.doneWord
                : l.next,
            onPressed: _done ? _log : () => _go(_at + 1),
          ),
        ),
      ],
    );
  }
}
