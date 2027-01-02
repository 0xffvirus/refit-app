import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/body_measurement.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/utils/dates.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final today = addDays(DateTime.now(), 0);
  late FitnessProvider fitness;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
  });
  setUp(() async {
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    fitness = FitnessProvider();
  });
  tearDown(() => DatabaseService.resetForTesting());

  test('undo brings back what a day had before', () async {
    final first = await fitness.logWeight(today, 80.5);
    final second = await fitness.logWeight(today, 79);
    expect(fitness.latestWeight!.weight, 79);
    await second();
    expect(fitness.latestWeight!.weight, 80.5);
    final removed = await fitness.removeWeight(today);
    expect(fitness.latestWeight, isNull);
    await removed();
    expect(fitness.latestWeight!.weight, 80.5);
    await first();
    expect(fitness.latestWeight, isNull);

    final steps = await fitness.logSteps(today, 4000);
    expect(fitness.todaySteps, 4000);
    await steps();
    expect(fitness.todaySteps, 0);
  });

  test('goals are kept and can be taken back', () async {
    final set = await fitness.setWeightGoal(78);
    final none = await fitness.setWeightGoal(null);
    expect(fitness.weightGoal, isNull);
    await none();
    final again = FitnessProvider();
    await again.initialize();
    expect(again.weightGoal, 78);
    await set();
    expect(fitness.weightGoal, isNull);

    final was = fitness.stepGoal;
    final undo = await fitness.updateStepGoal(7500);
    expect(fitness.stepGoal, 7500);
    await undo();
    expect(fitness.stepGoal, was);
  });

  test('the answers of a week are changed, not added', () async {
    Future<void> save(String fatigue) => fitness.saveAssessment(
      today,
      sleep: true,
      calories: false,
      fluids: false,
      steps: true,
      progress: 'slight',
      fatigue: fatigue,
    );
    await save('low');
    final id = (await fitness.assessmentOf(today))!.id;
    await save('high');
    final answers = (await fitness.assessmentOf(today))!;
    expect((answers.id, answers.fatigue), (id, 'high'));
    expect(await fitness.assessmentOf(addDays(today, -7)), isNull);
  });

  test('tidying only deletes progress photos nobody has', () async {
    final docs = await Directory.systemTemp.createTemp('refit_photos');
    addTearDown(() => docs.delete(recursive: true));
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => docs.path,
    );
    final folder = Directory('${docs.path}/body_photos')..createSync();
    for (final name in [
      'w_front_1.jpg', 'w_front_2.jpg', 'w_back.jpg', //
      'recipe_1_front.jpg', 'other.jpg',
    ]) {
      File('${folder.path}/$name').writeAsStringSync('x');
    }
    final body = await fitness.bodyOf(today);
    await fitness.saveBody(
      BodyMeasurement.fromMap({
        ...body.toMap(),
        'front_photo_path': '/an/old/place/w_front_2.jpg',
      }),
    );
    await fitness.tidyPhotos();
    expect([
      for (final f in folder.listSync()) f.uri.pathSegments.last,
    ], unorderedEquals(['w_front_2.jpg', 'recipe_1_front.jpg', 'other.jpg']));
  });
}
