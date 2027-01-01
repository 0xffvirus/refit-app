import '../../services/database_service.dart';

/// What was logged on each day, by `YYYY-MM-DD`.
typedef Days = ({
  Map<String, double> weight,
  Map<String, double> calories,
  Map<String, double> water,
  Map<String, double> steps,
});

/// Every weight ever, and the rest between two days.
Future<Days> loadDays(DateTime from, DateTime to) async {
  final db = DatabaseService();
  final [weight, calories, water, steps] = await Future.wait([
    db.fetchDailyValues('weight_entries', 'weight', DateTime(2000), to),
    db.fetchDailyValues('nutrition_entries', 'calories', from, to),
    db.fetchDailyValues('water_entries', 'amount_ml', from, to),
    db.fetchDailyValues('step_entries', 'steps', from, to),
  ]);
  return (weight: weight, calories: calories, water: water, steps: steps);
}
