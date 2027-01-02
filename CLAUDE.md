# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Bilingual (Arabic RTL / English LTR) habit tracking, fitness, and water app built with Flutter. Flat colour worlds (water, food, move, calm, done, wine) on a dark base, and a pet, Dibs the jerboa. The app has up to four tabs, Today, Food, Workout and Progress, and a + at the end of them that logs anything. People choose which parts they see. Settings opens from Today, Progress and the day sheet. Read `docs/design.md` before changing any screen.

## Commands

```bash
flutter run                    # Run on connected device/emulator
flutter build apk              # Build Android APK (needs release signing, see README)
flutter build ios              # Build iOS
flutter analyze                # Run static analysis (uses flutter_lints)
flutter test                   # Run all tests
flutter test test/services/backup_codec_test.dart  # Run a single test file
(cd supabase/functions/refit-ai && deno check index.ts && deno test)  # AI server
(cd supabase/functions/dibs-people && deno check index.ts && deno test)  # Coach and shared recipes
```

## Architecture

**State management:** Provider (`ChangeNotifierProvider`) — global providers registered in `main.dart`:
- `HabitProvider` — habits, habit entries, daily logs (mood/sleep), streaks
- `FitnessProvider` — weight and its goal, steps and their goal, macro targets, body measurements, weekly assessments, health sync. Logging gives back an `Undo`
- `WaterProvider` — daily water entries and goal; follows "today" across midnight/resume
- `FoodProvider` — food diary of the open day; day totals are kept in `nutrition_entries`
- `RecipeProvider` — own recipes with photos, saved recipes, the unfinished draft
- `WorkoutProvider` — workouts, sets, records, the programs, rest and pause
- `FastingService.instance` — fasting mode, times and days to make up
- `PlusService.instance` — RevenueCat; does nothing without `--dart-define` keys
- `Parts.instance` — which parts of the app are shown
- `PetService.instance` — how much of the pet shows: full, small or off
- `People.instance` — coach and shared recipes (not in the tree: listen with `WithPeople`); does nothing without `PEOPLE_ENDPOINT`; the recipes also need `SHARED_RECIPES`
- `LocaleProvider` — Arabic/English and text direction, and pounds and feet

Async loads that can race (month/week/date switching) use `RequestSequencer` (`lib/utils/request_sequencer.dart`) so stale results are dropped.

**Data layer:** Single `DatabaseService` singleton using sqflite. Entity tables use UUID primary keys; singleton tables (`macro_targets`, `water_goal`, `step_goal`, `user_profile`) use a fixed `id = 1` row and are written via upsert. Database is at schema version 14 — bump `_databaseVersion` and add an `_onUpgrade` step for schema changes. Models use `toMap()`/`fromMap()` for serialization.

**Backup/restore:** Export is a zip (`backup.json` + `photos/`); import also accepts the older plain JSON. `lib/services/backup_codec.dart` is the source of truth for backed-up tables, column types, and singleton defaults; it validates a backup fully (version, tables, columns, types, references) before `importFromJson` replaces data in a single transaction. Keep it in sync with the schema when adding tables or columns.

**Key tables:** `habits`, `habit_entries`, `food_entries`, `workouts`, `workout_sets`, `program`, `other_programs`, `daily_logs`, `fitness_weeks`, `nutrition_entries`, `weight_entries`, `weekly_assessments`, `body_measurements`, `macro_targets`, `water_goal`, `water_entries`, `step_entries`, `step_goal`, `user_profile`, `recipes`, `saved_recipes`, `health_workouts`

**UI:** Direction set via a `Directionality` wrapper in `MaterialApp.builder`, driven by `LocaleProvider`. `MainShell` uses `IndexedStack` for tab persistence, with `Dock` (`lib/widgets/dock.dart`) over it: leave `Dock.spaceOf(context)` free at the bottom of a tab. Theme defined in `utils/app_theme.dart` with `AppColors` constants and `AppTheme.dark`; a coloured screen or sheet is wrapped in `InWorld` (`utils/world.dart`) and takes its colours from `World.of(context)`.

**Parts** (`lib/services/parts.dart`, `parts_screen.dart`, `PartTiles`): what is off is left out of Home, the tabs, the +, Progress, Settings and the reminders, and nothing of it is deleted. Only the hidden names are stored, so a new part is seen by everybody, and somebody who never chose sees everything. Names are stored: add, never rename. Anything new asks `Parts.instance.shows`. Fasting that is hidden is off for the whole app, and the coach can't be hidden while days are shared. Tab numbers stay the same when tabs are hidden.

