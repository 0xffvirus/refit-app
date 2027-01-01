import '../utils/dates.dart';

class DailyLog {
  final String id;
  final DateTime date;

  /// 1 to 5, or 0 when it isn't picked.
  final int mood;
  final double sleepHours;

  /// When the night began and ended, in minutes after the midnight [date]
  /// starts with. Below zero is the evening before. Null when only the hours
  /// are known.
  final int? bed, wake;

  /// 1 to 4, or 0 when it isn't picked.
  final int sleepQuality;

  const DailyLog({
    required this.id,
    required this.date,
    this.mood = 0,
    this.sleepHours = 0,
    this.bed,
    this.wake,
    this.sleepQuality = 0,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': dateKey(date),
    'mood': mood,
    'sleep_hours': sleepHours,
    'bed': bed,
    'wake': wake,
    'sleep_quality': sleepQuality,
  };

  factory DailyLog.fromMap(Map<String, dynamic> map) => DailyLog(
    id: map['id'] as String,
    date: DateTime.parse(map['date'] as String),
    mood: map['mood'] as int,
    sleepHours: (map['sleep_hours'] as num).toDouble(),
    bed: map['bed'] as int?,
    wake: map['wake'] as int?,
    sleepQuality: map['sleep_quality'] as int? ?? 0,
  );
}
