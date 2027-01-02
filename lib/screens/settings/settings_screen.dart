import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/habit_provider.dart';
import '../../services/app_lock_service.dart';
import '../../services/fasting_service.dart';
import '../../services/health_service.dart';
import '../../services/parts.dart';
import '../../services/people.dart';
import '../../services/pet_service.dart';
import '../../services/plus_service.dart';
import '../../services/sounds.dart';
import '../../services/usage.dart';
import '../../utils/dates.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../coach/coach_screen.dart';
import '../fasting/fasting_settings_screen.dart';
import '../habit_tracker/habit_scene.dart';
import '../plus/plus_screen.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'backup_screen.dart';
import 'calculators.dart';
import 'parts_screen.dart';
import 'pet_screen.dart';
import 'profile_screen.dart';
import 'reminders_screen.dart';
import 'settings_sheets.dart';

/// What is changed now and then is large and in its own colour. What is set
/// once is a plain list below.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _scroll = ScrollController();
  final _pet = Pet(x: 286, y: 232, scale: 0.76, flip: true);

  /// The bands from top to bottom, to know which is under the clock.
  final _bands = <World, GlobalKey>{};
  World _top = World.water;

  bool _health = false, _counted = false, _mayCount = false;
  DateTime? _lastCopy;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_follow);
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pet.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final health = await HealthService().isEnabled;
    final counted = await Usage.instance.allowed ?? false;
    final mayCount = Usage.instance.available && !await Usage.instance.tooYoung;
    final copy = (await SharedPreferences.getInstance()).getString(lastCopyKey);
    if (!mounted) return;
    setState(() {
      _health = health;
      _counted = counted;
      _mayCount = mayCount;
      _lastCopy = copy == null ? null : DateTime.tryParse(copy);
    });
  }

  /// The strip behind the clock takes the colour of the band under it.
  void _follow() {
    final edge = MediaQuery.viewPaddingOf(context).top + 1;
    var world = World.water;
    for (final MapEntry(key: band, value: key) in _bands.entries) {
      if (key.currentContext?.findRenderObject() case final RenderBox box
          when box.localToGlobal(Offset.zero).dy <= edge) {
        world = band;
      }
    }
    if (world != _top) setState(() => _top = world);
  }

  /// Opens [screen], and shows what was changed there.
  Future<void> _go(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) await _load();
  }

  Future<void> _sheet(Future<void> Function(BuildContext) show) async {
    await show(context);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fasting = context.watch<FastingService>();
    final plus = context.watch<PlusService>();
    final parts = context.watch<Parts>();
    final ringing = reminderCountOf(context.watch<HabitProvider>(), fasting);
    final quiet = quietNow;
    final now = DateTime.now();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _top.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _top.field,
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            controller: _scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InWorld(
                  World.water,
                  key: _bands[World.water] ??= GlobalKey(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
                    child: Row(
                      children: [
                        TopIcon(
                          'back',
                          MaterialLocalizations.of(context).backButtonTooltip,
                          () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 4),
                        TopTitle(l.settings),
                      ],
                    ),
                  ),
                ),
                _Band(
                  world: World.water,
                  title: l.yourParts,
                  note: l.partsShown(
                    Parts.all.where(parts.shows).length,
                    Parts.all.length,
                  ),
                  art: 'phone',
                  onTap: () => _go(const PartsScreen()),
                ),
                _petBand(l),
                _Band(
                  key: _bands[World.calm] ??= GlobalKey(),
                  world: World.calm,
                  title: l.reminders,
                  note: l.listed([
                    l.reminderCount(ringing),
                    if (quiet != null && ringing > 0)
                      l.quietFromLow(clockOf(quiet.from)),
                  ]),
                  art: 'lamp',
                  onTap: () => _go(const RemindersScreen()),
                ),
                if (parts.shows(AppPart.fasting))
                  _Band(
                    key: _bands[World.wine] ??= GlobalKey(),
                    world: World.wine,
                    title: l.fasting,
                    note: fasting.isFastDay(addDays(now, 0))
                        ? l.fastingToday
                        : l.fastingDesc,
                    art: 'lantern',
                    onTap: () => _go(const FastingSettingsScreen()),
                  ),
                if (Platform.isIOS)
                  _Band(
                    key: _bands[World.move] ??= GlobalKey(),
                    world: World.move,
                    title: l.appleHealth,
                    note: _health ? l.comesInFromHealth : l.off,
                    art: 'steps',
                    onTap: () => _sheet(showHealthSheet),
                  ),
                InWorld(
                  World.night,
                  key: _bands[World.night] ??= GlobalKey(),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 120),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        22,
                        14,
                        32 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      child: Panel.rows(
                        children: [
                          _Line(l.you, '', () => _go(const ProfileScreen())),
                          _Line(
                            l.language,
                            l.isArabic ? 'العربية' : 'English',
                            () => _sheet(showLanguageSheet),
                          ),
                          _Line(
                            l.units,
                            l.unitNames(usUnits),
                            () => _sheet(showUnitsSheet),
                          ),
                          _Line(
                            l.appLock,
                            AppLockService.instance.isEnabled ? l.on : l.off,
                            () => _sheet(showLockSheet),
                          ),
                          _Line(l.sounds, Sounds.on ? l.on : l.off, () {
                            Sounds.turn(!Sounds.on);
                            setState(() {});
                          }),
                          _Line(l.backup, switch (_lastCopy) {
                            null => l.noCopyYet,
                            final day when isSameDay(day, now) => l.today,
                            final day => l.shortMonthDay(day),
                          }, () => _go(const BackupScreen())),
                          if (People.instance.available &&
                              parts.shows(AppPart.coach))
                            _Line(
                              l.coach,
                              People.instance.mine?.coach?.name ?? '',
                              () => _go(const CoachScreen()),
                            ),
                          _Line(
                            l.calculators,
                            '',
                            () => _go(const CalculatorsScreen()),
                          ),
                          if (plus.available)
                            _Line(
                              plus.hasAi ? l.plus : l.supporter,
                              plus.isActive ? l.on : l.seeWhatItDoes,
                              () => _go(const PlusScreen()),
                            ),
                          if (_mayCount)
                            _Line(
                              l.helpImprove,
                              _counted ? l.on : l.off,
                              () => _sheet(showUsageSheet),
                            ),
                          _Line(l.aboutApp, '', () => _sheet(showAboutSheet)),
                          _Line(
                            l.deleteEverything,
                            '',
                            () => _sheet(showDeleteSheet),
                          ),
                        ],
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

  Widget _petBand(AppLocalizations l) {
    final pet = context.watch<PetService>();
    return InWorld(
      World.done,
      key: _bands[World.done] ??= GlobalKey(),
      child: SizedBox(
        height: 250,
        child: Stack(
          children: [
            Positioned.fill(
              child: Pressable(
                scale: 1,
                onTap: () {
                  _pet.act(PetAct.poke);
                  _go(const PetScreen());
                },
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: HabitGround(
                            World.done,
                            36,
                            mirror:
                                Directionality.of(context) == TextDirection.rtl,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: PetView(_pet..x = box.maxWidth - 104),
                      ),
                      PositionedDirectional(
                        start: 24,
                        top: 30,
                        width: box.maxWidth - 218,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                pet.mode == PetMode.off
                                    ? l.thePet
                                    : petName(context),
                                textScaler: TextScaler.noScaling,
                                style: askStyle(l, 78),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l.petModeShort(pet.mode.name),
                              maxLines: 2,
                              textScaler: MediaQuery.textScalerOf(
                                context,
                              ).clamp(maxScaleFactor: 1.3),
                              style: const TextStyle(fontSize: 20, height: 1.3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A setting as wide as the screen, with an object that stands on its edge.
class _Band extends StatelessWidget {
  final World world;
  final String title, note, art;
  final VoidCallback onTap;

  const _Band({
    super.key,
    required this.world,
    required this.title,
    required this.note,
    required this.art,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final arabic = AppLocalizations.of(context).isArabic;
    return InWorld(
      world,
      child: Pressable(
        onTap: onTap,
        scale: 0.98,
        radius: 0,
        child: ClipRect(
          child: Stack(
            children: [
              PositionedDirectional(
                end: 14,
                top: 6,
                child: ObjectArt(art, size: 112),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 98),
                alignment: AlignmentDirectional.centerStart,
                padding: const EdgeInsetsDirectional.fromSTEB(24, 10, 126, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: arabic ? 32 : 38,
                          height: arabic ? 1.3 : 1.05,
                          letterSpacing: arabic ? 0 : -1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(note, style: const TextStyle(fontSize: 18)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A name and what it is set to.
class _Line extends StatelessWidget {
  final String title, value;
  final VoidCallback onTap;

  const _Line(this.title, this.value, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      // A value that doesn't fit beside its title goes under it.
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                height: 1.25,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              value,
              style: TextStyle(fontSize: 18, color: World.of(context).quiet),
            ),
          ],
        ),
      ),
    ),
  );
}
