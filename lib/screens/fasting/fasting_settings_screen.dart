import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../services/fasting_service.dart';
import '../../services/notification_service.dart';
import '../../utils/dates.dart';
import '../../utils/undo.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';
import 'fasting_screen.dart';

/// Days to make up first, then where the times come from, which days are
/// fasted and the two reminders.
class FastingSettingsScreen extends StatefulWidget {
  final DateTime Function() clock;

  const FastingSettingsScreen({super.key, this.clock = DateTime.now});

  @override
  State<FastingSettingsScreen> createState() => _FastingSettingsScreenState();
}

class _FastingSettingsScreenState extends State<FastingSettingsScreen> {
  final _fasting = FastingService.instance;

  Future<void> _change(VoidCallback set) async {
    await _fasting.change(set);
    if (mounted) await followFasting(context);
  }

  /// A reminder is only on when the phone lets it show.
  Future<void> _remind(bool on, VoidCallback set) async {
    if (on && !await NotificationService.instance.requestPermissions()) {
      if (!mounted) return;
      showMessage(
        context,
        AppLocalizations.of(context).notificationsPermissionDenied,
      );
      return;
    }
    if (mounted) await _change(set);
  }

  Future<void> _owe(Future<Undo?> Function() change, String said) async {
    HapticFeedback.lightImpact();
    final undo = await change();
    if (undo == null || !mounted) return;
    showMessage(
      context,
      said,
      onUndo: () async {
        await undo();
        if (mounted) await followFasting(context);
      },
    );
    await followFasting(context);
  }

  Future<void> _pickCity() async {
    final l = AppLocalizations.of(context);
    final today = widget.clock();
    final city = await showSheet<City>(
      context,
      title: l.yourCity,
      Panel.rows(
        children: [
          for (final c in fastingCities)
            ItemRow(
              title: l.isArabic ? c.ar : c.en,
              subtitle: switch (_fasting.timesFor(today, city: c)) {
                (:final suhoorEnds, :final iftar) =>
                  '${clockTime(suhoorEnds)} – ${clockTime(iftar)}',
              },
              trailing: c.id == _fasting.city.id
                  ? const AppIcon('check', size: 26)
                  : const SizedBox.shrink(),
              onTap: () => Navigator.pop(context, c),
            ),
        ],
      ),
    );
    if (city != null) await _change(() => _fasting.city = city);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fasting = context.watch<FastingService>();
    final today = addDays(widget.clock(), 0);
    final times = fasting.timesFor(today);
    final ramadan = fasting.ramadanDay(today);
    final start = fasting.ramadanStart(today);
    final warn = fasting.warnBefore;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.wine.field,
        body: InWorld(
          World.wine,
          child: SafeArea(
            bottom: false,
            child: Column(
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
                      TopTitle(l.fasting),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(
                      bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: [
                      _owed(l, fasting.daysOwed),
                      _city(l, times),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Panel.rows(
                              children: [
                                ToggleRow(
                                  l.ramadan,
                                  subtitle: !fasting.ramadan || ramadan == null
                                      ? l.startsAround(l.longDate(start))
                                      : l.ramadanToday(ramadan),
                                  value: fasting.ramadan,
                                  onChanged: (v) =>
                                      _change(() => fasting.ramadan = v),
                                ),
                                // The moon decides, so it can be moved.
                                if (fasting.ramadan)
                                  CountRow(
                                    label: l.firstDay,
                                    text: l.shortMonthDay(start),
                                    value: fasting.moonShift.toDouble(),
                                    min: -2,
                                    max: 2,
                                    onChanged: (v) => _change(
                                      () => fasting.moonShift = v.toInt(),
                                    ),
                                  ),
                              ],
                            ),
                            SectionLabel(l.alsoFast),
                            WeekdayPicker(
                              value: fasting.weekdays,
                              none: true,
                              onChanged: (v) =>
                                  _change(() => fasting.weekdays = v),
                            ),
                            const SizedBox(height: 10),
                            Panel.rows(
                              children: [
                                ToggleRow(
                                  l.whiteDays,
                                  subtitle: l.whiteDaysNote,
                                  value: fasting.whiteDays,
                                  onChanged: (v) =>
                                      _change(() => fasting.whiteDays = v),
                                ),
                              ],
                            ),
                            SectionLabel(l.reminders),
                            Panel.rows(
                              children: [
                                ToggleRow(
                                  l.beforeSuhoorEnds,
                                  subtitle: warn == null
                                      ? null
                                      : l.ringsAt(
                                          clockTime(
                                            times.suhoorEnds.subtract(
                                              Duration(minutes: warn),
                                            ),
                                          ),
                                        ),
                                  value: warn != null,
                                  onChanged: (v) => _remind(
                                    v,
                                    () => fasting.warnBefore = v ? 30 : null,
                                  ),
                                ),
                                if (warn != null)
                                  CountRow(
                                    label: l.minutesBefore,
                                    value: warn.toDouble(),
                                    min: 10,
                                    max: 90,
                                    step: 5,
                                    onChanged: (v) => _change(
                                      () => fasting.warnBefore = v.toInt(),
                                    ),
                                  ),
                                ToggleRow(
                                  l.atIftar,
                                  subtitle: l.oneQuietNote,
                                  value: fasting.iftarReminder,
                                  onChanged: (v) => _remind(
                                    v,
                                    () => fasting.iftarReminder = v,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _owed(AppLocalizations l, int owed) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$owed',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 140,
                    height: l.isArabic ? 1.1 : 0.95,
                    letterSpacing: -6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      l.daysToMakeUp(owed),
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 28,
                        height: l.isArabic ? 1.3 : 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (owed > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              spacing: 2,
              children: [
                for (var i = 0; i < owed.clamp(0, 30); i++)
                  ObjectArt('dates', size: owed > 9 ? 34 : 54),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Pressable(
              label: l.addADay,
              radius: 28,
              onTap: () =>
                  _owe(() => _fasting.addOwed(widget.clock()), l.addedToMakeUp),
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: World.wine.deeper,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Center(child: AppIcon('plus', size: 30)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: BigButton(
                owed == 0 ? l.allMadeUp : l.madeUpOne,
                quiet: owed == 0,
                onPressed: owed == 0
                    ? null
                    : () => _owe(_fasting.makeUpOne, l.oneMadeUp),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _city(
    AppLocalizations l,
    ({DateTime suhoorEnds, DateTime iftar}) times,
  ) => InWorld(
    World.calm,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onTap: _pickCity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        l.isArabic ? _fasting.city.ar : _fasting.city.en,
                        style: const TextStyle(
                          fontSize: 42,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const AppIcon('chevron', size: 30),
                ],
              ),
            ),
          ),
          Panel.rows(
            children: [
              CountRow(
                label: l.fajr,
                text: clockTime(times.suhoorEnds),
                value: _fasting.fajrOffset.toDouble(),
                min: -30,
                max: 30,
                onChanged: (v) =>
                    _change(() => _fasting.fajrOffset = v.toInt()),
              ),
              CountRow(
                label: l.iftar,
                text: clockTime(times.iftar),
                value: _fasting.iftarOffset.toDouble(),
                min: -30,
                max: 30,
                onChanged: (v) =>
                    _change(() => _fasting.iftarOffset = v.toInt()),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Text(l.timesNote, style: const TextStyle(fontSize: 18)),
          ),
        ],
      ),
    ),
  );
}
