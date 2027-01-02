# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Bilingual (Arabic RTL / English LTR) habit tracking, fitness, and water app built with Flutter. Dark theme only, neon-green accent (#CDFF00). The app has four tabs: Today, Fitness, Progress and More (settings, calculators, backup). Read `docs/design.md` before changing any screen.

## Commands

```bash
flutter run                    # Run on connected device/emulator
flutter build apk              # Build Android APK (needs release signing, see README)
flutter build ios              # Build iOS
flutter analyze                # Run static analysis (uses flutter_lints)
flutter test                   # Run all tests
flutter test test/services/backup_codec_test.dart  # Run a single test file
(cd supabase/functions/refit-ai && deno check index.ts && deno test)  # AI server
```

## Architecture

**State management:** Provider (`ChangeNotifierProvider`) — global providers registered in `main.dart`:
- `HabitProvider` — habits, habit entries, daily logs (mood/sleep), streaks, month navigation
- `FitnessProvider` — fitness weeks, nutrition, weight, steps, weekly assessments, body measurements, macro targets, step goal, health sync
- `WaterProvider` — daily water entries and goal; follows "today" across midnight/resume
- `FoodProvider` — food diary of the open day; day totals are kept in `nutrition_entries`
- `WorkoutProvider` — workouts, sets, records
- `FastingService.instance` — fasting mode, times and days to make up
- `PlusService.instance` — RevenueCat; does nothing without `--dart-define` keys
- `LocaleProvider` — Arabic/English and text direction

Async loads that can race (month/week/date switching) use `RequestSequencer` (`lib/utils/request_sequencer.dart`) so stale results are dropped.

**Data layer:** Single `DatabaseService` singleton using sqflite. Entity tables use UUID primary keys; singleton tables (`macro_targets`, `water_goal`, `step_goal`, `user_profile`) use a fixed `id = 1` row and are written via upsert. Database is at schema version 8 — bump `_databaseVersion` and add an `_onUpgrade` step for schema changes. Models use `toMap()`/`fromMap()` for serialization.

**Backup/restore:** Export is a zip (`backup.json` + `photos/`); import also accepts the older plain JSON. `lib/services/backup_codec.dart` is the source of truth for backed-up tables, column types, and singleton defaults; it validates a backup fully (version, tables, columns, types, references) before `importFromJson` replaces data in a single transaction. Keep it in sync with the schema when adding tables or columns.

**Key tables:** `habits`, `habit_entries`, `food_entries`, `workouts`, `workout_sets`, `daily_logs`, `fitness_weeks`, `nutrition_entries`, `weight_entries`, `weekly_assessments`, `body_measurements`, `macro_targets`, `water_goal`, `water_entries`, `step_entries`, `step_goal`, `user_profile`

**UI:** Direction set via a `Directionality` wrapper in `MaterialApp.builder`, driven by `LocaleProvider`. `MainShell` uses `IndexedStack` for tab persistence. Theme defined in `utils/app_theme.dart` with `AppColors` constants and `AppTheme.dark`.

**Fitness tracking** is organized around weekly cycles (`FitnessWeek` with start/end dates). Each week can have daily nutrition, weight, and step entries, a weekly assessment, and body measurements with optional photos.

**Progress photos** live in `<documents>/body_photos`; the database stores file names only. Always go through `PhotoStore`.

**Health sync** never overwrites entries typed by hand: `nutrition_entries` and `weight_entries` have a `from_health` flag, and sleep sync leaves mood alone.

**Refit Plus:** `lib/screens/plus`, `lib/services/plus_service.dart`, `lib/services/refit_ai.dart` and the server in `supabase/`. Setup is in the README. Only features with a running cost may be paid; never move a free feature behind it. Nothing is sent before `agreedToSend`. The app is not trusted: the server checks the entitlement and the quota.

**App lock:** `AppLockGate` wraps the whole app in `MaterialApp.builder`; `AppLockService` holds the setting.

**Health sync** (`HealthService`) is iOS-only (Apple HealthKit). Android Health Connect is not implemented; `HealthService.isSupported` is false there and the UI hides the toggle.

## Conventions

- User-facing strings live in `lib/l10n/app_localizations.dart` with Arabic and English variants (`_t(ar, en)`).
- Parse typed numbers with `parseNumber`/`parseWholeNumber` (`lib/utils/number_input.dart`), never `double.tryParse`: people type Arabic digits. Show an error for bad input, never save 0.
- Show numbers with `formatNumber`, and `signed` when they carry a sign (it keeps the sign in place in Arabic). Western digits everywhere.
- Use `dateKey`, `addDays` and `sundayOf` (`lib/utils/dates.dart`), not `Duration(days:)`: days are not always 24 hours.
- Build screens from `lib/widgets/ui.dart` (`Panel`, `ItemRow`, `Choice`, `BigNumber`…).
- Dates stored as ISO 8601 strings (`YYYY-MM-DD`) in the database.
- Database upserts use `ConflictAlgorithm.replace`.
- Models are immutable with `copyWith` methods.
