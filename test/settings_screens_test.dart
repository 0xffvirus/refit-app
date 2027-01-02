import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/user_profile.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/main.dart';
import 'package:habit_game/screens/onboarding/onboarding_screen.dart';
import 'package:habit_game/screens/settings/backup_screen.dart';
import 'package:habit_game/screens/settings/calculators.dart';
import 'package:habit_game/screens/settings/pet_screen.dart';
import 'package:habit_game/screens/settings/profile_screen.dart';
import 'package:habit_game/screens/settings/reminders_screen.dart';
import 'package:habit_game/screens/settings/settings_screen.dart';
import 'package:habit_game/screens/settings/settings_sheets.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:habit_game/services/notification_service.dart';
import 'package:habit_game/services/pet_service.dart';
import 'package:habit_game/widgets/ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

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

class _Picker extends FilePicker {
  final String path;
  _Picker(this.path);

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async =>
      FilePickerResult([PlatformFile(name: 'x.zip', size: 1, path: path)]);
}

void main() {
  late Directory root;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final font = FontLoader('Zain');
    for (final weight in ['Regular', 'Bold', 'ExtraBold']) {
      final bytes = File('assets/fonts/Zain-$weight.ttf').readAsBytesSync();
      font.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await font.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    root = Directory.systemTemp.createTempSync('refit_settings');
    PathProviderPlatform.instance = _Paths(root.path);
    FastingService.instance
      ..days = {}
      ..ramadan = false
      ..weekdays = 0
      ..warnBefore = null;
    await PetService.instance.load();
  });

  tearDown(() {
    FastingService.instance.ramadan = false;
    root.deleteSync(recursive: true);
  });

  /// Puts [screen] over an empty one, after [seed] has filled the app.
  Future<BuildContext> show(
    WidgetTester tester,
    Widget screen, {
    Future<void> Function(BuildContext)? seed,
    String language = 'en',
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(refit(const Scaffold(), language: language));
    await tester.pump();
    final context = tester.element(find.byType(Scaffold));
    await tester.runAsync(() async => seed?.call(context));
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
    return context;
  }

  Future<void> press(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await settle(tester);
    await tester.tap(what);
    await settle(tester);
  }

  test('the version on the about sheet is the one in the pubspec', () {
    final line = File(
      'pubspec.yaml',
    ).readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    final [version, build] = line.split(' ').last.split('+');
    expect(version, appVersion);
    // The widget takes its version from here, and Apple wants it to match.
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    for (final (name, value) in [
      ('MARKETING_VERSION', version),
      ('CURRENT_PROJECT_VERSION', build),
    ]) {
      final found = RegExp('$name = (.*);').allMatches(project);
      expect({for (final m in found) m[1]}, {value}, reason: name);
    }
  });

  test('the privacy policy has the address of the app', () {
    expect(
      File('privacy_policy.md').readAsStringSync(),
      contains('mailto:$contactEmail'),
    );
  });

  // First, because what waits in the notification queue belongs to the clock
  // of the test that put it there, and deleting waits for that queue.
  testWidgets('deleting everything is asked twice and starts again', (
    tester,
  ) async {
    Future<int> habits() async => (await tester.runAsync(
      () async => (await DatabaseService().fetchAllHabits()).length,
    ))!;
    await show(
      tester,
      const SettingsScreen(),
      seed: (c) => c.read<HabitProvider>().addHabit('Reading'),
    );
    await press(tester, find.text('Delete everything'));
    final button = find.widgetWithText(BigButton, 'Delete everything');
    final place = tester.getCenter(button);
    await tester.tap(button);
    await settle(tester);
    // A second tap in the same spot takes it back.
    await tester.tapAt(place);
    await settle(tester);
    expect(find.text('Yes, delete it all'), findsNothing);
    expect(await habits(), 1);

    await press(tester, find.text('Delete everything'));
    await tester.tap(button);
    await settle(tester);
    await tester.tap(find.text('Yes, delete it all'));
    // It waits for the disk again and again.
    for (var i = 0; i < 20; i++) {
      if (find.byType(HabitGameApp).evaluate().isNotEmpty) break;
      await settle(tester);
    }
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(HabitGameApp), findsOneWidget);
    expect(await habits(), 0);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('every setting opens', (tester) async {
    await show(tester, const SettingsScreen());
    for (final (row, screen) in [
      ('Dibs', PetScreen),
      ('Reminders', RemindersScreen),
      ('You', ProfileScreen),
      ('Backup', BackupScreen),
      ('Calculators', CalculatorsScreen),
    ]) {
      await press(tester, find.text(row));
      expect(find.byType(screen), findsOneWidget, reason: row);
      Navigator.pop(tester.element(find.byType(screen)));
      await settle(tester);
    }
    for (final (row, inside) in [
      ('Language', 'Hello'),
      ('Units', 'Pounds, feet'),
      ('App lock', 'Or your phone’s passcode'),
      ('About', appVersion),
    ]) {
      await press(tester, find.text(row));
      expect(find.text(inside), findsOneWidget, reason: row);
      Navigator.pop(tester.element(find.text(inside)));
      await settle(tester);
    }
  });

  testWidgets('settings fit a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final language in ['en', 'ar']) {
      for (final screen in const [
        SettingsScreen(),
        PetScreen(),
        RemindersScreen(),
        BackupScreen(),
        ProfileScreen(),
        CalculatorsScreen(),
        CalcScreen(Calc.calories),
        OnboardingScreen(),
      ]) {
        await show(
          tester,
          screen,
          language: language,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull, reason: '$screen $language');
      }
    }
  });

  testWidgets('he can be renamed, and a screen reader finds the button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(tester, const PetScreen());
    await press(tester, find.bySemanticsLabel('Change the name'));
    await tester.enterText(find.byType(TextField), 'Tamr');
    await settle(tester);
    await press(tester, find.text('Use this'));
    expect(find.text('Tamr'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a reminder goes away and comes back with Undo', (tester) async {
    final context = await show(
      tester,
      const RemindersScreen(),
      seed: (context) async {
        final habits = context.read<HabitProvider>();
        await habits.addHabit('Reading', icon: 'book');
        await habits.saveHabit(
          habits.habits.single.copyWith(reminderMinutes: () => 18 * 60),
        );
      },
    );
    int? at() => context.read<HabitProvider>().habits.single.reminderMinutes;
    expect(find.text('18:00'), findsOneWidget);

    await press(tester, find.text('Reading'));
    await press(tester, find.text('Remove'));
    expect(at(), isNull);
    expect(find.text('18:00'), findsNothing);

    await press(tester, find.text('Undo'));
    expect(at(), 18 * 60);
  });

  testWidgets('the night is pulled up for quiet', (tester) async {
    await show(tester, const RemindersScreen());
    expect(NotificationService.instance.quiet, isNull);
    await tester.drag(
      find.text('Pull the night up for some quiet'),
      const Offset(0, -100),
    );
    await settle(tester);
    final quiet = NotificationService.instance.quiet;
    expect(quiet, isNotNull);
    expect(quiet!.from % 15, 0);
    expect(find.textContaining('Quiet from'), findsOneWidget);
  });

  testWidgets('a calculator sets the goal, and Undo takes it back', (
    tester,
  ) async {
    final context = await show(
      tester,
      const CalcScreen(Calc.water),
      seed: (_) => DatabaseService().updateUserProfile(
        UserProfile(weightKg: 82, onboardingSeen: true),
      ),
    );
    final water = context.read<WaterProvider>();
    final was = water.dailyGoalMl;
    await press(tester, find.text('Make it my goal'));
    expect(water.dailyGoalMl, 2700);
    await press(tester, find.text('Undo'));
    expect(water.dailyGoalMl, was);
  });

  testWidgets('a backup replaces what is here, and Undo brings it back', (
    tester,
  ) async {
    late File file;
    final context = await show(
      tester,
      const BackupScreen(),
      seed: (context) async {
        final water = context.read<WaterProvider>();
        await water.addWater(200);
        file = await DatabaseService().exportToFile();
        await water.addWater(300);
      },
    );
    final water = context.read<WaterProvider>();
    FilePicker.platform = _Picker(file.path);

    await press(tester, find.text('Bring one back'));
    expect(find.text('In the file'), findsOneWidget);
    await press(tester, find.text('Keep what I have'));
    expect(water.totalMl, 500);

    await press(tester, find.text('Bring one back'));
    await press(tester, find.text('Replace with the file'));
    // Everything in the app is read again, one answer at a time.
    Future<void> done() async {
      for (var i = 0; i < 9; i++) {
        if (find.text('One moment…').evaluate().isEmpty) return;
        await settle(tester);
      }
      fail('It never ended');
    }

    await done();
    expect(water.totalMl, 200);

    await press(tester, find.text('Undo'));
    await done();
    expect(water.totalMl, 500);
  });

  testWidgets('the first run keeps the name, the goal and the first glass', (
    tester,
  ) async {
    final context = await show(tester, const OnboardingScreen());
    await press(tester, find.text('English'));
    await press(tester, find.text('Food'));
    await press(tester, find.text('Next'));
    await press(tester, find.text('That’s my goal'));
    await tester.enterText(find.byType(TextField), 'Tamr');
    await press(tester, find.text('That’s it'));
    await press(tester, find.text('Good'));
    await press(tester, find.textContaining('200'));
    await settle(tester);
    await press(tester, find.text('Open my day'));
    expect(find.byType(MainShell), findsOneWidget);

    expect(PetService.instance.nameIn(arabic: false), 'Tamr');
    expect(context.read<WaterProvider>().totalMl, 200);
    expect(context.read<FitnessProvider>().macroTargets['calories'], 2200);
    final profile = await tester.runAsync(DatabaseService().fetchUserProfile);
    expect(profile!.onboardingSeen, isTrue);
  });

  testWidgets('the first run can be skipped', (tester) async {
    final context = await show(tester, const OnboardingScreen());
    await press(tester, find.text('English'));
    await press(tester, find.text('Skip'));
    expect(find.byType(MainShell), findsOneWidget);
    expect(context.read<WaterProvider>().totalMl, 0);
    final profile = await tester.runAsync(DatabaseService().fetchUserProfile);
    expect(profile!.onboardingSeen, isTrue);
  });
}