**Home** (`lib/screens/today`): `planDay` in `ask.dart` decides what to ask and when, without any Flutter in it. Cards, resting screen and day sheet only show its plan. The workout of the day is a question too, and somebody who picked Workout in the first run is asked to make a week. The bars on top are the first three of the shown parts.

**The day is done** (`party_screen.dart`): Home opens it once a day, when `isDayDone` turns true and Home is what is looked at. The cards are what was really done; prayer is never one of his, and it closes when the day is undone.

**His place** (`lib/screens/place`): `burrow.dart` has the rooms, the tunnel and their painting in a scene of 390 × 844, and `place_screen.dart` the camera and what each room says. Rooms count every day ever done, never a streak, so nothing is ever taken away. He never enters the prayer room, which is only there with a habit of prayer.

**Habits** (`lib/screens/habit_tracker`): `habit_grid_screen.dart` is the day as bands that are filled, and the month; `habit_screen.dart` is one habit and its past days; `habit_editor_screen.dart` asks one question per page for a new habit, and opens on its last page to change one. Log through `logHabit`, which gives the message with Undo. Icon and colour keys are stored in the database: add to `lib/utils/habit_icons.dart`, never rename. A habit's time is only its reminder.

**Recipes** (`lib/screens/recipes`): the ones that come with the app are in `lib/utils/recipes.dart`, and their numbers are added up from `lib/utils/pantry.dart`, never typed. They are always drawn; only a person's own recipe shows photos, and only their own photos. Recipes stay on the phone, until one is shared.

**Workout** (`lib/screens/workout`): start or carry on a workout only through `openWorkout`. `nextSet` in `lib/models/program.dart` decides what comes next. `LiveScreen` shows one set; leaving it with no sets throws the workout away, and the last planned set finishes it. `lib/figure` draws the athlete: one pose function per exercise in `lifts.dart` and its parts (`lifts_legs`, `lifts_push`, `lifts_pull`, `lifts_core`), driven by a 0–1 position, so a finger can move it. Every exercise in `lib/utils/exercises.dart` (and `exercises_more.dart`) has a lift, three cues and both names; a test checks it, and `flutter test tool/lifts.dart --dart-define=ONLY=squat` draws them into `build/lifts` to look at. Exercise keys are stored in the database: add, never rename. Cardio is `Load.minutes`: shown in minutes, stored as seconds in `reps`. `share_screen.dart` makes the picture of a finished workout; its choices are `CardLook` (`lib/models/card_look.dart`), whose names are stored too. Hiding the weight has to hide it everywhere on the card.

**Programs** (`programs_screen.dart`, `import_program_screen.dart`): the one in use is the row in `program`, the others are in `other_programs`. Two are free, one from a coach comes on top. Go through `addProgram`, `useProgram` and `removeProgram`, which give an `Undo`, so a new program never replaces an old one. `DayKind` is any name now: the ones in `DayKind.values` are stored and have words in both languages (never rename), and a day from elsewhere keeps its own; make one with `AppLocalizations.dayNamed`. `programOfWorkouts` (`program_import.dart`) builds a program out of the workouts Hevy and Lyfta export, because neither exports programs, and `exerciseNamed` (`exercise_names.dart`) finds our exercise for another app's name, or none rather than a wrong one. A picture goes to `refit-ai` as `program`. Sending one is `People.giveProgram`: a code for 90 days, with a key of its own (`programs_key`), and never weights or a name.

**Progress** (`lib/screens/progress`): `progress_screen.dart` turns between four stories at most (lifts, weight, habits, steps, and water or food when there is room), each a `Story` with its words, drawing and buttons. `hill.dart` draws weight, `week_columns.dart` seven days. Weight is always logged through `logWeight` in `weight_sheet.dart`. `week_screen.dart` has averages and the weekly answers, `letter_screen.dart` the AI's letter about them, `body_screen.dart` measures and photos. Say that a number went up or down, never that it is good or bad.

**The plan** (`plan_screen.dart`, `lib/utils/steer.dart`): `steer` works out what a body uses from four weeks of food and weight, and moves the calorie goal by 150 at most, once a week, only after a yes. Never under 1,200, never for under 18, and never helps somebody light to lose. `nextLift` in `program.dart` says what to lift next.

