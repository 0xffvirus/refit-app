import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../services/pet_service.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../place/place_screen.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

/// His name, and how much of him there is.
class PetScreen extends StatelessWidget {
  /// Off when it was opened from his place.
  final bool place;

  const PetScreen({super.key, this.place = true});

  Future<void> _rename(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final pet = context.read<PetService>();
    final name = await askText(
      context,
      title: l.whatsHisName,
      label: l.name,
      value: pet.nameIn(arabic: l.isArabic),
      max: PetService.longestName,
      ideas: [for (final (en, ar) in petNames) l.isArabic ? ar : en],
    );
    if (name != null) await pet.setName(name);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pet = context.watch<PetService>();
    final off = pet.mode == PetMode.off;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: InWorld(
          World.night,
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TopIcon(
                      'back',
                      MaterialLocalizations.of(context).backButtonTooltip,
                      () => Navigator.pop(context),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Semantics(
                            header: true,
                            child: Text(
                              off ? l.thePet : petName(context),
                              textScaler: TextScaler.noScaling,
                              style: askStyle(l, 76),
                            ),
                          ),
                        ),
                      ),
                      if (!off) ...[
                        const SizedBox(width: 12),
                        Pressable(
                          label: l.changeName,
                          onTap: () => _rename(context),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: World.night.deep,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Center(
                              child: AppIcon('edit', size: 26),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: PetModes(value: pet.mode, onChanged: pet.setMode),
                ),
                if (place)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: InWorld(
                      World.calm,
                      paint: false,
                      child: Pressable(
                        radius: 28,
                        scale: 0.98,
                        onTap: () =>
                            open(context, const PlaceScreen(settings: false)),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 72),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: World.calm.field,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  off ? l.placeOf(null) : l.seeThePlace,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const AppIcon('chevron', size: 24),
                            ],
                          ),
                        ),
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
}

/// How much of him there is: three small scenes that are alive, and a line
/// about the one that is chosen.
class PetModes extends StatefulWidget {
  final PetMode value;
  final ValueChanged<PetMode> onChanged;

  const PetModes({super.key, required this.value, required this.onChanged});

  @override
  State<PetModes> createState() => _PetModesState();
}

class _PetModesState extends State<PetModes> {
  // Small scenes of their own, so they don't follow the setting.
  final _full = PetService();
  final _big = Pet(x: 98, y: 216, scale: 0.66, instead: null);
  final _small = Pet(
    x: 46,
    y: 240,
    scale: 0.42,
    shadow: false,
    tail: false,
    instead: null,
  );

  @override
  void dispose() {
    _big.dispose();
    _small.dispose();
    _full.dispose();
    super.dispose();
  }

  void _pick(PetMode mode) {
    HapticFeedback.selectionClick();
    switch (mode) {
      case PetMode.full:
        _big.act(PetAct.drink, item: 'small');
      case PetMode.small:
        _small.act(PetAct.nod);
      case PetMode.off:
    }
    widget.onChanged(mode);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: SizedBox(
            height: 250,
            child: InWorld(
              World.water,
              paint: false,
              child: LayoutBuilder(
                builder: (context, box) {
                  final part = (box.maxWidth - 6) / 4;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final mode in PetMode.values) ...[
                        if (mode != PetMode.full) const SizedBox(width: 3),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          width: mode == widget.value ? part * 2 : part,
                          child: _scene(l, mode),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
          child: Semantics(
            liveRegion: true,
            child: Text(
              l.petModeLine(widget.value.name),
              style: const TextStyle(fontSize: 20, height: 1.3),
            ),
          ),
        ),
      ],
    );
  }

  Widget _scene(AppLocalizations l, PetMode mode) {
    const world = World.water;
    final on = mode == widget.value;
    Widget thing(String art, double size, double start) =>
        PositionedDirectional(
          start: start,
          bottom: 14,
          child: ObjectArt(art, size: size),
        );
    return Pressable(
      label: l.petMode(mode.name),
      selected: on,
      radius: 6,
      scale: 0.98,
      onTap: () => _pick(mode),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: ColoredBox(
          color: on ? world.field : world.deep,
          child: Stack(
            children: [
              Positioned.fill(
                child: OverflowBox(
                  alignment: AlignmentDirectional.bottomStart,
                  minWidth: 200,
                  maxWidth: 200,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          // Darker than the field of one that is not chosen.
                          painter: _Floor(on ? world.deep : world.deeper),
                        ),
                      ),
                      if (mode == PetMode.full)
                        thing('small', 70, -12)
                      else ...[
                        thing('big', 124, -18),
                        thing('glass', 74, 52),
                      ],
                      if (mode != PetMode.off)
                        Positioned.fill(
                          child: ChangeNotifierProvider.value(
                            value: _full,
                            child: PetView(
                              mode == PetMode.full ? _big : _small,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? world.ink : world.ink.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.petMode(mode.name),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: on ? world.field : world.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Floor extends CustomPainter {
  final Color color;

  const _Floor(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(0, size.height - 48, size.width, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Floor old) => old.color != color;
}
