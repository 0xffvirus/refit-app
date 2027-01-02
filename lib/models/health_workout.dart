/// A workout that another app or a watch wrote in Apple Health. It has no
/// sets, so it is kept apart from the ones done here.
class HealthWorkout {
  /// The one it has in Apple Health, so that reading it twice changes nothing.
  final String id;

  /// The name Apple Health has for it, in small letters: `running`.
  final String kind;
  final DateTime startedAt;
  final DateTime endedAt;

  const HealthWorkout({
    required this.id,
    required this.kind,
    required this.startedAt,
    required this.endedAt,
  });

  int get minutes => endedAt.difference(startedAt).inMinutes;

  Map<String, dynamic> toMap() => {
    'id': id,
    'kind': kind,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt.toIso8601String(),
  };

  factory HealthWorkout.fromMap(Map<String, dynamic> map) => HealthWorkout(
    id: map['id'] as String,
    kind: map['kind'] as String,
    startedAt: DateTime.parse(map['started_at'] as String),
    endedAt: DateTime.parse(map['ended_at'] as String),
  );
}
