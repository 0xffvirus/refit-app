import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../l10n/app_localizations.dart';
import '../../main.dart' show startApp;
import '../../providers/fitness_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/locale_provider.dart';
import '../../services/app_lock_service.dart';
import '../../services/delete_everything.dart';
import '../../services/health_service.dart';
import '../../services/notification_service.dart';
import '../../services/people.dart';
import '../../services/plus_service.dart';
import '../../services/usage.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/plus_screen.dart';
import '../usage_question.dart';
import 'backup_screen.dart';

/// A test holds it to the one in pubspec.yaml.
const appVersion = '2.0.0';

/// The same address as in privacy_policy.md.
const contactEmail = 'ceo@bahaanajjar.com';

Widget _note(String text) => Padding(
  padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
  child: Text(text, style: const TextStyle(fontSize: 18, height: 1.35)),
);

// ── Language ──

Future<void> showLanguageSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showSheet<void>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LanguageCards(onPicked: () => Navigator.pop(sheet)),
          _note(l.languageNote),
        ],
      ),
    ),
    title: l.language,
  );
}

Future<void> showUnitsSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showSheet<void>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final us in const [false, true]) ...[
                if (us) const SizedBox(width: 4),
                Expanded(
                  child: Choice(
                    label: l.unitNames(us),
                    selected: usUnits == us,
                    onTap: () {
                      Navigator.pop(sheet);
                      context.read<LocaleProvider>().setUsUnits(us);
                    },
                  ),
                ),
              ],
            ],
          ),
          _note(l.unitsNote),
        ],
      ),
    ),
    title: l.units,
  );
}

/// Both languages side by side, each written in its own.
class _LanguageCards extends StatelessWidget {
  final VoidCallback onPicked;

  const _LanguageCards({required this.onPicked});

  Future<void> _pick(BuildContext context, Locale locale) async {
    HapticFeedback.selectionClick();
    onPicked();
    await context.read<LocaleProvider>().setLocale(locale);
    // They carry words as well.
    await NotificationService.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final arabic = context.watch<LocaleProvider>().isArabic;
    Widget card(World world, String code, String name, String hello) {
      final on = arabic == (code == 'ar');
      final start = code == 'ar';
      return Expanded(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          child: Pressable(
            label: name,
            selected: on,
            radius: 30,
            onTap: () => _pick(context, Locale(code)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 170),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: world.field,
                border: Border.all(
                  color: on ? world.ink : world.field,
                  width: 5,
                ),
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(start ? 30 : 8),
                  right: Radius.circular(start ? 8 : 30),
                ),
              ),
              child: Directionality(
                textDirection: start ? TextDirection.rtl : TextDirection.ltr,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 36,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: world.ink,
                        ),
                      ),
                    ),
                    Text(
                      hello,
                      style: TextStyle(fontSize: 21, color: world.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Arabic stays on the left in both, so that nothing moves when chosen.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            card(World.food, 'ar', 'العربية', 'أهلاً'),
            const SizedBox(width: 3),
            card(World.water, 'en', 'English', 'Hello'),
          ],
        ),
      ),
    );
  }
}

// ── Apple Health ──

Future<void> showHealthSheet(BuildContext context) => showSheet<void>(
  context,
  const _Health(),
  title: AppLocalizations.of(context).appleHealth,
  world: World.move,
);

class _Health extends StatefulWidget {
  const _Health();

  @override
  State<_Health> createState() => _HealthState();
}

class _HealthState extends State<_Health> {
  final _health = HealthService();
  bool _on = false, _busy = false;

  /// Why it stayed off. A message would be under the sheet.
  bool _denied = false;

  @override
  void initState() {
    super.initState();
    _health.isEnabled.then((on) {
      if (mounted) setState(() => _on = on);
    });
  }

  Future<void> _set(bool on) async {
    final fitness = context.read<FitnessProvider>();
    final habits = context.read<HabitProvider>();
    setState(() => _busy = true);
    try {
      if (on && !await _health.requestPermissions()) {
        if (mounted) setState(() => _denied = true);
        return;
      }
      await _health.setEnabled(on);
      if (mounted) {
        setState(() {
          _on = on;
          _denied = false;
        });
      }
      if (!on) return;
      await fitness.syncHealthData();
      await habits.initialize(); // sleep lives with the daily logs
    } catch (e) {
      debugPrint('Health sync failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel.rows(
          children: [
            ToggleRow(
              l.syncAppleHealth,
              subtitle: _busy
                  ? l.syncing
                  : _denied
                  ? l.healthPermissionDenied
                  : null,
              value: _on,
              onChanged: _busy ? null : _set,
            ),
          ],
        ),
        _note(l.healthIn),
        _note(l.healthFrom),
        _note(l.healthOut),
        _note(l.healthNote),
      ],
    );
  }
}

// ── App lock ──

Future<void> showLockSheet(BuildContext context) => showSheet<void>(
  context,
  const _Lock(),
  title: AppLocalizations.of(context).appLock,
  world: World.wine,
);

