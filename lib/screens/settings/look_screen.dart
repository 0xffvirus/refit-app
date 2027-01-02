import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/brand.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/home_icon.dart';
import '../../services/pet_service.dart';
import '../../services/plus_service.dart';
import '../../services/sounds.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../habit_tracker/habit_scene.dart';
import '../place/burrow.dart';
import '../plus/plus_lock.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

enum _Part { outfit, den, icon }

/// What he wears, how his place looks and the icon of the app. Everything can
/// be tried on; keeping it belongs to Plus, and what was kept stays.
class LookScreen extends StatefulWidget {
  const LookScreen({super.key});

  @override
  State<LookScreen> createState() => _LookScreenState();
}

class _LookScreenState extends State<LookScreen> {
  final _pet = Pet(x: 0, y: 0, instead: null);
  final _him = PetService.instance;

  late var _part = _parts.first;
  late Outfit _outfit = _him.outfit;
  late Den _den = _him.den;
  AppIconStyle _icon = AppIconStyle.lime, _iconNow = AppIconStyle.lime;

  List<_Part> get _parts => [
    if (_him.mode != PetMode.off) _Part.outfit,
    _Part.den,
    if (HomeIcon.canChange) _Part.icon,
  ];

  @override
  void initState() {
    super.initState();
    if (HomeIcon.canChange) {
      HomeIcon.now().then((icon) {
        if (mounted) setState(() => _icon = _iconNow = icon);
      }).ignore();
    }
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  bool get _changed => switch (_part) {
    _Part.outfit => _outfit != _him.outfit,
    _Part.den => _den != _him.den,
    _Part.icon => _icon != _iconNow,
  };

  /// What everyone has can always be put back.
  bool get _plain => switch (_part) {
    _Part.outfit => _outfit == Outfit.none,
    _Part.den => _den == Den.clay,
    _Part.icon => _icon == AppIconStyle.lime,
  };

  void _try(VoidCallback change) {
    HapticFeedback.selectionClick();
    Sounds.play(Sound.tap);
    setState(change);
    if (_part == _Part.outfit) _pet.act(PetAct.proud);
  }

  Future<void> _keep() async {
    if (!_plain && needsPlus(context)) return;
    final l = AppLocalizations.of(context);
    try {
      switch (_part) {
        case _Part.outfit:
          await _him.setOutfit(_outfit);
        case _Part.den:
          await _him.setDen(_den);
        case _Part.icon:
          final icon = _icon;
          await HomeIcon.set(icon);
          _iconNow = icon;
      }
    } on PlatformException {
      if (mounted) showMessage(context, l.iconFailed);
      return;
    }
    if (!mounted) return;
    Sounds.play(Sound.done);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locked = context.watch<PlusService>().locked;
    final parts = _parts;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.night.field,
        bottomNavigationBar: Foot(World.night, [
          Expanded(
            child: Opacity(
              opacity: _changed ? 1 : 0.5,
              child: BigButton(
                !_changed
                    ? l.lookKept
                    : locked && !_plain
                    ? l.keepWithPlus
                    : l.keepIt,
                quiet: true,
                color: World.done.field,
                ink: World.done.ink,
                onPressed: _changed ? _keep : null,
              ),
            ),
          ),
        ]),
        body: InWorld(
          World.night,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      TopTitle(l.looks),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: _scene(l),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (parts.length > 1) ...[
                          Row(
                            children: [
                              for (final (i, part) in parts.indexed) ...[
                                if (i > 0) const SizedBox(width: 3),
                                Expanded(
                                  child: Choice(
                                    label: l.lookPart(part.name),
                                    selected: part == _part,
                                    onTap: () => setState(() => _part = part),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        ..._rows(switch (_part) {
                          _Part.outfit => [
                            for (final o in Outfit.values)
                              _choice(
                                l.outfitName(o.name),
                                o == _outfit,
                                () => _outfit = o,
                              ),
                          ],
                          _Part.den => [
                            for (final d in Den.values)
                              _choice(
                                l.denName(d.name),
                                d == _den,
                                () => _den = d,
                              ),
                          ],
                          _Part.icon => [
                            for (final s in AppIconStyle.values)
                              _choice(
                                l.iconName(s.name),
                                s == _icon,
                                () => _icon = s,
                              ),
                          ],
                        }),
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

  /// Three in a row, or two when there are four.
  List<Widget> _rows(List<Widget> choices) {
    final across = choices.length == 4 ? 2 : 3;
    return [
      for (var i = 0; i < choices.length; i += across)
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            children: [
              for (final (k, choice)
                  in choices.skip(i).take(across).indexed) ...[
                if (k > 0) const SizedBox(width: 3),
                Expanded(child: choice),
              ],
            ],
          ),
        ),
    ];
  }

  Widget _choice(String label, bool selected, VoidCallback change) =>
      Choice(label: label, selected: selected, onTap: () => _try(change));

  Widget _scene(AppLocalizations l) => switch (_part) {
    _Part.outfit => InWorld(
      World.water,
      child: LayoutBuilder(
        builder: (context, box) {
          _pet
            ..x = box.maxWidth * 0.46
            ..y = box.maxHeight - 40
            ..scale = min(box.maxHeight - 60, box.maxWidth) / 340;
          return CustomPaint(
            painter: HabitGround(World.water, 66, mirror: l.isArabic),
            // He wears what is tried on, and is there whatever the setting is.
            child: ChangeNotifierProvider.value(
              value: PetService(PetMode.full, _outfit),
              child: PetView(_pet),
            ),
          );
        },
      ),
    ),
    _Part.den => ColoredBox(
      color: denColors(_den).earth,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: burrowSize.width,
          height: 490,
          child: OverflowBox(
            alignment: const Alignment(0, 0.82),
            minHeight: burrowSize.height,
            maxHeight: burrowSize.height,
            child: CustomPaint(
              size: burrowSize,
              painter: BurrowPainter(
                const Belongings(
                  stones: 8,
                  books: 9,
                  visits: 12,
                  days: 60,
                  foods: ['kabsa', 'dates'],
                ),
                open: null,
                faded: 0,
                fresh: null,
                fall: kAlwaysCompleteAnimation,
                mirror: l.isArabic,
                den: _den,
              ),
            ),
          ),
        ),
      ),
    ),
    _Part.icon => ColoredBox(
      color: World.night.deep,
      child: Center(
        child: FittedBox(
          child: Container(
            width: 220,
            height: 220,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _icon.field,
              borderRadius: BorderRadius.circular(50),
            ),
            child: CustomPaint(painter: SymbolPainter(_icon.ink)),
          ),
        ),
      ),
    ),
  };
}
