import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/habit.dart';
import '../models/habit_entry.dart';
import '../models/daily_log.dart';
import '../services/database_service.dart';
import '../services/fasting_service.dart';
import '../services/notification_service.dart';
import '../utils/dates.dart';
import '../utils/request_sequencer.dart';
import '../utils/streak.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({DateTime Function() clock = DateTime.now}) : _clock = clock;

  final DateTime Function() _clock;
  final DatabaseService _db = DatabaseService();
  final _uuid = const Uuid();
  final _loads = RequestSequencer();
  bool _disposed = false;

  /// False until the database has answered once.
  bool loaded = false;

  List<Habit> _allHabits = [];
  // Entries by habit id, then by [dateKey].
  Map<String, Map<String, HabitEntry>> _entries = {};
  Map<String, DailyLog> _logs = {};
  Map<String, int> _streaks = {};

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  List<Habit> get habits => [
    for (final h in _allHabits)
      if (!h.archived) h,
  ];
  List<Habit> get archivedHabits => [
    for (final h in _allHabits)
      if (h.archived) h,
  ];
  Map<String, int> get streaks => _streaks;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  int get daysInMonth => DateTime(_selectedYear, _selectedMonth + 1, 0).day;

  /// Every mood and sleep log, by [dateKey].
  Map<String, DailyLog> get allLogs => _logs;

  /// The selected month's logs.
  List<DailyLog> get dailyLogs => [
    for (final log in _logs.values)
      if (log.date.year == _selectedYear && log.date.month == _selectedMonth)
        log,
  ];

  /// The day being lived, which in fasting mode lasts until dawn.
  DateTime get today => FastingService.instance.dayOf(_clock());

  Future<void> initialize() async {
    final token = _loads.next();
    final habits = await _db.fetchAllHabits();
    final entries = await _db.fetchHabitEntries();
    final logs = await _db.fetchDailyLogs();
    if (!_loads.isCurrent(token)) return;
    _allHabits = habits;
    _entries = {};
    for (final e in entries) {
      _entries.putIfAbsent(e.habitId, () => {})[dateKey(e.date)] = e;
    }
    _logs = {for (final log in logs) dateKey(log.date): log};
    loaded = true;
    _changed();
  }

  void _changed() {
    _streaks = {
      for (final h in habits) h.id: currentStreak(h, _doneDates(h.id), today),
    };
    NotificationService.instance.refreshHabits(habits, {
      for (final h in habits)
        if (isHabitCompletedOnDate(h.id, today)) h.id,
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> setMonth(int year, int month) async {
    _selectedYear = year;
    _selectedMonth = month;
    notifyListeners();
  }

  // ── Completion ──

  Set<String> _doneDates(String habitId) => {
    for (final MapEntry(:key, :value) in (_entries[habitId] ?? {}).entries)
      if (value.completed) key,
  };

  bool isHabitCompletedOnDate(String habitId, DateTime date) =>
      _entries[habitId]?[dateKey(date)]?.completed ?? false;

  int amountOn(String habitId, DateTime date) =>
      _entries[habitId]?[dateKey(date)]?.amount ?? 0;

  /// The habits planned for [date], plus any done on it anyway.
  List<Habit> habitsFor(DateTime date) => [
    for (final h in habits)
      if (h.isDueOn(date) || isHabitCompletedOnDate(h.id, date)) h,
  ];

  int completedCountForDate(DateTime date) => [
    for (final h in habits)
      if (isHabitCompletedOnDate(h.id, date)) h,
  ].length;

  /// How often a weekly habit was done in the week of [date].
  int timesInWeek(String habitId, DateTime date) {
    final start = sundayOf(date);
    return [
      for (var d = 0; d < 7; d++)
        if (isHabitCompletedOnDate(habitId, addDays(start, d))) d,
    ].length;
  }

  Future<void> toggleHabitForDate(String habitId, DateTime date) async {
    await _db.toggleHabitEntry(habitId: habitId, date: date);
    await initialize();
  }

  Future<void> setAmount(Habit habit, DateTime date, int amount) async {
    await _db.setHabitAmount(habit, date, amount);
    await initialize();
  }

  // ── Editing ──

  Future<void> addHabit(String name, {String icon = '', int color = 0}) =>
      saveHabit(
        Habit(
          id: _uuid.v4(),
          name: name,
          sortOrder: _allHabits.length,
          createdAt: _clock(),
          icon: icon,
          color: color,
        ),
      );

  Future<void> saveHabit(Habit habit) async {
    if (_allHabits.any((h) => h.id == habit.id)) {
      await _db.updateHabit(habit);
    } else {
      await _db.insertHabit(habit);
    }
    await initialize();
  }

  Future<void> removeHabit(String habitId) async {
    await _db.deleteHabit(habitId);
    await initialize();
  }

  Future<void> reorderHabits(int oldIndex, int newIndex) async {
    final active = habits;
    active.insert(newIndex, active.removeAt(oldIndex));
    _allHabits = [...active, ...archivedHabits];
    notifyListeners();
    await _db.reorderHabits(_allHabits);
  }

  // ── Mood and sleep ──

  DailyLog? getDailyLogForDate(DateTime date) => _logs[dateKey(date)];

  /// Saves the parts that are given. 0 stands for "not logged".
  Future<void> saveDailyLog({
    required DateTime date,
    int? mood,
    double? sleepHours,
  }) async {
    final existing = getDailyLogForDate(date);
    await _db.upsertDailyLog(
      DailyLog(
        id: existing?.id ?? _uuid.v4(),
        date: date,
        mood: mood ?? existing?.mood ?? 0,
        sleepHours: sleepHours ?? existing?.sleepHours ?? 0,
      ),
    );
    await initialize();
  }

  // ── Statistics for the selected month ──

  // The last day of the month that has happened, or 0 for a future month.
  int get _lastDay {
    final now = today;
    final month = DateTime(_selectedYear, _selectedMonth);
    if (month.isAfter(now)) return 0;
    return now.year == _selectedYear && now.month == _selectedMonth
        ? now.day
        : daysInMonth;
  }

  /// The share of planned days that were done, or null if there were none.
  double? habitCompletionRate(Habit habit) {
    final done = _doneDates(habit.id);
    final began = [
      dateKey(habit.createdAt),
      ...done,
    ].reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    var planned = 0;
    var completed = 0;
    for (var d = 1; d <= _lastDay; d++) {
      final date = DateTime(_selectedYear, _selectedMonth, d);
      final key = dateKey(date);
      if (key.compareTo(began) < 0) continue;
      final isDone = done.contains(key);
      if (habit.isDueOn(date) || isDone) planned++;
      if (isDone) completed++;
    }
    if (planned == 0) return null;
    if (!habit.isWeekly) return completed / planned;
    return (completed / (planned / 7 * habit.weeklyTarget)).clamp(0, 1);
  }

  double overallCompletionRate() {
    final rates = habits.map(habitCompletionRate).nonNulls;
    if (rates.isEmpty) return 0;
    return rates.reduce((a, b) => a + b) / rates.length;
  }

  List<MapEntry<Habit, double>> habitRanking() => [
    for (final h in habits)
      if (habitCompletionRate(h) case final rate?) MapEntry(h, rate),
  ]..sort((a, b) => b.value.compareTo(a.value));

  double dailyCompletionRate(int day) {
    final date = DateTime(_selectedYear, _selectedMonth, day);
    final planned = habitsFor(date);
    if (planned.isEmpty) return 0;
    return completedCountForDate(date) / planned.length;
  }
}
