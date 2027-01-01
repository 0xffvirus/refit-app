import 'package:flutter/material.dart';

/// Icons a habit can have. The keys are stored in the database, so they must
/// never change.
const habitIcons = <String, IconData>{
  'check': Icons.check_circle_outline,
  'gym': Icons.fitness_center_outlined,
  'walk': Icons.directions_walk_outlined,
  'run': Icons.directions_run_outlined,
  'bike': Icons.directions_bike_outlined,
  'swim': Icons.pool_outlined,
  'stretch': Icons.self_improvement_outlined,
  'book': Icons.menu_book_outlined,
  'quran': Icons.auto_stories_outlined,
  'mosque': Icons.mosque_outlined,
  'heart': Icons.volunteer_activism_outlined,
  'calm': Icons.spa_outlined,
  'sleep': Icons.bedtime_outlined,
  'sun': Icons.wb_sunny_outlined,
  'water': Icons.water_drop_outlined,
  'food': Icons.restaurant_outlined,
  'nosugar': Icons.no_food_outlined,
  'nosmoke': Icons.smoke_free_outlined,
  'pill': Icons.medication_outlined,
  'study': Icons.school_outlined,
  'write': Icons.edit_note_outlined,
  'code': Icons.code_outlined,
  'music': Icons.music_note_outlined,
  'money': Icons.savings_outlined,
  'home': Icons.cleaning_services_outlined,
  'family': Icons.groups_outlined,
  'phone': Icons.phonelink_erase_outlined,
  'plant': Icons.local_florist_outlined,
};

IconData habitIcon(String key) => habitIcons[key] ?? habitIcons['check']!;

/// Colours a habit's icon can have; index 0 is the default. Stored by index.
const habitColors = [
  Color(0xFFA7A9A4),
  Color(0xFF6BAFD6),
  Color(0xFF4CC38A),
  Color(0xFFE0A93B),
  Color(0xFFE58B6B),
  Color(0xFFD98BB0),
  Color(0xFFA99BE0),
];

Color habitColor(int index) =>
    habitColors[index >= 0 && index < habitColors.length ? index : 0];

final _prayer = RegExp(
  r'قر[آا]ن|(^|\s|ال)صلا|صلّ|تراويح|[أا]ذكار|تهجد|قيام الليل|quran|\bpray|'
  r'\bsalah|taraweeh|dhikr|athkar',
  caseSensitive: false,
);

/// Quran and prayer have their own places, and the pet stays away from them.
bool isPrayer(String icon, String name) =>
    icon == 'quran' || icon == 'mosque' || _prayer.hasMatch(name);

/// The drawn object of a habit.
String habitArt(String icon, String name) => switch (icon) {
  'mosque' => 'mosque',
  _ when isPrayer(icon, name) => 'stand',
  'gym' => 'dumbbell',
  'walk' || 'run' => 'shoes',
  'bike' => 'bicycle',
  'book' => 'bookOpen',
  'study' => 'book',
  'write' => 'pen',
  'sleep' => 'bed',
  'sun' => 'sun',
  'water' || 'swim' => 'glass',
  'food' => 'kabsa',
  'nosugar' => 'cup',
  'pill' => 'pills',
  'money' => 'coinjar',
  'phone' => 'phone',
  'family' => 'letter',
  'home' => 'key',
  'code' || 'check' || '' => 'clipboard',
  _ => 'plant',
};
