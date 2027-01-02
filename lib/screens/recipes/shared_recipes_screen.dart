import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/people.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/people.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../coach/coach_bits.dart';
import 'recipe_bits.dart';
import 'recipe_screen.dart';
import 'recipes_screen.dart';

/// What others wrote, one recipe at a time, the newest first.
class SharedRecipesScreen extends StatefulWidget {
  const SharedRecipesScreen({super.key});

  @override
  State<SharedRecipesScreen> createState() => _SharedRecipesScreenState();
}

class _SharedRecipesScreenState extends State<SharedRecipesScreen> {
  final _pages = PageController();
  final _pet = Pet(x: 0, y: 0, scale: 0.6, flip: true, instead: null);
  final _resting = Pet(x: 150, y: 240, scale: 0.8, instead: null);

  List<SharedRecipe> _all = const [];
  String _search = '';
  bool _busy = false, _failed = false, _end = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  @override
  void dispose() {
    _pages.dispose();
    _pet.dispose();
    _resting.dispose();
    super.dispose();
  }

  /// The first ones, or with [more] the ones after those that are here.
  Future<void> _load({bool more = false}) async {
    if (_busy) return;
    final arabic = AppLocalizations.of(context).isArabic;
    setState(() {
      _busy = true;
      _failed = false;
      if (!more) {
        _all = const [];
        _end = false;
      }
    });
    try {
      final found = await People.instance.browse(
        arabic: arabic,
        search: _search,
        before: _all.lastOrNull?.madeAt,
      );
      _all = [..._all, ...found];
      _end = found.isEmpty;
    } on PeopleException {
      _failed = true;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _find() async {
    final l = AppLocalizations.of(context);
    final text = await askText(
      context,
      title: l.findRecipe,
      label: l.aDish,
      value: _search,
      max: 60,
      button: l.findRecipe,
    );
    if (text == null || !mounted) return;
    _search = text;
    await _load();
  }

  Future<void> _open(SharedRecipe shared) async {
    final gone = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeScreen(shared.recipe, shared: shared),
      ),
    );
    // It was reported, or its writer is hidden now.
    if (gone == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_all.isNotEmpty) {
      return RecipeFeed(
        recipes: [for (final s in _all) s.recipe],
        by: [for (final s in _all) s.by],
        pages: _pages,
        pet: _pet,
        actions: [TopIcon('search', l.findRecipe, _find)],
        onOpen: (i) => _open(_all[i]),
        onPage: (i) {
          if (!_end && i >= _all.length - 3) _load(more: true);
        },
      );
    }
    final searched = _search.isNotEmpty;
    return CoachPage(
      world: World.food,
      title: l.everyonesRecipes,
      children: [
        Headline(
          _busy
              ? l.oneMoment
              : _failed
              ? l.peopleFailed
              : searched
              ? l.noRecipe
              : l.noSharedYet,
          note: _busy || _failed || searched ? '' : l.noSharedNote,
        ),
        ExcludeSemantics(
          child: SizedBox(height: 260, child: PetView(_resting)),
        ),
        if (!_busy && _failed) BigButton(l.tryAgain, onPressed: _load),
        if (!_busy && searched) ...[
          BigButton(l.findRecipe, onPressed: _find),
          const SizedBox(height: 6),
          BigButton(
            l.everyonesRecipes,
            quiet: true,
            onPressed: () {
              _search = '';
              _load();
            },
          ),
        ],
      ],
    );
  }
}
