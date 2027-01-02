<p align="center">
  <img src="AppIcons/appstore.png" width="140" alt="Dibs logo" />
</p>

<h1 align="center">Dibs</h1>

<p align="center">
  Build lasting habits, track your fitness, and stay hydrated — one day at a time.
</p>

<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-%5E3.10.8-0175C2?logo=dart&logoColor=white" alt="Dart" /></a>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-3DDC84" alt="Platform" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT" /></a>
</p>

---

Dibs (دبس) is a habit tracking and fitness app built with Flutter. Dibs the jerboa asks about habits, food, water, workouts, weight and fasting, one thing at a time, and does them with you. No account and no ads. With your permission it counts which parts are used, to make the app better (see [Privacy](#privacy)).

## Features

### Habits
- Habits on chosen weekdays or a number of times a week, with amounts, icons and reminders
- Log all of it with a tap or part of it with a drag, and fill in days you forgot
- Streaks that respect days off, and the last month of every habit
- Archive a habit without losing its history
- Sleep, set by moving the moon and the sun, and the mood of each day

### Fitness
- Food diary by meal, with common Arab dishes, product search and barcodes ([Open Food Facts](https://world.openfoodfacts.org))
- Recipes: cook step by step with timers, save them, or write your own with photos; calories add themselves up from the ingredients
- Workouts one set at a time, with last time's numbers, a rest timer, records and a plate helper
- Programs like push/pull/legs, made from your days and equipment, and yours to change
- Exercises drawn as a figure you move with your finger, with the muscles they train
- Weight, steps, body measurements and photos, week by week
- Progress, one story at a time: lifts, weight with a goal, habits and steps, your week against the one before, body measures and a photo slider
- Step tracking, with Apple Health sync on iOS

### Fasting
- For Ramadan, chosen weekdays and the white days: a sky that shows the time left to iftar, with times worked out on the phone
- Water spread over the night, reminders before suhoor ends and at iftar, and days to make up
- Keeps count of the days to make up

### Water
- Daily water intake tracking
- Reminder notifications, with quiet hours for the night
- Apple Health sync (iOS)

### Together (optional, needs a server)
- A coach or a friend sees the last seven days of what you choose, writes you letters and suggests goals. You accept or keep yours
- Recipes for everyone, looked at by a person first

### Calculators
- Water, calories and macros, best single lift, body fat, healthy weight range and BMI, each with its formula
- Start from your saved numbers, and can become your goal in one tap

### App
- Full Arabic and English support with RTL/LTR layouts
- One dark theme, described in [docs/design.md](docs/design.md)
- Notifications you can answer, home-screen widgets that log with a tap (iOS 17 and later, Android), and the rest timer and iftar on the iPhone lock screen
- Backup to one file, progress photos included. Restoring compares both sides first and can be undone
- Optional app lock (face, fingerprint or device passcode)
- A pet, Dibs, who can be renamed, made small or turned off
- A first run of about a minute, with no account
- Kilos or pounds, centimetres or feet, and "Delete everything" when you want to start over
- Dibs Plus, optional: say or type what you did and watch it land in the right places, meal estimates, and a letter about your week, by AI

## Screenshots

| Nutrition | Tools | Water |
| :---: | :---: | :---: |
| <img src="docs/screenshots/1.png" width="220" alt="Nutrition tracking with calorie and macro goals" /> | <img src="docs/screenshots/2.png" width="220" alt="Tools and calculators" /> | <img src="docs/screenshots/3.png" width="220" alt="Water tracking" /> |

## Tech Stack

| Area | Choice |
| --- | --- |
| Framework | Flutter (Dart SDK ^3.10.8) |
| State management | `provider` (`ChangeNotifier`) |
| Local database | `sqflite` |
| Charts | `fl_chart` |
| Health data | `health` (Apple HealthKit, iOS only) |
| Notifications | `flutter_local_notifications` + `timezone` |
| Home widgets | `home_widget` |
| Auth | `local_auth` |
| Backup files | `archive`, `share_plus`, `file_picker` |
| Media | `image_picker` |
| Speech | `speech_to_text` |
| Barcodes | `mobile_scanner` |
| Purchases | `purchases_flutter` (RevenueCat), only in builds with keys |
| AI server | Supabase Edge Function and DeepInfra: Qwen for food, DeepSeek for words (`supabase/`) |
| Font | Zain, bundled |

## Architecture

- **State:** Global `ChangeNotifier` providers in `lib/providers/` for habits, fitness, food, workouts, water and language, plus `FastingService` and `PlusService`.
- **Data:** A single `DatabaseService` singleton backed by sqflite. All tables use UUID primary keys, dates are stored as ISO 8601 strings, and inserts use `ConflictAlgorithm.replace`. The database is currently at schema version 12.
- **Backup:** a zip holding `backup.json` and the progress photos. Plain JSON backups from older versions still import. Backups are validated in full (`lib/services/backup_codec.dart`) before anything is replaced, and restored in a single transaction, so an invalid file never touches existing data. Backups from older app versions are accepted.
- **UI:** RTL/LTR is driven by `LocaleProvider` via a `Directionality` wrapper. The theme lives in `lib/utils/app_theme.dart`.

## Project Structure

```
lib/
├── main.dart              # App entry, providers, and tab shell
├── art/                   # Drawn objects and icons
├── pet/                   # The pet: pose, moves and painter
├── figure/                # The athlete: exercises and the muscle map
├── l10n/                  # Arabic & English strings
├── models/                # Immutable models with toMap/fromMap + copyWith
├── providers/             # ChangeNotifier state (habit, fitness, food, workout, water, locale)
├── screens/
│   ├── today/             # Home: the pet asks one thing at a time, and the day done
│   ├── place/             # His home, which fills with what you did
│   ├── habit_tracker/     # Habits, one habit, editor, mood & sleep
│   ├── food/              # Diary, search, barcode, meal estimates
│   ├── recipes/           # Browse, cook and write recipes
│   ├── workout/           # Program, one set at a time, exercises, past workouts
│   ├── fasting/           # Fasting mode
│   ├── progress/          # Lifts, weight, habits, steps, the week, body
│   ├── plus/              # Dibs Plus and consent
│   ├── coach/             # A coach, what they see, and the people one coaches
│   ├── tell/              # Say or type what you did
│   ├── water_tracker/     # Water intake
│   ├── settings/          # Settings, pet, reminders, backup, calculators, profile
│   └── onboarding/        # First-run onboarding
├── services/              # Database, health, notifications, widgets
├── utils/                 # Theme and colors
└── widgets/               # Shared widgets
```

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) with Dart `^3.10.8`
- Android Studio or Xcode for running on a device/emulator

### Run

```bash
git clone https://github.com/0xffvirus/refit-app.git
cd refit-app
flutter pub get
flutter run
```

### Quality Checks

```bash
flutter analyze
flutter test
```

### Build

```bash
flutter build apk      # Android (requires release signing, below)
flutter build ios      # iOS
```

#### Android release signing

Release builds are never signed with the debug key implicitly — they fail with a clear error until signing is configured:

1. Create an upload keystore (keep it out of the repo):
   ```bash
   keytool -genkey -v -keystore ~/refit-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copy `android/key.properties.example` to `android/key.properties` (gitignored) and fill in `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.
   In CI, set `REFIT_KEYSTORE_PATH`, `REFIT_KEYSTORE_PASSWORD`, `REFIT_KEY_ALIAS`, and `REFIT_KEY_PASSWORD` instead.

For a local release build you don't intend to distribute (e.g. `flutter run --release`), you can opt into debug signing explicitly with `REFIT_ALLOW_DEBUG_SIGNING=true`.

## Dibs Plus

Everything that runs on the phone is free. Dibs Plus only pays for features with a running cost: turning a sentence you say or type into log entries, estimating a meal from a photo or a sentence, and writing a letter about your week. Builds without the keys below show nothing about payments.

1. **App Store Connect:** one subscription group with the auto-renewing `refit_plus_yearly` and `refit_plus_monthly`, and a non-consumable `refit_supporter`.
2. **RevenueCat:** an entitlement `plus` attached to both subscriptions only. In the current offering, the annual and monthly packages hold them and a custom package `supporter` holds the other product.
3. **Server:** a Supabase project, then
   ```bash
   supabase link
   supabase db push
   supabase secrets set AI_API_KEY=... REVENUECAT_SECRET_KEY=...   # a secret key that works with RevenueCat API v1
   supabase functions deploy refit-ai
   ```
   `AI_API_KEY` is a DeepInfra key; set a spending limit there too. `PLUS_DAILY` (50, so that no subscriber costs more than they pay), `FREE_MONTHLY` (5) and `FREE_DAILY_TOTAL` (100, for everyone together) can be changed in the admin panel or as secrets; the first two are also written in the app (`plus_screen.dart`).

   `AI_FOOD_MODEL` and `AI_TEXT_MODEL` choose other models, and `AI_BASE_URL` another service that speaks like OpenAI's chat completions and keeps to a JSON schema. A new service has to be named in `privacy_policy.md` and in the three texts that ask for permission (`aiConsent…`).
4. **App:**
   ```bash
   flutter build ipa \
     --dart-define=REVENUECAT_IOS_KEY=appl_... \
     --dart-define=AI_ENDPOINT=https://<project>.supabase.co/functions/v1/refit-ai
   ```
   Android uses `REVENUECAT_ANDROID_KEY`.

Before releasing it, update the App Store privacy answers and store text (purchases, and photos, sentences, the names of habits and exercises, and weekly averages sent for app functionality; speech recognition by Apple or Google), and test a sandbox purchase, a restore and an expired subscription.

To give somebody Plus for free, yourself included, use the admin panel below. Purchases in TestFlight cost nothing either.

Server tests: `cd supabase/functions/refit-ai && deno test`.

## Coach and shared recipes

Hidden until the app knows the address of the server. It uses the same Supabase project and needs no secrets:

```bash
supabase db push
supabase functions deploy dibs-people --no-verify-jwt
# one region near the database; without it every request is seconds slower
--dart-define=PEOPLE_ENDPOINT='https://<project>.supabase.co/functions/v1/dibs-people?forceFunctionRegion=eu-central-1'
```

Nobody signs in, so the checks are in the function itself. Try it on the real server, which cleans up after itself: `deno run --allow-net supabase/functions/dibs-people/check.ts <address>`.

That turns on the coach. Shared recipes also need `--dart-define=SHARED_RECIPES=true`, somebody who looks at each one, and their paragraph in `privacy_policy.md`, which is commented out.

**Somebody has to look after it**, under Reports in the admin panel: read the reports, ban who did it, and put recipes up. Three reports put a recipe back to waiting. Apple asks apps with things people write for a way to report and block (both are there), for quick answers to reports, and for a contact address.

## Admin panel

A web page for the owner of the app, in `admin/` (plain files, no build), with its server in `supabase/functions/dibs-admin`:

- **Codes:** make a code that gives Plus for some time to a number of people, and share its link.
- **People:** give Plus to one ID, see who got it, and take it back. What somebody paid for stays.
- **Numbers, AI limits and Reports.** A changed limit counts from the next use on.

`/` is the page where somebody uses a code, and `/panel` the panel. A code is typed there and never in the app, because Apple does not allow an app to unlock things with codes of its own (guideline 3.1.1). Plus is given in RevenueCat to the ID from About, so it works with every version that has Plus, and is gone after installing the app again.

On an iPhone, open `/panel` in Safari and choose Share, Add to Home Screen. Tapping a section again loads it again.

There is one admin, and the key is the account. Only its hash is on the server:

```bash
key=$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')
supabase secrets set ADMIN_KEY_HASH=$(printf %s "$key" | sha256sum | cut -d' ' -f1)
supabase db push
supabase functions deploy dibs-admin --no-verify-jwt
```

Setting a new hash locks the old key out. The pages are the app `dibs-plus` on CranL (https://dibs-plus-xgxys9.cranl.net), a small web server built from `admin/Dockerfile`; upload the folder again to change them. `admin/Caddyfile` has the address of the server. Tests: `cd supabase/functions/dibs-admin && deno test`, and `check.ts` tries everything on a local database.

## Icons and store pictures

The app icons, launch pictures, web icons and the App Store pictures in `store/` are drawn by the app's own code. After changing `lib/art/brand.dart` or a picture, draw them again and never edit them by hand:

```bash
flutter test tool/brand.dart
```

The store texts are in `appstore_listing.md` and `appstore_listing_ar.md`.

## Platform Notes

- **iOS:** Health sync (nutrition, weight, sleep, steps read; water write) uses Apple HealthKit. Usage descriptions are declared in `ios/Runner/Info.plist`; enable the HealthKit capability in Xcode before building. The camera and photo library are used for barcodes, progress photos and meal estimates, and the microphone and speech recognition for telling the app what you did.
- **Android:** Health sync is not available — Health Connect is not integrated, so the Apple Health section is hidden and all fitness data is entered manually. Water reminders request the notification permission (Android 13+) and use inexact scheduling, so no exact-alarm permission is needed; they are restored after a reboot.
- **Storage:** sqflite on the phone. Product search, Dibs Plus, a coach, shared recipes and usage counts use the internet.

## Privacy

No account is needed. Product search sends the words or barcode to Open Food Facts, Dibs Plus sends the sentence, meal or weekly averages you choose, and a coach or shared recipes get what you share with them. People who say yes are counted by which parts of the app they open, never by what they write or log, and can switch it off and erase it in Settings. See [privacy_policy.md](privacy_policy.md) for details.

## Contributing

Contributions are welcome. For larger changes, please open an issue first to discuss the approach.

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/my-feature`)
3. Run `flutter analyze` and `flutter test` before committing
4. Open a pull request

## License

Released under the [MIT License](LICENSE).
