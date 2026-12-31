import '../utils/dates.dart';

class Workout {
  final String id;
  final DateTime date;
  final DateTime startedAt;

  /// Null while the workout is still going.
  final DateTime? finishedAt;

  const Workout({
    required this.id,
    required this.date,
    required this.startedAt,
    this.finishedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': dateKey(date),
    'started_at': startedAt.toIso8601String(),
    'finished_at': finishedAt?.toIso8601String(),
  };

  factory Workout.fromMap(Map<String, dynamic> map) => Workout(
    id: map['id'] as String,
    date: DateTime.parse(map['date'] as String),
    startedAt: DateTime.parse(map['started_at'] as String),
    finishedAt: map['finished_at'] == null
        ? null
        : DateTime.parse(map['finished_at'] as String),
  );
}

class WorkoutSet {
  final String id;
  final String workoutId;

  /// A key of the built-in exercise list, or a name the user typed.
  final String exercise;

  /// Kilograms; 0 for bodyweight.
  final double weight;
  final int reps;
  final DateTime createdAt;

  const WorkoutSet({
    required this.id,
    required this.workoutId,
    required this.exercise,
    required this.weight,
    required this.reps,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'workout_id': workoutId,
    'exercise': exercise,
    'weight': weight,
    'reps': reps,
    'created_at': createdAt.toIso8601String(),
  };

  factory WorkoutSet.fromMap(Map<String, dynamic> map) => WorkoutSet(
    id: map['id'] as String,
    workoutId: map['workout_id'] as String,
    exercise: map['exercise'] as String,
    weight: (map['weight'] as num).toDouble(),
    reps: map['reps'] as int,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}
