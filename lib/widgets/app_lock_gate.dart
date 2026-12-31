import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/app_lock_service.dart';
import '../utils/app_theme.dart';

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
        if (hidden) _buildCover(context),
      ],
    );
  }

  Widget _buildCover(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_rounded, size: 48, color: AppColors.accent),
            if (_locked) ...[
              const SizedBox(height: 16),
              Text(l.appLocked, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton(onPressed: _unlock, child: Text(l.unlock)),
            ],
          ],
        ),
      ),
    );
  }
}
