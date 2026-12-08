# Smart Habit Tracker

Mobile Programming course project (Flutter).

**Team**

| ID | Name |
|---|---|
| 2405043 | Mohamed Khaled Abdelsalam Abdelghaffar Soliman |
| 2405127 | Abdelrahman Ashraf Ezzat Ahmed Barakat |
| 2405162 | Mahmoud Ayman Mohamed Mostafa El-Gendy |

Live web version: https://smart-habit-tracker-ms.web.app

A habit tracker with a first-launch account, life categories (Religion, Health, Sports, Food, Study, Work, Relationships or your own), a dashboard, and a small tool for each category.

## Features
- First open: create an account (first and last name, phone or email, weight, height, activity level, daily step goal, optional profile photo), then pick categories and starter habits. Later opens go straight to the dashboard.
- Dashboard: greeting with photo, progress bar, BMI / step goal / activity cards, daily quote from a REST API, habit list.
- Habits: add, edit, delete (swipe or button), mark Done / Not Done, daily or weekly, filter by category, search and sort.
- Category tools: Religion (5 daily prayers), Sports (step counter), Health (water glasses), Food (meal counter), custom categories (daily note).
- Settings: dark mode, name, daily quote on/off, sign out (deletes the account, photo and habits stored on the device after a confirmation).
- "Liquid glass" look (blurred translucent cards), tap sound and vibration.

## Bonus features (beyond the brief)
- **Completion history.** Every tick is written to a `habit_logs` table (`habit_id`, `date`), so the app knows what was done on each past day, not just today. Existing installs are migrated to the new schema on upgrade, keeping their habits.
- **Streaks and badges.** Current streak per habit (it survives a day that has not been ticked yet), best streak, and milestone badges at 3, 7, 14, 30 and 100 days.
- **Weekly overview.** A stats card on the Today tab with a seven-day bar chart of completions, the best current streak and the earned badges. Drawn with plain containers, no chart package.
- **Search and sort.** Filter the habit list by title and sort it by newest, name, longest streak, or unfinished first.
- **History strip.** Each habit row shows its streak, and the habit details screen shows the last seven days as ticked / missed circles.
- **Weekly habits that behave weekly.** A weekly habit stays done from the day it is ticked until Sunday, instead of resetting the next morning.

## Where each lecture topic is used
| Lecture topic | Where |
|---|---|
| Widgets, layout, ListView, GridView, Table, TabBar | `lib/screens/home_screen.dart`, `lib/widgets/` |
| Navigation, forms, validation | `lib/screens/habit_form_screen.dart`, `onboarding_screen.dart` |
| State management (Provider, ChangeNotifier) | `lib/providers/` |
| REST API + JSON to Dart model | `lib/services/quote_service.dart`, `lib/models/quote.dart` |
| SharedPreferences | `lib/services/settings_service.dart`, `daily_log_service.dart` |
| SQLite (CRUD + schema upgrade) | `lib/data/habit_database.dart` |

Extras beyond the lectures: `image_picker` (profile photo), `pedometer` + `permission_handler` (step sensor), blur effect for the glass look.

## Run
```
flutter pub get
flutter run            # Android device or emulator
flutter run -d chrome  # web
flutter test
```

## Platform status (honest)
- Verified: `flutter analyze` clean, 15 unit tests pass, release APK builds, release web build works, and the app launched on a real Android 16 phone through Firebase Test Lab (Robo test, no crashes).
- Not verified: iOS build, the real step sensor, and automated add / restart / persistence. An instrumentation test exists but the Test Lab run discovered zero tests, so persistence after restart is still only covered by the unit tests and manual checks.
- iOS needs a Mac with Xcode to build. The web build can be opened in iPhone Safari instead.

## Privacy
Everything stays on the device. The profile photo is chosen with the system picker, validated (type, size, real image, decodable), resized and re-encoded (removes location data), and never uploaded. The only network call is the public quotes API.

## Docs
- `docs/Smart_Habit_Tracker_Study_Guide.pdf`: the study guide for the team. Architecture and flow diagrams, real screenshots, the code tree drawn as boxes, the requirement table, then every file and every block in plain words with a "why it matters" note. Regenerate with `cd docs/docgen && python3 study.py`.
- `docs/DOCUMENTATION.md`: short technical summary.
- `docs/UI_UX_Walkthrough.pdf`, `docs/Smart_Habit_Tracker.pptx`: UI walkthrough and slides.