**Fasting** (`lib/screens/fasting`): `sky.dart` draws the day from fajr to fajr, and a finger moves it. `FastingService` works out which days are fasted (Ramadan by the calculated lunar month plus `moonShift`, weekdays, the white days, never Eid) and keeps only the days that are not as planned in the database. Change its settings through `change`. After a change call `followFasting`, because water and food follow the fasting day.

**Sleep and mood** (`mood_sleep_screen.dart`): a night is `bed` and `wake` in minutes from midnight of the day it ends on, so `bed` is often negative. Older nights only have `sleepHours`. Log a mood through `logMood`; its faces are in `lib/art/mood_faces.dart`.

**Pet and drawings:** `lib/pet` and `lib/art` are painted from paths, with no image files. Add objects to `lib/art/drawings.dart`. The pet is never sad, never asks for anything for himself, and never appears with Quran or prayer (`isPrayer`).

**His looks** (`look_screen.dart`): `Outfit` and `Den` in `pet_service.dart`, painted in `pet_painter.dart` and `burrow.dart`; the prayer room never changes. Their names are stored: add, never rename. App icons are `AppIconStyle` in `brand.dart`, drawn by `tool/brand.dart`, and need an `AppIcon*.appiconset` and its name in the Xcode project.

**Fitness tracking** is organized around weekly cycles (`FitnessWeek` with start/end dates). Each week can have daily nutrition, weight, and step entries, a weekly assessment, and body measurements with optional photos.

**Progress and recipe photos** live in `<documents>/body_photos`; the database stores file names only. Always go through `PhotoStore`. A removed photo stays on disk until the app starts again, so that Undo works.

**Health sync** never overwrites entries typed by hand: `nutrition_entries` and `weight_entries` have a `from_health` flag, and so has `daily_logs`: sleep sync leaves mood, and a night set by hand, alone.

**Dibs Plus:** `lib/screens/plus`, `lib/services/plus_service.dart`, `lib/services/refit_ai.dart` and the server in `supabase/`. Setup is in the README. What is paid is in the README table (decided 2027-01-02): ask `PlusService.locked`, open it with `needsPlus`, and show it with `PlusRow` or `PlusMark` (`plus_lock.dart`). Anything about prayer, Quran or Ramadan, basic habits, water, weight, backup and the barcode scanner are never paid. Nothing that was logged is hidden without saying that it is kept, and what somebody made or chose with Plus stays when it ends. Nothing is sent before `agreedToSend`. The app is not trusted: the server checks the entitlement and the quota. The Plus screen comes by itself twice at most: at the end of the first run, and when the first thing the AI did is closed (`offerPlus`); otherwise only when the free uses are gone, or from Settings. A free trial on the yearly plan is set up in the store alone: the screen shows it when this person can have it (`Offers.freeDays`).

**Tell him** (`lib/screens/tell`): a sentence becomes log entries. `Ears` (`lib/services/ears.dart`) turns speech into words on the phone, `RefitAi.understand` sends them with the names of habits and exercises, `cleanTold` on the server checks what comes back, and `Landing` logs each part for today and gives its Undo. A new kind needs all three: the `Tell` schema, `SaidKind` and `Landing`. The sample sentences only fill the field, because they are not true.

**Coach and shared recipes** (`lib/screens/coach`, `shared_recipes_screen.dart`, `lib/services/people.dart`, server in `supabase/functions/dibs-people`): hidden without `--dart-define=PEOPLE_ENDPOINT`. Shared recipes also need `--dart-define=SHARED_RECIPES=true` (`People.hasRecipes`), because each one has to be looked at first. Nobody signs in: a random key on the phone is the account, and the server keeps its hash and a name. The coach gives the code and the other person types it, so nothing is shared without a yes on that phone. `People.lastDays` is all that is ever sent: seven days of what is in `sees`, never photos, Quran or prayer; the server strips it again with `onlyShared`. `isPrayer` goes by words and can miss one, so the person sees every habit's name before sharing and can hide it (`hideHabits`). A recipe waits until the owner of the app puts it `up`. Anything people can write to each other needs a report. `check.ts` tries it all on the real server.

**Widgets, lock screen and notification answers:** the app writes the day for them (`widget_service.dart`), and they only write down what was tapped (`told.dart`, `Day.swift`), which the app puts in the database when it runs. The entry's ID comes from the tap, so taking it twice changes nothing. Widget kinds are stored with the widgets people placed: never rename. The rest timer and iftar on the lock screen are `live_activity.dart`, `DibsLive.swift` and `Live.swift`, and get their words from the app.

