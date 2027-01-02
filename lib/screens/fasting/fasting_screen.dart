import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/habit_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/database_service.dart';
import '../../services/fasting_service.dart';
import '../../services/notification_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../widgets/ui.dart';
import '../food/food_sheets.dart' show showSheet;

/// Fasting mode: times, the days fasted and the ones to make up.
class FastingScreen extends StatefulWidget {
  const FastingScreen({super.key});

  @override
  State<FastingScreen> createState() => _FastingScreenState();
}

class _FastingScreenState extends State<FastingScreen> {
  final _db = DatabaseService();
  Map<String, String> _days = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final days = await _db.fetchFastingDays();
    if (mounted) setState(() => _days = days);
  }

  Future<void> _setDay(String date, String? status) async {
    await _db.setFastingDay(date, status);
    await _load();
  }

  /// Changes a setting and moves everything that follows the fasting day.
  Future<void> _update({
    bool? enabled,
    City? city,
    int? weekdays,
    int? fajrOffset,
    int? iftarOffset,
  }) async {
    final water = context.read<WaterProvider>();
    final food = context.read<FoodProvider>();
    final habits = context.read<HabitProvider>();
    await FastingService.instance.update(
      enabled: enabled,
      city: city,
      weekdays: weekdays,
      fajrOffset: fajrOffset,
      iftarOffset: iftarOffset,
    );
    await water.initialize();
    await food.load();
    await habits.initialize();
    await NotificationService.instance.refresh();
  }

  Future<void> _pickCity() async {
    final l = AppLocalizations.of(context);
    final current = FastingService.instance.city;
    final city = await showSheet<City>(
      context,
      Column(
        children: [
          for (final c in fastingCities)
            ItemRow(
              title: l.isArabic ? c.ar : c.en,
              trailing: c.id == current.id
                  ? const Icon(Icons.check, size: 20, color: AppColors.accent)
                  : const SizedBox.shrink(),
              onTap: () => Navigator.pop(context, c),
            ),
        ],
      ),
    );
    if (city != null) await _update(city: city);
  }

  Future<void> _addRamadanHabits() async {
    final l = AppLocalizations.of(context);
    final habits = context.read<HabitProvider>();
    final names = {for (final h in habits.habits) h.name};
    for (final (icon, name) in l.ramadanHabits) {
      if (!names.contains(name)) await habits.addHabit(name, icon: icon);
    }
    if (mounted) showMessage(context, l.habitsAdded);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fasting = context.watch<FastingService>();
    final today = addDays(DateTime.now(), 0);
    final times = fasting.timesFor(today);
    final missed = [
      for (final MapEntry(:key, :value) in _days.entries)
        if (value == 'missed') key,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.fastingMode)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Panel.rows(
            children: [
              ItemRow(
                title: l.fastingMode,
                subtitle: l.fastingModeDesc,
                onTap: () => _update(enabled: !fasting.enabled),
                trailing: Switch(
                  value: fasting.enabled,
                  onChanged: (v) => _update(enabled: v),
                ),
              ),
            ],
          ),
          if (fasting.enabled) ...[
            const SizedBox(height: 16),
            Panel(
              child: Row(
                children: [
                  Expanded(child: _time(l.suhoorEnds, times.suhoorEnds)),
                  const SizedBox(width: 16),
                  Expanded(child: _time(l.iftar, times.iftar)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Panel.rows(
              children: [
                ItemRow(
                  icon: Icons.location_on_outlined,
                  title: l.city,
                  onTap: _pickCity,
                  trailing: Text(
                    l.isArabic ? fasting.city.ar : fasting.city.en,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                _offset(
                  l.suhoorEnds,
                  fasting.fajrOffset,
                  (v) => _update(fajrOffset: v),
                ),
                _offset(
                  l.iftar,
                  fasting.iftarOffset,
                  (v) => _update(iftarOffset: v),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                l.timesNote,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
            SectionLabel(l.fastingDaysLabel),
            WeekdayPicker(
              value: fasting.weekdays,
              onChanged: (v) => _update(weekdays: v),
            ),
            SectionLabel(l.lastDays),
            Panel.rows(
              children: [
                for (var i = 0; i < 7; i++)
                  if (addDays(today, -i) case final day
                      when fasting.isFastDay(day))
                    _day(l, day),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                l.notFastedNote,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Panel.rows(
            children: [
              if (fasting.enabled || missed.isNotEmpty)
                ItemRow(
                  icon: Icons.event_repeat_outlined,
                  title: l.daysToMakeUp(missed.length),
                  trailing: missed.isEmpty
                      ? const SizedBox.shrink()
                      : SoftButton(
                          l.madeUpOne,
                          onPressed: () async {
                            final day = missed.first;
                            await _setDay(day, 'made_up');
                            if (!context.mounted) return;
                            showMessage(
                              context,
                              l.madeUpOne,
                              onUndo: () => _setDay(day, 'missed'),
                            );
                          },
                        ),
                ),
              ItemRow(
                icon: Icons.add,
                title: l.addRamadanHabits,
                subtitle: [
                  for (final (_, name) in l.ramadanHabits) name,
                ].join(l.isArabic ? '، ' : ', '),
                trailing: const SizedBox.shrink(),
                onTap: _addRamadanHabits,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _time(String label, DateTime time) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: AppColors.textSecondary)),
      Text(
        clockTime(time),
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          fontFeatures: tabularFigures,
        ),
      ),
    ],
  );

  Widget _offset(String label, int value, ValueChanged<int> onChanged) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_outlined,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
          IconButton(
            icon: const Icon(Icons.remove, size: 20),
            tooltip: '$label -1',
            onPressed: value > -30 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 60,
            child: Text(
              l.minutesOffset(value),
              textAlign: TextAlign.center,
              style: const TextStyle(fontFeatures: tabularFigures),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, size: 20),
            tooltip: '$label +1',
            onPressed: value < 30 ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }

  Widget _day(AppLocalizations l, DateTime day) {
    final key = dateKey(day);
    final status = _days[key];
    void toggle(String to) => _setDay(key, status == to ? null : to);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(l.shortDate(day), style: const TextStyle(fontSize: 15)),
          ),
          SizedBox(
            width: 88,
            child: Choice(
              label: l.fasted,
              selected: status == 'fasted' || status == 'made_up',
              onTap: () => toggle('fasted'),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 88,
            child: Choice(
              label: l.notFasted,
              selected: status == 'missed',
              onTap: () => toggle('missed'),
            ),
          ),
        ],
      ),
    );
  }
}
