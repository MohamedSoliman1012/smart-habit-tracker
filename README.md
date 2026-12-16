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
- Dashboard: greeting with photo, progress bar, BMI / today's steps / activity cards, daily quote from a REST API, habit list. The step card shows what the phone's step sensor measured, or a dash when the device has no sensor; it never shows a made-up number.
- Habits: add, edit, delete (swipe or button), mark Done / Not Done, daily or weekly, filter by category, search and sort.
- Category tools: Religion (5 daily prayers), Sports (step counter), Health (water glasses), Food (meal counter), custom categories (daily note).
- Settings: dark mode, name, daily quote on/off, and sign out behind a confirmation. Signing out ends the Firebase session and removes the copy of the profile and the photo stored on that device; the profile and the habits stay in Cloud Firestore and come back when the account signs in again.
- "Liquid glass" look (blurred translucent cards), tap sound and vibration.

## Bonus features (beyond the brief)
- **Completion history.** Every tick is written into the habit's own document as `logs.<yyyy-MM-dd>` (a dotted field path, so two devices ticking different days never overwrite each other), so the app knows what was done on each past day, not just today. Installs that predate Firebase keep their habits: the local database is at schema version 3, and the upgrade copies the old `habits` and `habit_logs` rows into the `habits_cache` table, which is then uploaded once to the account.
- **Streaks and badges.** Current streak per habit (it survives a day that has not been ticked yet), best streak, and milestone badges at 3 days, 1 week, 1 month and 50 ticks.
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
- Verified: the release web build is deployed and was used with a real Firebase account (sign in, dashboard, habit list, category tools); the published rules are the ones in `firestore.rules`; the APK workflow runs `flutter analyze` and `flutter test` before it builds a release APK.
- The test suite is 28 tests: 26 unit tests and 2 widget tests, in `test/`. See `docs/DOCUMENTATION.md` for what each file covers.
- Not verified: the iOS build, the real step sensor on an actual walk, two devices syncing side by side, and an offline write surviving a restart on a device.
- There is no automated end-to-end test in the repository at the moment. The old `integration_test/habit_flow_test.dart` asserted on the pre-Firebase onboarding screens ("Create your account", a "Next" button, a "Finish" button) and would fail against the current app, so it was removed instead of being left to look like coverage. The flow it was meant to prove (create an account, add a habit, restart, the habit is still there) is still checked by hand, and a device test written against the Firebase flow is the next step.
- iOS needs a Mac with Xcode to build. The web build can be opened in iPhone Safari instead.

## Privacy
The profile and the habits live in the user's own Cloud Firestore tree, readable and writable only by that account. The profile photo is chosen with the system picker, validated (type, size, real image, decodable), resized and re-encoded (which strips EXIF location), then stored as base64 in that user's document. Signing out removes the local copy; the cloud copy stays until the account is deleted. The other network call is the public quotes API.

## Docs
- `docs/Smart_Habit_Tracker_Study_Guide.pdf`: the study guide for the team. Architecture and flow diagrams, real screenshots, the code tree drawn as boxes, the requirement table, then every file and every block in plain words with a "why it matters" note.
- `docs/DOCUMENTATION.md`: short technical summary of the Firebase version.
- `docs/Smart_Habit_Tracker_Presentation.pptx`, `docs/Smart_Habit_Tracker_Documentation.pdf`, `docs/Smart_Habit_Tracker_Study_Guide.pdf`: slides, the project documentation and the study guide.
