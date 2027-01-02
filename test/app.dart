import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/l10n/app_localizations.dart';
import 'package:habit_game/pet/pet.dart';
import 'package:habit_game/pet/pet_view.dart';
import 'package:habit_game/providers/fitness_provider.dart';
import 'package:habit_game/providers/food_provider.dart';
import 'package:habit_game/providers/habit_provider.dart';
import 'package:habit_game/providers/locale_provider.dart';
import 'package:habit_game/providers/recipe_provider.dart';
import 'package:habit_game/providers/water_provider.dart';
import 'package:habit_game/providers/workout_provider.dart';
import 'package:habit_game/services/fasting_service.dart';
import 'package:habit_game/services/parts.dart';
import 'package:habit_game/services/pet_service.dart';
import 'package:habit_game/services/plus_service.dart';
import 'package:habit_game/utils/app_theme.dart';
import 'package:provider/provider.dart';

/// [home] with the providers, theme and strings of the real app.
Widget refit(Widget home, {String language = 'en'}) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => HabitProvider()),
    ChangeNotifierProvider(create: (_) => FitnessProvider()),
    ChangeNotifierProvider(create: (_) => WaterProvider()),
    ChangeNotifierProvider(create: (_) => FoodProvider()),
    ChangeNotifierProvider(create: (_) => RecipeProvider()),
    ChangeNotifierProvider(create: (_) => WorkoutProvider()),
    ChangeNotifierProvider(create: (_) => LocaleProvider(Locale(language))),
    ChangeNotifierProvider.value(value: FastingService.instance),
    ChangeNotifierProvider.value(value: PetService.instance),
    ChangeNotifierProvider.value(value: Parts.instance),
    ChangeNotifierProvider.value(value: PlusService.instance),
  ],
  // Like the real app, it is built again when the units change.
  child: Consumer<LocaleProvider>(
    builder: (_, _, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(language),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.dark(isArabic: language == 'ar'),
      home: home,
    ),
  ),
);

/// Lets the database answer, which fake time alone does not.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 35)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// How far he moves [joint] within [time].
Future<double> most(WidgetTester tester, Joint joint, Duration time) async {
  var most = double.negativeInfinity;
  for (var at = Duration.zero; at < time; at += _frame) {
    await tester.pump(_frame);
    for (final view in tester.widgetList<PetView>(find.byType(PetView))) {
      most = max(most, view.pet[joint]);
    }
  }
  return most;
}

const _frame = Duration(milliseconds: 16);
