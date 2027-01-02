class HabitEntry {
  final String id;
  final String habitId;
  final DateTime date;
  final bool completed;

  /// Progress towards the habit's target. 0 for a plain checkbox.
  final int amount;

  HabitEntry({
    required this.id,
    required this.habitId,
    required this.date,
    required this.completed,
    this.amount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habit_id': habitId,
      'date': _dateOnly(date),
      'completed': completed ? 1 : 0,
      'amount': amount,
    };
  }

  factory HabitEntry.fromMap(Map<String, dynamic> map) {
    return HabitEntry(
      id: map['id'] as String,
      habitId: map['habit_id'] as String,
      date: DateTime.parse(map['date'] as String),
      completed: (map['completed'] as int) == 1,
      amount: map['amount'] as int,
    );
  }

  HabitEntry copyWith({bool? completed}) {
    return HabitEntry(
      id: id,
      habitId: habitId,
      date: date,
      completed: completed ?? this.completed,
      amount: amount,
    );
  }

  static String _dateOnly(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
