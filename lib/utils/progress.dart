import 'dart:math';
import 'dates.dart';

double? average(Iterable<double> values) =>
    values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;

/// The average of the days logged between two dates, both included.
double? averageBetween(Map<String, double> byDay, DateTime from, DateTime to) {
  final (first, last) = (dateKey(from), dateKey(to));
  return average([
    for (final MapEntry(:key, :value) in byDay.entries)
      if (key.compareTo(first) >= 0 && key.compareTo(last) <= 0) value,
  ]);
}

const nightsToCompare = 14;

/// How many more hours are slept after active days than after quiet ones, or 0
/// when the difference could easily be chance. Null with fewer than
/// [nightsToCompare] nights that follow a day with steps.
double? sleepAfterActiveDays(
  Map<String, double> steps,
  Map<String, double> sleep,
) {
  final nights = [
    for (final MapEntry(:key, value: hours) in sleep.entries)
      // Sleep is logged on the morning after.
      if (steps[dateKey(addDays(DateTime.parse(key), -1))] case final walked?)
        if (hours > 0) (walked, hours),
  ];
  if (nights.length < nightsToCompare) return null;
  final sorted = [for (final (walked, _) in nights) walked]..sort();
  final middle = sorted[sorted.length ~/ 2];
  final active = [
    for (final (s, h) in nights)
      if (s >= middle) h,
  ];
  final quiet = [
    for (final (s, h) in nights)
      if (s < middle) h,
  ];
  if (quiet.length < 5 || active.length < 5) return 0;

  double spread(List<double> values) {
    final mean = average(values)!;
    return values.fold(0.0, (sum, v) => sum + pow(v - mean, 2)) /
        (values.length - 1) /
        values.length;
  }

  final difference = average(active)! - average(quiet)!;
  final error = sqrt(spread(active) + spread(quiet));
  return difference.abs() >= 0.25 && difference.abs() > 2 * error
      ? difference
      : 0;
}
