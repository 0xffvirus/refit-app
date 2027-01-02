import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_lock_service.dart';
import 'database_service.dart';
import 'fasting_service.dart';
import 'health_service.dart';
import 'live_activity.dart';
import 'notification_service.dart';
import 'parts.dart';
import 'people.dart';
import 'pet_service.dart';
import 'photo_store.dart';
import 'sounds.dart';
import 'usage.dart';
import 'widget_service.dart';

/// What is about the phone and not about the person.
const _kept = {'app_locale', 'us_units'};

/// Takes everything a person put in the app off this phone: the database, the
/// photos, the settings, files made for a backup, what rings and what the
/// widgets show. The app has to start again after it.
Future<void> deleteEverything() async {
  // First, because these can fail: then nothing is deleted yet.
  await Usage.instance.forget();
  await People.instance.leave();
  // It would write what it is reading into the new database.
  await HealthService().stop();
  await DatabaseService().deleteAll();

  await (await PhotoStore.directory()).delete(recursive: true);
  final before = await DatabaseService().beforeRestore();
  if (await before.exists()) await before.delete();
  final temporary = await getTemporaryDirectory();
  for (final file in temporary.listSync().whereType<File>()) {
    // Under its old name too.
    if (RegExp(
      r'^(dibs|refit|habit_game)_backup_.*\.(zip|json)$',
    ).hasMatch(p.basename(file.path))) {
      await file.delete();
    }
  }
  // What the camera and the photo picker left. On a computer this folder is
  // everyone's.
  if (Platform.isIOS || Platform.isAndroid) {
    final left = Platform.isIOS ? Directory.systemTemp : temporary;
    try {
      for (final file in left.listSync()) {
        file.delete(recursive: true).ignore();
      }
    } on FileSystemException catch (e) {
      debugPrint('Temporary files stay: $e');
    }
  }
  PaintingBinding.instance.imageCache.clear();

  final prefs = await SharedPreferences.getInstance();
  for (final key in prefs.getKeys().difference(_kept)) {
    await prefs.remove(key);
  }
  await NotificationService.instance.forget();
  await LiveActivity.instance.end();
  await WidgetService.clear();
  await AppLockService.instance.initialize();
  await PetService.instance.load();
  await Parts.instance.load();
  await Sounds.load();
  await FastingService.instance.load();
}
