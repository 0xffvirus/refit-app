import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../providers/fitness_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/app_lock_service.dart';
import '../../services/backup_codec.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/health_service.dart';
import '../../services/notification_service.dart';
import '../../services/pet_service.dart';
import '../../services/plus_service.dart';
import '../../services/tutorial_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/number_input.dart';
import '../../widgets/tutorial/tutorial_steps.dart';
import '../../widgets/ui.dart';
import '../fasting/fasting_settings_screen.dart';
import '../plus/plus_screen.dart';
import 'calculators.dart';
import 'profile_edit_screen.dart';

/// Profile, tools, settings and backup.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _calculatorsKey = GlobalKey();
  final _appleHealthKey = GlobalKey();
  final _backupKey = GlobalKey();
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    TutorialService.instance.pendingTab.addListener(_onPendingTab);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => TutorialService.instance.onTabEntered(TabId.tools),
    );
  }

  @override
  void dispose() {
    TutorialService.instance.pendingTab.removeListener(_onPendingTab);
    super.dispose();
  }

  void _onPendingTab() {
    if (TutorialService.instance.pendingTab.value != TabId.tools) return;
    TutorialService.instance.clearPending(TabId.tools);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showTour();
    });
  }

  void _showTour() {
    showCoachMarks(
      context: context,
      targets: toolsTargets(
        context: context,
        calculatorsKey: _calculatorsKey,
        appleHealthKey: Platform.isIOS ? _appleHealthKey : null,
        backupKey: _backupKey,
      ),
      beforeShowTarget: (identify) async {
        final key = switch (identify) {
          'tools_calculators' => _calculatorsKey,
          'tools_health' => _appleHealthKey,
          'tools_backup' => _backupKey,
          _ => null,
        };
        final target = key?.currentContext;
        if (target != null) {
          await Scrollable.ensureVisible(
            target,
            alignment: 0.5,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      },
      onSeen: () => TutorialService.instance.markSeen(TabId.tools),
    );
  }

  Future<void> _loadProfile() async {
    final profile = await DatabaseService().fetchUserProfile();
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _editProfile() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(
          profile: _profile ?? UserProfile(onboardingSeen: true),
        ),
      ),
    );
    if (saved == true) _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fasting = context.watch<FastingService>();
    final plus = context.watch<PlusService>();
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      // Everything is built at once so that the tour can scroll to it.
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Panel.rows(
              children: [
                _profileRow(l),
                ItemRow(
                  key: _calculatorsKey,
                  icon: Icons.calculate_outlined,
                  title: l.calculators,
                  subtitle: l.calculatorsDesc,
                  onTap: () => open(context, const CalculatorsScreen()),
                ),
                ItemRow(
                  icon: Icons.nightlight_outlined,
                  title: l.fasting,
                  value: fasting.enabled ? l.on : l.off,
                  onTap: () => open(context, const FastingSettingsScreen()),
                ),
                if (plus.available)
                  ItemRow(
                    icon: Icons.favorite_outline,
                    title: plus.hasAi ? l.plus : l.supporter,
                    subtitle: plus.hasAi ? l.plusDesc : null,
                    value: plus.isActive ? l.on : null,
                    onTap: () => open(context, const PlusScreen()),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Panel.rows(
              children: [
                const _WaterReminderRow(),
                if (Platform.isIOS) _HealthSyncRow(key: _appleHealthKey),
                const _AppLockRow(),
                _languageRow(l),
                _petRow(l),
              ],
            ),
            SectionLabel(l.backup),
            Panel.rows(
              key: _backupKey,
              children: [
                ItemRow(
                  icon: Icons.upload_outlined,
                  title: l.exportBackup,
                  subtitle: l.exportBackupDesc,
                  onTap: _exportBackup,
                ),
                ItemRow(
                  icon: Icons.download_outlined,
                  title: l.importBackup,
                  subtitle: l.importBackupDesc,
                  onTap: _importBackup,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
              child: Text(
                l.backupNote,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
            Panel.rows(
              children: [
                ItemRow(
                  icon: Icons.replay_outlined,
                  title: l.tutorialReplayTitle,
                  onTap: () async {
                    await TutorialService.instance.resetAllFlags();
                    if (context.mounted) {
                      showMessage(context, l.tutorialReplayConfirmSnack);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Made by Bahaa Najjar',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileRow(AppLocalizations l) {
    final profile = _profile;
    final facts = [
      if (profile?.age != null) '${profile!.age} ${l.profileYears}',
      if (profile?.heightCm != null)
        '${formatNumber(profile!.heightCm!)} ${l.profileCm}',
      if (profile?.weightKg != null)
        '${formatNumber(profile!.weightKg!, decimals: 1)} ${l.profileKg}',
    ];
    final empty = profile == null || profile.isEmpty;
    return ItemRow(
      icon: Icons.person_outline,
      title: empty ? l.setupProfile : profile.name ?? l.profileTitle,
      subtitle: facts.isEmpty ? null : facts.join(' · '),
      onTap: _editProfile,
    );
  }

  Widget _languageRow(AppLocalizations l) {
    final locale = context.watch<LocaleProvider>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(
            Icons.language_outlined,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(l.language, style: const TextStyle(fontSize: 18)),
          ),
          for (final (code, name) in const [
            ('ar', 'العربية'),
            ('en', 'English'),
          ]) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 76,
              child: Choice(
                label: name,
                selected: locale.isArabic == (code == 'ar'),
                onTap: () => locale.setLocale(Locale(code)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _petRow(AppLocalizations l) {
    final pet = context.watch<PetService>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (pet.mode != PetMode.off) ...[
                const PetHead(width: 44),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.petTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l.petDesc,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final mode in PetMode.values) ...[
                if (mode != PetMode.full) const SizedBox(width: 8),
                Expanded(
                  child: Choice(
                    label: l.petMode(mode.name),
                    selected: pet.mode == mode,
                    onTap: () => pet.setMode(mode),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    final l = AppLocalizations.of(context);
    _showLoading(l.exporting);
    try {
      final file = await DatabaseService().exportToFile();
      if (mounted) Navigator.pop(context);
      await Share.shareXFiles([XFile(file.path)], subject: 'Refit Backup');
    } catch (e) {
      if (!mounted) return;
      // Sharing can fail after the dialog is already gone.
      Navigator.popUntil(context, (route) => route is! DialogRoute);
      showMessage(context, l.exportFailed(e.toString()));
    }
  }

  Future<void> _importBackup() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.importConfirmTitle),
        content: Text(l.importConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.confirmImport),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    var loadingShown = false;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
      );
      final path = result?.files.single.path;
      if (path == null || !mounted) return;
      _showLoading(l.importing);
      loadingShown = true;

      await DatabaseService().importFromFile(File(path));
      // Restored photos can reuse the names of ones already shown.
      PaintingBinding.instance.imageCache.clear();
      if (!mounted) return;
      Navigator.pop(context);

      await FastingService.instance.load();
      if (!mounted) return;
      context.read<HabitProvider>().initialize();
      context.read<FitnessProvider>().initialize();
      context.read<WaterProvider>().initialize();
      context.read<FoodProvider>().load();
      context.read<WorkoutProvider>().load();
      context.read<RecipeProvider>().load();
      _loadProfile();
      showMessage(context, l.importSuccess);
    } catch (e) {
      if (!mounted) return;
      if (loadingShown) Navigator.pop(context);
      showMessage(
        context,
        l.importFailed(e is BackupFormatException ? e.message : e.toString()),
      );
    }
  }

  void _showLoading(String message) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

/// A setting that is on or off, with a spinner while it changes.
class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool busy;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    this.busy = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ItemRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Switch(value: value, onChanged: onChanged),
      onTap: busy ? null : () => onChanged(!value),
    ),
  );
}

class _HealthSyncRow extends StatefulWidget {
  const _HealthSyncRow({super.key});

  @override
  State<_HealthSyncRow> createState() => _HealthSyncRowState();
}

class _HealthSyncRowState extends State<_HealthSyncRow> {
  final _health = HealthService();
  bool _enabled = false;
  bool _loading = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await _health.isEnabled;
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _toggle(bool value) async {
    final fitness = context.read<FitnessProvider>();
    final habits = context.read<HabitProvider>();
    if (value && !await _health.requestPermissions()) {
      if (mounted) {
        showMessage(
          context,
          AppLocalizations.of(context).healthPermissionDenied,
        );
      }
      return;
    }
    await _health.setEnabled(value);
    if (!mounted) return;
    setState(() {
      _enabled = value;
      _syncing = value;
    });
    if (!value) return;
    await fitness.syncHealthData();
    await habits.initialize(); // sleep lives with the daily logs
    if (mounted) setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _SwitchRow(
      icon: Icons.favorite_outline,
      title: l.syncAppleHealth,
      subtitle: _syncing ? l.syncing : l.healthSyncData,
      value: _enabled,
      busy: _loading,
      onChanged: _toggle,
    );
  }
}

class _WaterReminderRow extends StatefulWidget {
  const _WaterReminderRow();

  @override
  State<_WaterReminderRow> createState() => _WaterReminderRowState();
}

class _WaterReminderRowState extends State<_WaterReminderRow> {
  final _notifications = NotificationService.instance;
  late bool _enabled = _notifications.isEnabled;
  bool _busy = false;

  Future<void> _toggle(bool value) async {
    setState(() => _busy = true);
    final applied = await _notifications.setEnabled(value);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _enabled = _notifications.isEnabled;
    });
    if (value && !applied) {
      showMessage(
        context,
        AppLocalizations.of(context).notificationsPermissionDenied,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _SwitchRow(
      icon: Icons.notifications_outlined,
      title: l.waterReminders,
      subtitle: l.waterRemindersDesc,
      value: _enabled,
      busy: _busy,
      onChanged: _toggle,
    );
  }
}

class _AppLockRow extends StatefulWidget {
  const _AppLockRow();

  @override
  State<_AppLockRow> createState() => _AppLockRowState();
}

class _AppLockRowState extends State<_AppLockRow> {
  final _lock = AppLockService.instance;

  Future<void> _toggle(bool value) async {
    final l = AppLocalizations.of(context);
    if (!await _lock.canAuthenticate()) {
      // Turning it off must stay possible once the phone has no lock.
      if (value) {
        if (mounted) showMessage(context, l.appLockUnavailable);
        return;
      }
    } else if (!await _lock.authenticate(l.unlockReason)) {
      return;
    }
    await _lock.setEnabled(value);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _SwitchRow(
      icon: Icons.lock_outline,
      title: l.appLock,
      subtitle: l.appLockDesc,
      value: _lock.isEnabled,
      onChanged: _toggle,
    );
  }
}
