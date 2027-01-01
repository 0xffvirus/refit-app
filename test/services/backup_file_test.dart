import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/body_measurement.dart';
import 'package:habit_game/models/recipe.dart';
import 'package:habit_game/models/water_entry.dart';
import 'package:habit_game/providers/recipe_provider.dart';
import 'package:habit_game/services/backup_codec.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/photo_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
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
  final db = DatabaseService();
  late Directory root;
  late Directory photos;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    root = await Directory.systemTemp.createTemp('refit');
    PathProviderPlatform.instance = _Paths(root.path);
    photos = await PhotoStore.directory();

    final week = await db.ensureWeek(DateTime(2026, 9, 27));
    await db.upsertBodyMeasurement(
      BodyMeasurement(
        id: 'm',
        weekId: week.id,
        chest: 0,
        calves: 0,
        waist: 80,
        glutes: 0,
        arm: 0,
        thigh: 0,
        // Saved by an older version, on an app folder that no longer exists.
        frontPhotoPath: '/old/container/Documents/body_photos/front.jpg',
        backPhotoPath: 'missing.jpg',
      ),
    );
    await PhotoStore.resolve(photos, 'front.jpg').writeAsBytes([1, 2, 3]);
  });

  tearDown(() async {
    await DatabaseService.resetForTesting();
    await root.delete(recursive: true);
  });

  test('a backup brings the photos back', () async {
    final file = await db.exportToFile();
    await photos.delete(recursive: true);
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);

    await db.importFromFile(file);

    final m = (await db.fetchAllMeasurements()).single;
    expect(m.waist, 80);
    final photo = PhotoStore.resolve(photos, m.frontPhotoPath!);
    expect(await photo.readAsBytes(), [1, 2, 3]);
    expect(await photos.list().length, 1);
  });

  test('own recipes come back with their photos', () async {
    final picked = File(p.join(root.path, 'picked.jpg'));
    await picked.writeAsBytes([7, 8, 9]);
    final recipes = RecipeProvider();
    final photo = await recipes.addPhoto(picked.path);
    final stray = await recipes.addPhoto(picked.path);
    final recipe = Recipe(
      id: 'r',
      name: 'Jareesh',
      portions: 4,
      ingredients: const [Ingredient(name: 'Wheat', calories: 800)],
      steps: const [RecipeStep('Simmer', minutes: 40)],
      photos: [photo],
      createdAt: DateTime(2027),
    );
    await recipes.save(recipe);
    await recipes.setSaved(recipe, true);

    // Only the photo nothing uses goes, and only recipe photos.
    await recipes.tidy();
    expect(await recipes.photo(stray)!.exists(), isFalse);
    expect(await PhotoStore.resolve(photos, 'front.jpg').exists(), isTrue);

    // Removing keeps the photo, so undo brings all of it back.
    await recipes.remove(recipe);
    expect(recipes.own, isEmpty);
    await recipes.save(recipe);
    expect(await recipes.photo(photo)!.exists(), isTrue);

    final file = await db.exportToFile();
    await photos.delete(recursive: true);
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    await db.importFromFile(file);

    final back = RecipeProvider();
    await back.load();
    expect(back.own.single.toMap(), recipe.toMap());
    expect(back.saved, {'r'});
    expect(await back.photo(photo)!.readAsBytes(), [7, 8, 9]);
  });

  test('older plain JSON backups still import', () async {
    final file = File(p.join(root.path, 'old.json'));
    await file.writeAsString(await db.exportToJson());
    await db.importFromFile(file);
    expect(await db.fetchAllMeasurements(), hasLength(1));
  });

  test('a restore can be taken back, and so can that', () async {
    final old = await db.exportToFile();
    final kept = await old.copy(p.join(root.path, 'kept.zip'));
    await old.delete();
    await db.updateWaterGoal(3100);
    await db.insertWaterEntry(
      WaterEntry(
        id: 'w',
        date: DateTime(2026, 10, 2),
        amountMl: 330,
        createdAt: DateTime(2026, 10, 2, 9),
      ),
    );

    final there = await db.readBackup(kept), here = await db.contents();
    expect(there.madeAt, isNotNull);
    expect(there.days, isEmpty);
    expect(here.days, {'2026-10-02'});
    expect(here.photos, {'front.jpg', 'missing.jpg'});

    await db.replaceWith(kept);
    expect(await db.fetchWaterGoal(), isNot(3100));
    await db.replaceWith(await db.beforeRestore());
    expect(await db.fetchWaterGoal(), 3100);
    await db.replaceWith(await db.beforeRestore());
    expect(await db.fetchWaterGoal(), isNot(3100));

    // A file that is no good leaves the way back as it was.
    final bad = File(p.join(root.path, 'bad.json'));
    await bad.writeAsString('{}');
    await expectLater(
      db.replaceWith(bad),
      throwsA(isA<BackupFormatException>()),
    );
    await db.replaceWith(await db.beforeRestore());
    expect(await db.fetchWaterGoal(), 3100);
    final left = Directory(p.join(root.path, 'docs')).listSync();
    expect(left.whereType<File>(), hasLength(1));
  });

  test('a bad zip changes nothing', () async {
    Future<File> zipOf(Map<String, String> entries) async {
      final file = File(p.join(root.path, 'bad.zip'));
      final zip = ZipFileEncoder()..create(file.path);
      entries.forEach((k, v) => zip.addArchiveFile(ArchiveFile.string(k, v)));
      await zip.close();
      return file;
    }

    for (final entries in [
      {'other.txt': 'x'},
      {'backup.json': '{"version": 1}', 'photos/front.jpg': 'overwritten'},
    ]) {
      await expectLater(
        db.importFromFile(await zipOf(entries)),
        throwsA(isA<BackupFormatException>()),
      );
    }
    expect(await db.fetchAllMeasurements(), hasLength(1));
    expect(await PhotoStore.resolve(photos, 'front.jpg').readAsBytes(), [
      1,
      2,
      3,
    ]);
  });
}
