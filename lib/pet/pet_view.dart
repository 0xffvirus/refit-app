import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../services/pet_service.dart';
import '../utils/world.dart';
import 'pet.dart';
import 'pet_painter.dart';

/// What he is called, in the language of the app.
String petName(BuildContext context) => context.watch<PetService>().nameIn(
  arabic: AppLocalizations.of(context).isArabic,
);

/// Draws [pet] in a scene of this size and keeps him moving. Decorative: what
/// he does is always said in words as well.
class PetView extends StatefulWidget {
  final Pet pet;

  const PetView(this.pet, {super.key});

  @override
  State<PetView> createState() => _PetViewState();
}

class _PetViewState extends State<PetView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final him = context.watch<PetService>();
    widget.pet
      ..mode = him.mode
      ..outfit = him.outfit
      ..calm = MediaQuery.disableAnimationsOf(context);
    _listen();
  }

  @override
  void didUpdateWidget(PetView old) {
    super.didUpdateWidget(old);
    if (old.pet == widget.pet) return;
    old.pet.removeListener(_run);
    widget.pet
      ..mode = old.pet.mode
      ..outfit = old.pet.outfit
      ..calm = old.pet.calm;
    _listen();
  }

  void _listen() {
    widget.pet
      ..removeListener(_run)
      ..addListener(_run);
    _run();
  }

  /// With reduced motion, or nobody to move, time only runs during an act.
  void _run() {
    final pet = widget.pet;
    final needed = pet.busy || (!pet.calm && pet.here);
    if (needed && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!needed && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    widget.pet.step(dt.clamp(0, 0.032));
  }

  @override
  void dispose() {
    widget.pet.removeListener(_run);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: PetPainter(
        widget.pet,
        World.of(context),
        mirror: Directionality.of(context) == TextDirection.rtl,
      ),
    ),
  );
}
