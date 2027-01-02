# Refit 2.0 roadmap

**Goal:** the best free health tracker for people who want Arabic done properly, no account and no ads.

**Rule for money:** everything that runs on the phone is free forever. Only things with a running cost (AI, servers) can be paid.

Sizes: S = one small change, M = one feature, L = several connected changes.

## Release 1: Trust (1.1)

Real bugs found in the code. Nothing new ships before these.

**Status, 31 December 2026:** all 14 are in the code with automated tests where possible. Still to check on real phones: Apple Health sync, reminders, app lock, widgets and photos after an update.

| # | Problem | Where | Fix | Size |
|---|---|---|---|---|
| 1 | Health sync resets the user's mood to 3 on every app open, for each day of the week with sleep data | `health_service.dart` `_syncSleep` | Update sleep only, keep existing mood | S |
| 2 | Health sync overwrites food and weight typed by hand | `health_service.dart` | Store the source of each entry; manual wins | M |
| 3 | Typing Arabic digits (٨١٫٥) or a decimal comma fails. Food and measurements then save as 0 | 14 `tryParse(...) ?? 0` calls | One shared number parser; show an error, never save 0 | S |
| 4 | Water reminders run on UTC, so "7:00" fires at 10:00 in Riyadh | `notification_service.dart`, `tz.setLocalLocation` is never called | Set the device time zone | S |
| 5 | "Skip the next reminder after drinking" does nothing on iOS: the repeat matches the time and ignores the date | `rescheduleAfterLog` | Schedule dated one-off reminders for the next few days | M |
| 6 | Progress photos are saved by full path. iOS can change that path on update, and the photos vanish from the app | `measurements_tab.dart` | Save the file name only; migrate old rows | S |
| 7 | Backups hold photo paths, not photos | `backup_codec.dart` | Export a zip with JSON and photos; still accept old JSON | M |
| 8 | Poppins and Zain download at runtime. Android release builds have no internet permission, so they fall back to a default font | `app_theme.dart` | Bundle the fonts, turn off fetching | S |
| 9 | README promises a biometric app lock that does not exist | `README.md`, unused `local_auth` | Build it, since body photos justify it | M |
| 10 | Home screen widgets are always Arabic | Swift and Kotlin widgets | Follow the app language | S |
| 11 | After midnight, a resumed app still ticks yesterday's habits | `habit_grid_screen.dart` | Move to today on resume, as water already does | S |
| 12 | Steps add up every source, so iPhone plus Watch may count twice (check on a device) | `_syncSteps` | Use `getTotalStepsInInterval` | S |
| 13 | iOS requests the clinical health-records entitlement, which the app never uses | `Runner.entitlements` | Remove it | S |
| 14 | One failing widget test, no CI | `widget_test.dart` | Fix the ListTile issue; run analyze and tests on GitHub | S |

**Done when:** all tests pass, each fix above has a test where it can, and upgrading from 1.0.2 keeps all data.

## Status, 1 January 2027

Releases 1 to 3 and Refit Plus are built, except:

- Light theme, extra themes and app icons
- Interactive widgets
- Automatic backup, and encrypted sync between devices
- Android Health Connect (App Store only for now)
- Favourite foods (recent foods cover most of it) and an in-app feedback button

Refit Plus needs its store products, keys and server before it appears. The steps are in the README.

## Release 2: Easy, and ready for Ramadan (1.2)

Ramadan is expected around 8 February 2027. This is the best launch moment of the year for this app.

1. **Today screen (L).** One home for habits, water, food, steps, mood and sleep. Every common log takes one or two taps.
2. **No more "create a week" (M).** Weeks appear by themselves. Today a user must create a week, open it and pick one of five tabs just to enter their weight.
3. **Better habits (L).** Rename (missing today), icon and colour, chosen weekdays, "3 times a week", targets such as 20 pages, a reminder per habit, archive. Streaks respect days off.
4. **Ramadan mode (M).** Iftar and suhoor times, fasting timer, water reminders only between iftar and suhoor, food grouped by iftar and suhoor, a ready set of habits.
5. **Comfort (M).** Haptics, undo instead of confirm dialogs, screen-reader labels (there are none today), large text support, light theme.
6. **Simpler menu (S).** Today, Fitness, Progress, More. Calculators move into the goals they set: "calculate my target" sits beside the calorie target.

**Done when:** a new user logs a habit, water and weight within a minute of installing, in both languages.

## Release 3: The free features others charge for (2.0)

1. **Food diary (L).** Several meals a day, favourites, recent, copy yesterday. Today each day is one total the user adds up alone.
2. **Barcode scan and food search (L).** Open Food Facts: free and open, needs attribution, 15 product reads a minute per user. Check coverage on real Saudi and Gulf products before promising it.
3. **Arabic dishes (M).** Built-in list (kabsa, foul, shawarma, mandi) with sourced nutrition values.
4. **Workout log (L).** Exercises, sets, reps, weight, rest timer, personal records using the existing 1RM formula. The store keywords already say "workout" but the app has none. free-exercise-db has 800+ exercises; the licence of its images is unclear, so use text only until settled.
5. **Android health sync (M).** Health Connect through the `health` package already in use. Needs the Play Console health declaration.
6. **Automatic backup (M).** To the user's own iCloud or Google Drive. No server, no cost to you.
7. **Interactive widgets (M).** Tick a habit or add water without opening the app.
8. **Progress and weekly review (M).** Long-term weight trend, photo compare, "you sleep better on days you walk". Replaces the manual weekly assessment form.

## Release 4: Refit Plus (optional)

Build only after people keep coming back to the free app.

| Free forever | Refit Plus |
|---|---|
| Everything above, including barcode, workouts, health sync and backup | Log a meal from a photo or a spoken Arabic sentence |
| No ads, no account | Encrypted sync between several devices |
| | Weekly AI coach summary |
| | Extra themes and app icons |

- **Price idea:** about $15 to $20 a year, plus a one-time supporter purchase. Larger trackers are listed at roughly $40 to $80 a year. Confirm in the stores first.
- Give free users a few AI logs each month so they can try it.
- Never move a free feature behind the paywall.
- AI and sync need a small server, a spending cap, and a new privacy policy, because today's says data never leaves the device. AI must be opt-in.

## Leave out

- **Ads:** they break the main promise.
- **Social feed:** needs accounts and moderation.
- **AI chat about medical matters:** risk with little value.
- **A rewrite in another framework or state library:** users gain nothing.

## How we know it works

The app has no analytics, so nobody knows which features are unused. Use store ratings, store retention reports and an in-app "send feedback" button before removing anything.

## Open decisions

1. Ramadan mode in release 2, or straight to food and workouts?
2. Is Refit Plus wanted at all, or only a supporter purchase?
3. Is the app live on Google Play, or iOS only for now?
