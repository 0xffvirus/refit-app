import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/body_measurement.dart';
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

    final week = await db.createFitnessWeek(DateTime(2026, 9, 27));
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

  test('older plain JSON backups still import', () async {
    final file = File(p.join(root.path, 'old.json'));
    await file.writeAsString(await db.exportToJson());
    await db.importFromFile(file);
    expect(await db.fetchAllMeasurements(), hasLength(1));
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
    expect(
      await PhotoStore.resolve(photos, 'front.jpg').readAsBytes(),
      [1, 2, 3],
    );
  });
}
