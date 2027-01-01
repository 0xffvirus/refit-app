import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../pet/pet.dart';
import '../pet/pet_view.dart';
import '../screens/habit_tracker/habit_scene.dart';
import '../screens/workout/workout_bits.dart';
import '../services/app_lock_service.dart';
import '../services/pet_service.dart';
import '../utils/world.dart';
import 'ui.dart';

/// Short trips out of the app (picking a photo, sharing a backup) don't ask
/// for another unlock.
const _gracePeriod = Duration(seconds: 30);

/// Hides [child] while the app lock is on and the app is locked, and in the
/// app switcher. The child keeps its state underneath.
class AppLockGate extends StatefulWidget {
  final Widget child;
  final AppLockService lock;
  final DateTime Function() clock;

  AppLockGate({
    super.key,
    required this.child,
    AppLockService? lock,
    this.clock = DateTime.now,
  }) : lock = lock ?? AppLockService.instance;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  late bool _locked = widget.lock.isEnabled;
  bool _covered = false;
  bool _authenticating = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system's own unlock prompt also takes focus from the app.
    if (_authenticating || !widget.lock.isEnabled) return;
    switch (state) {
      case AppLifecycleState.inactive:
        setState(() => _covered = true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _leftAt ??= widget.clock();
      case AppLifecycleState.resumed:
        final leftAt = _leftAt;
        _leftAt = null;
        setState(() {
          _covered = false;
          if (leftAt != null) {
            final away = widget.clock().difference(leftAt);
            if (away.isNegative || away >= _gracePeriod) _locked = true;
          }
        });
        // Only after a real trip to the background: cancelling the prompt also
        // resumes the app and must not bring the prompt straight back.
        if (_locked && leftAt != null) _unlock();
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _unlock() async {
    if (_authenticating || !mounted) return;
    _authenticating = true;
    var unlocked = false;
    try {
      // If the phone's screen lock was removed there is nothing to check
      // against, and refusing would shut people out of their own data.
      unlocked =
          !await widget.lock.canAuthenticate() ||
          (mounted &&
              await widget.lock.authenticate(
                AppLocalizations.of(context).unlockReason,
              ));
    } finally {
      _authenticating = false;
    }
    if (!mounted) return;
    setState(() {
      _covered = false;
      if (unlocked) _locked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hidden = _locked || _covered;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: hidden, child: widget.child),
        if (hidden) _Cover(onUnlock: _locked ? _unlock : null),
      ],
    );
  }
}

/// He holds his sleep mask over his eyes, and nothing of yours is on screen.
class _Cover extends StatefulWidget {
  /// Null while it only covers the app switcher.
  final VoidCallback? onUnlock;

  const _Cover({required this.onUnlock});

  @override
  State<_Cover> createState() => _CoverState();
}

class _CoverState extends State<_Cover> {
  final _pet = Pet(x: 180, y: 320, scale: 1.1, instead: 'lock')
    ..be(Habitually.hide);
  Timer? _peek;

  @override
  void dispose() {
    _peek?.cancel();
    _pet.dispose();
    super.dispose();
  }

  /// Touched, he looks over the top of it for a moment.
  void _touch() {
    _peek?.cancel();
    _pet.hold(const {Joint.ny: -146, Joint.fy: -150, Joint.px: 0});
    _peek = Timer(const Duration(milliseconds: 800), () => _pet.hold(const {}));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final off = context.watch<PetService>().mode == PetMode.off;
    final unlock = widget.onUnlock;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.wine.field,
        body: InWorld(
          World.wine,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 48, 26, 0),
                  child: Text(
                    off ? l.locked : l.notLooking,
                    textScaler: TextScaler.noScaling,
                    style: askStyle(l, 70),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: HabitGround(
                            World.wine,
                            40,
                            mirror:
                                Directionality.of(context) == TextDirection.rtl,
                          ),
                        ),
                      ),
                      GestureDetector(
                        excludeFromSemantics: true,
                        onTap: _touch,
                        child: FittedBox(
                          child: SizedBox(
                            width: 390,
                            height: 340,
                            child: PetView(_pet),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (unlock != null)
                ColoredBox(
                  color: World.wine.deep,
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: BigButton(l.unlock, onPressed: unlock),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
