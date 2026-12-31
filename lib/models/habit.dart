class Habit {
  /// [weekdays] with every day set.
  static const everyDay = 127;

  final String id;
  final String name;
  final int sortOrder;
  final DateTime createdAt;

  /// A key of `habitIcons`; empty means the default icon.
  final String icon;

  /// An index into `habitColors`.
  final int color;

  /// One bit per weekday, Sunday first.
  final int weekdays;

  /// Times a week, on any days. 0 means every day in [weekdays].
  final int weeklyTarget;

  /// How much counts as done, such as 20 pages. 1 is a plain checkbox.
  final int target;
  final String unit;

  /// Minutes after midnight, or null for no reminder.
  final int? reminderMinutes;
  final bool archived;

  Habit({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.createdAt,
    this.icon = '',
    this.color = 0,
    this.weekdays = everyDay,
    this.weeklyTarget = 0,
    this.target = 1,
    this.unit = '',
    this.reminderMinutes,
    this.archived = false,
  });

  bool get isWeekly => weeklyTarget > 0;

  bool isDueOn(DateTime date) =>
      isWeekly || weekdays & (1 << (date.weekday % 7)) != 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'sort_order': sortOrder,
      'created_at': createdAt.toIso8601String(),
      'icon': icon,
      'color': color,
      'weekdays': weekdays,
      'weekly_target': weeklyTarget,
      'target': target,
      'unit': unit,
      'reminder_minutes': reminderMinutes,
      'archived': archived ? 1 : 0,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: map['sort_order'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      icon: map['icon'] as String,
      color: map['color'] as int,
      weekdays: map['weekdays'] as int,
      weeklyTarget: map['weekly_target'] as int,
      target: map['target'] as int,
      unit: map['unit'] as String,
      reminderMinutes: map['reminder_minutes'] as int?,
      archived: map['archived'] == 1,
    );
  }

  Habit copyWith({String? name, int? sortOrder, bool? archived}) {
    return Habit(
      id: id,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
      icon: icon,
      color: color,
      weekdays: weekdays,
      weeklyTarget: weeklyTarget,
      target: target,
      unit: unit,
      reminderMinutes: reminderMinutes,
      archived: archived ?? this.archived,
    );
  }
}