class _Lock extends StatefulWidget {
  const _Lock();

  @override
  State<_Lock> createState() => _LockState();
}

class _LockState extends State<_Lock> {
  final _lock = AppLockService.instance;
  bool _noScreenLock = false;

  /// Asks for the face both ways, so nobody else can turn it off.
  Future<void> _set(bool on) async {
    final reason = AppLocalizations.of(context).unlockReason;
    if (!await _lock.canAuthenticate()) {
      // Turning it off must stay possible once the phone has no lock.
      if (on) {
        if (mounted) setState(() => _noScreenLock = true);
        return;
      }
    } else if (!await _lock.authenticate(reason)) {
      return;
    }
    await _lock.setEnabled(on);
    if (mounted) setState(() => _noScreenLock = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel.rows(
          children: [
            ToggleRow(
              l.askForFace,
              subtitle: _noScreenLock ? l.appLockUnavailable : l.orPasscode,
              value: _lock.isEnabled,
              onChanged: _set,
            ),
          ],
        ),
        _note(l.lockNote),
      ],
    );
  }
}

// ── Counting what is used ──

Future<void> showUsageSheet(BuildContext context) => showSheet<void>(
  context,
  const _Counting(),
  title: AppLocalizations.of(context).helpImprove,
  world: World.calm,
);

class _Counting extends StatefulWidget {
  const _Counting();

  @override
  State<_Counting> createState() => _CountingState();
}

class _CountingState extends State<_Counting> {
  bool _on = false;

  @override
  void initState() {
    super.initState();
    Usage.instance.allowed.then((on) {
      if (mounted) setState(() => _on = on ?? false);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel.rows(
        children: [
          ToggleRow(
            AppLocalizations.of(context).countWhatIOpen,
            value: _on,
            onChanged: (on) {
              setState(() => _on = on);
              Usage.instance.allow(on);
            },
          ),
        ],
      ),
      const SizedBox(height: 14),
      const CountedNote(),
    ],
  );
}

// ── Delete everything ──

Future<void> showDeleteSheet(BuildContext context) => showSheet<void>(
  context,
  const _Delete(),
  title: AppLocalizations.of(context).deleteEverythingAsk,
);

class _Delete extends StatefulWidget {
  const _Delete();

  @override
  State<_Delete> createState() => _DeleteState();
}

class _DeleteState extends State<_Delete> {
  /// It is asked twice, and the second answer is not where the first was.
  bool _sure = false, _busy = false;

  Future<void> _go() async {
    final l = AppLocalizations.of(context);
    final locale = context.read<LocaleProvider>().locale;
    final lock = AppLockService.instance;
    if (lock.isEnabled && !await lock.authenticate(l.unlockReason)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await deleteEverything();
      startApp(locale);
    } catch (e) {
      debugPrint('Not deleted: $e');
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(
        context,
        e is PeopleException ? l.deleteNeedsInternet : l.deleteFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final copy = BigButton(
      l.copyFirst,
      onPressed: _busy
          ? null
          : () {
              Navigator.pop(context);
              open(context, const BackupScreen());
            },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
          child: Text(
            [
              l.deleteEverythingNote,
              if (Platform.isIOS) l.deleteHealthNote,
              if (People.instance.mine != null) l.deletePeopleNote,
              if (PlusService.instance.isActive) l.deletePlusNote,
            ].join(' '),
            style: const TextStyle(fontSize: 20, height: 1.35),
          ),
        ),
        if (!_sure) copy,
        const SizedBox(height: 8),
        BigButton(
          _sure ? l.yesDeleteIt : l.deleteEverything,
          quiet: !_sure,
          onPressed: _busy
              ? null
              : _sure
              ? _go
              : () => setState(() => _sure = true),
        ),
        if (_sure) ...[
          const SizedBox(height: 8),
          BigButton(
            l.cancel,
            quiet: true,
            onPressed: _busy ? null : () => Navigator.pop(context),
          ),
        ],
      ],
    );
  }
}

// ── About ──

Future<void> showAboutSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showSheet<void>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            l.aboutLine,
            style: const TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        _note(l.aboutNote),
        const SizedBox(height: 18),
        Panel.rows(
          children: [
            ItemRow(
              art: 'lock',
              title: l.privacyPolicy,
              onTap: () => launchUrl(Uri.parse(privacyUrl)),
            ),
            ItemRow(
              art: 'letter',
              title: l.writeToUs,
              subtitle: contactEmail,
              onTap: () => launchUrl(Uri(scheme: 'mailto', path: contactEmail)),
            ),
            ItemRow(title: l.version, value: appVersion),
            if (PlusService.instance.available)
              ItemRow(
                title: l.yourId,
                subtitle: l.yourIdNote,
                onTap: () async {
                  final id = await PlusService.instance.userId;
                  await Clipboard.setData(ClipboardData(text: id));
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  showMessage(context, l.copied);
                },
              ),
          ],
        ),
        _note(l.madeBy),
      ],
    ),
    title: l.aboutApp,
  );
}
