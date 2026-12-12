# Smart Habit Tracker

[![Build Android APK](https://github.com/MohamedSoliman1012/smart-habit-tracker/actions/workflows/build-apk.yml/badge.svg)](https://github.com/MohamedSoliman1012/smart-habit-tracker/actions/workflows/build-apk.yml)

Mobile Programming course project (Flutter).

**Team**

| ID | Name |
|---|---|
| 2405043 | Mohamed Khaled Abdelsalam Abdelghaffar Soliman |
| 2405127 | Abdelrahman Ashraf Ezzat Ahmed Barakat |
| 2405162 | Mahmoud Ayman Mohamed Mostafa El-Gendy |

Live web version: https://smart-habit-tracker-ms.web.app

A habit tracker with a Firebase account, life categories (Religion, Health, Sports, Food, Study, Work, Relationships or your own), a dashboard, and a small tool for each category.

**Firebase project:** `mohamed-s-portfolio-5d3fa` (the project that hosts this site). Apps registered: web, Android (`edu.anu.smart_habit_tracker`), iOS (`edu.anu.smartHabitTracker`). Plan: Spark, no billing.

## Firebase
The course guidelines make Firebase mandatory, so the app is built on it:

| Firebase product | Where | What it does |
|---|---|---|
| **Authentication** | `lib/services/auth_service.dart`, `lib/screens/sign_in_screen.dart`, `lib/screens/sign_up_screen.dart` | Real email/password accounts. `AuthGate` in `lib/main.dart` listens to `authStateChanges()` and decides between the sign-in screen and the dashboard. Password reset by email. Firebase error codes are turned into plain sentences. |
| **Cloud Firestore** | `lib/services/habit_repository.dart`, `lib/services/user_repository.dart`, `lib/providers/habit_provider.dart` | Source of truth for the profile (`users/{uid}`) and the habits (`users/{uid}/habits/{id}`). `snapshots()` feeds a `StreamBuilder`-style stream into the provider, so a tick on one device appears on another without a refresh. Writes made offline are queued by the SDK. |
| **Security rules** | `firestore.rules` | Published, not test mode: every read and write is limited to `request.auth.uid == uid`, with field validation (title length, `frequency` in Daily/Weekly, photo size, history size). The portfolio site's `reviews` rules are preserved. |
| **Local cache (SQLite)** | `lib/data/habit_database.dart` | The old `habits` table is now `habits_cache`: painted first on launch, then replaced by every Firestore snapshot, so the app opens and works with no signal. Habits that only ever existed on the device are uploaded once, per user. |

**One substitution, stated plainly:** the brief says "Firebase Storage for media/file handling where applicable". Cloud Storage for Firebase requires the Blaze (paid) plan on a project like this one, and the project stays on Spark. The profile photo is therefore compressed to 512 px, validated, and stored as base64 inside the user's Firestore document (`photo`, capped under 700 KB by the rules), with a copy in SharedPreferences for an instant avatar. Moving it to Storage later is a single field swap.

## Features
- Sign up with an email and password, then the profile (first and last name, phone or email, weight, height, activity level, daily step goal, optional profile photo) and the starter habits, all written to Firestore. Sign in later from any device and the habits are there.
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
| Navigation, forms, validation | `lib/screens/habit_form_screen.dart`, `lib/screens/sign_up_screen.dart` |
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

## Deploy
```
flutter build web --release
firebase deploy --only firestore:rules,hosting   # project and site come from .firebaserc / firebase.json
node scripts/seed_demo.js                        # demo accounts (see below)
```

## Demo accounts
Seeded by `scripts/seed_demo.js`, which creates real Firebase Authentication users and writes their data with their own ID token, so the writes go through the published security rules:

| Email | Password | What is in it |
|---|---|---|
| `demo@habittracker.app` | `demo1234` | 5 habits, a 12-day streak, 37 ticks, 4 categories |
| `demo2@habittracker.app` | `demo1234` | 5 habits, study and fitness focus |

Both have generated avatars in `assets/demo/` (drawn by `scripts/make_avatars.py`, no third-party image). The sign-in screen shows the first account as a hint.

## Platform status (honest)
- Verified: `flutter analyze` clean, 15 unit tests pass, release APK builds, release web build works, and the app launched on a real Android 16 phone through Firebase Test Lab (Robo test, no crashes).
- Not verified: iOS build, the real step sensor, and automated add / restart / persistence. An instrumentation test exists but the Test Lab run discovered zero tests, so persistence after restart is still only covered by the unit tests and manual checks.
- iOS needs a Mac with Xcode to build. The web build can be opened in iPhone Safari instead.

## Privacy
The profile and the habits live in the user's own Cloud Firestore tree, readable and writable only by that account. The profile photo is chosen with the system picker, validated (type, size, real image, decodable), resized and re-encoded (which strips EXIF location), then stored as base64 in that user's document. Signing out removes the local copy; the cloud copy stays until the account is deleted. The other network call is the public quotes API.

## Docs
- `docs/Smart_Habit_Tracker_Study_Guide.pdf`: the study guide for the team. Architecture and flow diagrams, real screenshots, the code tree drawn as boxes, the requirement table, then every file and every block in plain words with a "why it matters" note.
- `docs/DOCUMENTATION.md`: short technical summary.
- `docs/Smart_Habit_Tracker_Presentation.pptx`, `docs/Smart_Habit_Tracker_Documentation.pdf`, `docs/Smart_Habit_Tracker_Study_Guide.pdf`: slides, documentation and the study guide.
