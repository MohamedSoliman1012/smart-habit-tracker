# Smart Habit Tracker: Documentation

Course: Mobile Programming, Fall 2026.

## Team

| ID | Name |
|---|---|
| 2405043 | Mohamed Khaled Abdelsalam Abdelghaffar Soliman |
| 2405127 | Abdelrahman Ashraf Ezzat Ahmed Barakat |
| 2405162 | Mahmoud Ayman Mohamed Mostafa El-Gendy |


## 1. Architecture
Flutter app, Provider for state, three layers:
- `models/`: `Habit`, `UserProfile`, `Quote` (plain Dart classes with `toMap` / `fromMap` / `fromJson`).
- `services/` and `data/`: storage and network. `HabitDatabase` (SQLite), `SettingsService` and `DailyLogService` (SharedPreferences), `QuoteService` (HTTP + JSON), `PhotoService` (photo validation).
- `providers/`: `HabitProvider`, `SettingsProvider`, `QuoteProvider` (ChangeNotifier). Widgets read them with `watch`, `read` and `select`.
- `screens/` and `widgets/`: UI.

## 2. Data
- SQLite table `habits(id, title, description, category, frequency, done_on)`. A habit is "done" when `done_on` equals today's date, so it resets by itself each day (weekly habits stay done until the end of the week).
- SQLite table `habit_logs(habit_id, date)` (primary key on both columns) records one row per habit per day it was completed. This is what streaks, the seven-day chart and the history strip read. Deleting a habit deletes its log rows. The database is at schema version 2; `onUpgrade` creates the new table on existing installs without touching their habits.
- SharedPreferences: dark mode, quote on/off, profile fields, category list, profile photo (base64), per-day counters (`key:yyyy-MM-dd`).
- REST: `GET https://dummyjson.com/quotes/random` parsed into a `Quote` model. Errors show a message and a retry button.

## 3. Screens
1. Onboarding step 1: account form with validators (required names, phone or email format, weight 20-300, height 80-250, steps 1000-50000).
2. Onboarding step 2: choose categories (or add your own) and starter habits.
3. Home: Today tab (dashboard, stats card, search + sort, habit list) and Categories tab (grid + totals).
4. Habit form (add / edit), habit details (streak + seven-day history), category screen, settings.
5. Sign out (Settings): after a confirmation dialog it deletes the account, photo, counters and habits from the device and shows the sign-up screen again. Dark mode is kept.

## 4. Category tools
Religion: five prayers checklist. Sports: step counter (sensor, manual fallback). Health: water glasses. Food: meals. Custom: daily note. Counters reset each day.

## 5. Step counter
Uses the `pedometer` plugin. The sensor reports steps since boot, so the first reading of each day is saved and subtracted. Android needs the ACTIVITY_RECOGNITION permission (declared and requested at runtime). iOS needs `NSMotionUsageDescription` (added). On web or if refused, manual +/- is shown. Not tested on a real device.

## 6. Profile photo and privacy
System photo picker (no gallery permission), extension check, 2 MB limit, file signature check, decode check, resize to 512 px and re-encode (strips EXIF), local storage only.

## 7. Bonus features
- History table `habit_logs` and a schema-2 migration (`HabitDatabase.upgradeSchema`, `setLog`, `getLogs`, `deleteLogsFor`).
- Streaks (`HabitProvider.streakOf`, `bestStreak`), total completions and badges (3 / 7 / 14 / 30 / 100 days).
- `StatsCard`: seven-day bar chart drawn with plain containers.
- Search field and `HabitSort` menu (newest, name, streak, unfinished) on the Today tab.
- Weekly frequency handled properly in `Habit.isDoneToday` / `isDoneThisWeek`.

## 8. Testing
`flutter test`: 15 tests. Model tests, provider tests with an in-memory SQLite database (full CRUD), photo validation, and history / streak / weekly / delete-cleanup tests. `flutter analyze` is clean. Release APK and web builds succeed. A Robo test on a real Android 16 phone launched the app without crashes. An instrumentation test for add / restart / persistence exists in `integration_test/`, but the Test Lab run reported zero tests discovered, so that flow is not yet proven by automation.

## 9. Documentation generator
`docs/docgen/` builds the study guide PDF from the source: `blocks.py` splits each Dart file into top-level and member blocks, `content.py` holds the written notes, `build.py` holds the shared tables (requirements, tutor questions, glossary) and `study.py` renders the guide with its diagrams and screenshots, then runs wkhtmltopdf. `python3 study.py` regenerates `docs/Smart_Habit_Tracker_Study_Guide.pdf`. The screenshots in `docs/screenshots/study/` were captured from the running web build.

## 10. Known limits
Android and iOS builds and the step sensor were not run on a device. The quote API needs internet. No cloud sync: data lives on one device.
