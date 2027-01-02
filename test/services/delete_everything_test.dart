import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/delete_everything.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:habit_game/services/people.dart';
import 'package:habit_game/services/pet_service.dart';
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Paths extends PathProviderPlatform {
  final String root;
  _Paths(this.root);

  Future<String> _dir(String name) async =>
      (await Directory(p.join(root, name)).create(recursive: true)).path;

  @override
  Future<String?> getApplicationDocumentsPath() => _dir('docs');
  @override
  Future<String?> getTemporaryPath() => _dir('tmp');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing of a person is left, on disk or in memory', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final root = await Directory.systemTemp.createTemp('dibs_delete');
    addTearDown(() => root.delete(recursive: true));
    PathProviderPlatform.instance = _Paths(root.path);
    SharedPreferences.setMockInitialValues({
      'app_locale': 'ar',
      'us_units': true,
      'pet_name': 'Lulu',
      'fasting_ramadan': true,
      'health_sync_enabled': true,
      'last_backup': '2027-01-01',
    });
    final file = p.join(root.path, 'dibs.db');
    await DatabaseService.resetForTesting(path: file);
    addTearDown(DatabaseService.resetForTesting);
    await PetService.instance.load();
    await FastingService.instance.load();
    await HabitProvider().addHabit('Reading');
    final water = WaterProvider();
    await water.initialize();
    await water.addWater(600);
    await DatabaseService().exportToFile();
    for (final name in [
      'docs/body_photos/me.jpg',
      'docs/before_restore.zip',
      'tmp/refit_backup_old.zip',
      'tmp/someone_elses.txt',
    ]) {
      await (await File(
        p.join(root.path, name),
      ).create(recursive: true)).writeAsString('Lulu');
    }

    await deleteEverything();

    final left = [
      for (final f in root.listSync(recursive: true).whereType<File>())
        p.relative(f.path, from: root.path),
    ];
    // The database is made again, empty, when the settings are read.
    expect(left.where((f) => !f.startsWith('dibs.db')), [
      'tmp/someone_elses.txt',
    ]);
    expect(await DatabaseService().fetchAllHabits(), isEmpty);
    expect((await DatabaseService().fetchUserProfile()).onboardingSeen, false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'app_locale', 'us_units'});
    expect(PetService.instance.nameIn(arabic: false), isNot('Lulu'));
    expect(FastingService.instance.ramadan, false);
  });

  test('nothing is deleted when the server cannot be told', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({
      'people_key': 'k',
      'usage_allowed': true,
      'usage_key': 'u',
    });
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    addTearDown(DatabaseService.resetForTesting);
    addTearDown(() => People.instance = People());
    await HabitProvider().addHabit('Reading');
    People.instance = People(
      endpoint: 'https://x',
      client: MockClient((_) async => throw const SocketException('offline')),
    );

    await expectLater(deleteEverything(), throwsA(isA<PeopleException>()));
    expect(await DatabaseService().fetchAllHabits(), hasLength(1));
    expect(await People.instance.hasAccount, true);
  });
}
