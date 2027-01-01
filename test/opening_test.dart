import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/art/brand.dart';
import 'package:habit_game/main.dart';
import 'package:habit_game/screens/onboarding/onboarding_screen.dart';
import 'package:habit_game/screens/opening.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
  });

  testWidgets('the symbol wakes up, and then the app is there', (tester) async {
    await tester.pumpWidget(const HabitGameApp(initialLocale: Locale('ar')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(Opening), findsOneWidget);
    expect(tester.widget<Wordmark>(find.byType(Wordmark)).arabic, isTrue);
    for (var i = 0; i < 3; i++) {
      await settle(tester);
    }
    expect(find.byType(Opening), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion goes straight into the app', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const HabitGameApp(initialLocale: Locale('en')));
    expect(find.byType(Opening), findsNothing);
    await settle(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