**Pounds and feet** (`lib/utils/units.dart`): the database always keeps kilos and centimetres. Show a weight with `weightOf` or `kilos`, a measure with `lengthOf`, and turn typed ones back with `massStored` and `lengthStored`. Water stays in millilitres.

**Counting what is used** (`lib/services/usage.dart`, question in `lib/screens/usage_question.dart`, table `usage_days`, view `usage_by_day`): only after a yes, under a key of its own, through `dibs-people`. A no, and "Delete everything", erase it on the server. A new part needs `Used` in the app and in `shapes.ts`, the server deployed first, and a line in `privacy_policy.md`. Never count what people write or log, Apple Health, or anything about faith or health. Don't call the app offline or say that nothing leaves the phone.

**Delete everything** (`delete_everything.dart`) leaves the server first, and deletes nothing when that fails. A new place where something of a person is kept has to be added there.

**Words on coloured patches** are `MarkedText` (`lib/widgets/marked_text.dart`), never a `WidgetSpan`: two of those on one line change places in Arabic.

**App lock:** `AppLockGate` wraps the whole app in `MaterialApp.builder`; `AppLockService` holds the setting.

**Settings** (`lib/screens/settings`): `settings_screen.dart` is the list, small settings are sheets in `settings_sheets.dart`. `reminders_screen.dart` shows everything that rings and the quiet hours, which `reminder_schedule.dart` applies. `backup_screen.dart` shows both sides before it replaces anything and keeps a copy for Undo. Calculator formulas are in `lib/utils/calculations.dart`. `appVersion` and the versions in the Xcode project must match `pubspec.yaml` (a test checks it).

**The brand:** the app is called Dibs (دبس). The package, bundle ids, database, store products and server names still say `habit_game` or `refit`, and must not change. `lib/art/brand.dart` has his symbol (the Ears) and the wordmarks; `flutter test tool/brand.dart` draws every icon, launch picture and App Store picture (`store/`) from it. `Opening` starts as the launch picture, so change both together, and is skipped with reduced motion. iOS keeps an old launch picture under its file name, so a new one needs a new name (`DibsLaunch`).

**First run** (`lib/screens/onboarding`): one question a page, and every one can be skipped (Apple asks for that). Its `PartTiles` choose the parts (none picked shows everything), and `_steps` leaves out what the other answers make needless: five pages to nine. `About` in `first_plan.dart` turns the answers into the first goals: no calorie number under 18, and none for losing weight when it is already low. `first_looks.dart` has the answers and the bands of the day. Answers and goals are only saved in `_finish`, which then shows Plus once, when `plusIsForSale()`.

**Sounds** (`lib/services/sounds.dart`): `Sounds.play(Sound.x)` beside the haptic, played by the phone itself (`AppDelegate.swift`, `MainActivity.kt`), so they follow the silent switch and never stop music. The files in `assets/sounds` are made by `tool/sounds.py`: change them there. Prayer and Quran make no sound.

**Health sync** (`HealthService`) is iOS-only (Apple HealthKit). It brings in the last year once, then the last week each time; `health_synced_until` is only set when everything could be read. Whoop, Oura, Garmin and the rest come through Apple Health: WHOOP's own API stops at 10 people for a new app. Workouts from there are in `health_workouts`, apart from `workouts`, because they have no sets and must not count as the workout of the day. Android Health Connect is not implemented; `HealthService.isSupported` is false there and the UI hides the toggle.

## Conventions

- User-facing strings live in `lib/l10n/app_localizations.dart` with Arabic and English variants (`_t(ar, en)`).
- Parse typed numbers with `parseNumber`/`parseWholeNumber` (`lib/utils/number_input.dart`), never `double.tryParse`: people type Arabic digits. Show an error for bad input, never save 0.
- Show numbers with `formatNumber`, and `signed` when they carry a sign (it keeps the sign in place in Arabic). Western digits everywhere.
- Use `dateKey`, `addDays` and `sundayOf` (`lib/utils/dates.dart`), not `Duration(days:)`: days are not always 24 hours.
- Build screens from `lib/widgets/ui.dart` (`Panel`, `ItemRow`, `Choice`, `BigNumber`…).
- Dates stored as ISO 8601 strings (`YYYY-MM-DD`) in the database.
- Database upserts use `ConflictAlgorithm.replace`.
- Models are immutable with `copyWith` methods.
