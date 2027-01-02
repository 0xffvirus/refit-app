import 'dart:math';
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
import '../utils/undo.dart';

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

  List<Habit> get habits => [
    for (final h in _allHabits)
      if (!h.archived) h,
  ];
  List<Habit> get archivedHabits => [
    for (final h in _allHabits)
      if (h.archived) h,
  ];
  Map<String, int> get streaks => _streaks;

  /// Every mood and sleep log, by [dateKey].
  Map<String, DailyLog> get allLogs => _logs;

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
      for (final h in habits) h.id: currentStreak(h, doneDates(h.id), today),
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

  // ── Completion ──

  /// Every day it was done, as [dateKey].
  Set<String> doneDates(String habitId) => {
    for (final MapEntry(:key, :value) in (_entries[habitId] ?? {}).entries)
      if (value.completed) key,
  };

  bool isHabitCompletedOnDate(String habitId, DateTime date) =>
      _entries[habitId]?[dateKey(date)]?.completed ?? false;

  int amountOn(String habitId, DateTime date) =>
      _entries[habitId]?[dateKey(date)]?.amount ?? 0;

  /// How much was done on [date]. Nothing counts beyond what was planned.
  int progressOn(Habit habit, DateTime date) =>
      isHabitCompletedOnDate(habit.id, date)
      ? habit.target
      : min(amountOn(habit.id, date), habit.target);

  int longestStreakOf(Habit habit) =>
      longestStreak(habit, doneDates(habit.id), today);

  /// How often it was done in the last 30 days, out of how often it was
  /// planned. Today only counts once it is done.
  ({int done, int of}) lastMonth(Habit habit) {
    final done = doneDates(habit.id);
    final began = [
      dateKey(habit.createdAt),
      ...done,
    ].reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    var days = 0, planned = 0, times = 0;
    for (var back = 0; back < 30; back++) {
      final date = addDays(today, -back);
      final key = dateKey(date);
      if (key.compareTo(began) < 0) break;
      final isDone = done.contains(key);
      days++;
      if (isDone) times++;
      if (isDone || back > 0 && habit.isDueOn(date)) planned++;
    }
    return (
      done: times,
      of: habit.isWeekly
          ? max(times, (days * habit.weeklyTarget / 7).floor())
          : planned,
    );
  }

  /// The habits planned for [date], plus any done on it anyway.
  List<Habit> habitsFor(DateTime date) => [
    for (final h in habits)
      if (h.isDueOn(date) || isHabitCompletedOnDate(h.id, date)) h,
  ];

  int completedCountForDate(DateTime date) => [
    for (final h in habits)
      if (isHabitCompletedOnDate(h.id, date)) h,
  ].length;

  /// True when something was done on [date] and nothing is left. A weekly habit
  /// that had its times this week is not left.
  bool isDayDone(DateTime date) =>
      completedCountForDate(date) > 0 &&
      habitsFor(date).every((h) => !isLeftOn(h, date));

  bool isLeftOn(Habit h, DateTime date) =>
      !isHabitCompletedOnDate(h.id, date) &&
      !(h.isWeekly && timesInWeek(h.id, date) >= h.weeklyTarget);

  /// The part of the habits of [date] that were done. Null without habits, or
  /// when the day is still to come.
  double? shareOf(DateTime date) {
    final all = habitsFor(date).length;
    return all == 0 || date.isAfter(today)
        ? null
        : completedCountForDate(date) / all;
  }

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

  // ── Mood and sleep ──

  DailyLog? getDailyLogForDate(DateTime date) => _logs[dateKey(date)];

  /// Saves the parts that are given. [night] is when it began and ended, as in
  /// [DailyLog.bed]. Undo takes back only those parts.
  Future<Undo> saveDailyLog({
    required DateTime date,
    int? mood,
    (int, int)? night,
    int? quality,
  }) async {
    final was =
        getDailyLogForDate(date) ?? DailyLog(id: _uuid.v4(), date: date);
    Future<void> save(DailyLog log) async {
      await _db.upsertDailyLog(log, byHand: night != null);
      await initialize();
    }

    await save(
      DailyLog(
        id: was.id,
        date: date,
        mood: mood ?? was.mood,
        sleepHours: night == null ? was.sleepHours : (night.$2 - night.$1) / 60,
        bed: night == null ? was.bed : night.$1,
        wake: night == null ? was.wake : night.$2,
        sleepQuality: quality ?? was.sleepQuality,
      ),
    );
    return () {
      final now = getDailyLogForDate(date) ?? was;
      return save(
        DailyLog(
          id: now.id,
          date: date,
          mood: mood == null ? now.mood : was.mood,
          sleepHours: night == null ? now.sleepHours : was.sleepHours,
          bed: night == null ? now.bed : was.bed,
          wake: night == null ? now.wake : was.wake,
          sleepQuality: quality == null ? now.sleepQuality : was.sleepQuality,
        ),
      );
    };
  }
}
