# Smart Habit Tracker: Documentation

Course: Mobile Programming, Fall 2026.

## Team

| ID | Name |
|---|---|
| 2405043 | Mohamed Khaled Abdelsalam Abdelghaffar Soliman |
| 2405127 | Abdelrahman Ashraf Ezzat Ahmed Barakat |
| 2405162 | Mahmoud Ayman Mohamed Mostafa El-Gendy |

Live web build: https://smart-habit-tracker-ms.web.app · Firebase project `mohamed-s-portfolio-5d3fa` (Spark plan).

## 1. Architecture

Flutter app, Provider for state, four layers:

- `models/`: `Habit`, `UserProfile`, `Quote`. Plain Dart classes with `toMap` / `fromMap` / `toJson`, plus the rules that belong to the data itself (done today, done this week, BMI).
- `services/` and `data/`: the outside world. `AuthService` (Firebase Authentication), `HabitRepository` and `UserRepository` (Cloud Firestore), `HabitDatabase` (the local SQLite cache), `SettingsService` and `DailyLogService` (SharedPreferences), `QuoteService` (HTTP + JSON), `PhotoService` (picker and validation).
- `providers/`: `HabitProvider`, `SettingsProvider`, `QuoteProvider` (`ChangeNotifier`). Widgets read them with `watch`, `read` and `select`.
- `screens/` and `widgets/`: the UI. No screen talks to Firestore directly.

Firebase is the platform layer: Authentication for the accounts, Cloud Firestore as the source of truth, Hosting for the web build. The only other network call is the public quotes API.

Startup: `main()` initialises Firebase, then `AuthGate` in `lib/main.dart` follows `authStateChanges()`. Signed out shows the sign-in screen, signed in wraps the app in `SessionScope(uid)` (which binds the providers to the user) and `ProfileGate` (which waits for the profile document, and gives up with a message after ten seconds).

## 2. Data

**Cloud Firestore is the source of truth.**

- `users/{uid}`: `firstName`, `lastName`, `contact`, `email`, `weightKg`, `heightCm`, `activityLevel`, `stepGoal`, `categories`, `photo` (base64, see section 6).
- `users/{uid}/habits/{habitId}`: `title`, `description`, `category`, `frequency`, `doneOn`, `logs` (a map of `yyyy-MM-dd` to `true`), plus `createdAt` and `updatedAt` written as server timestamps.

`HabitRepository.watch` returns `snapshots()`, so the list redraws when the data changes on any device. `setDone` writes the dotted path `logs.<day>`, which updates one key inside the map instead of replacing the whole history, so two devices ticking different days never overwrite each other.

**Security rules** (`firestore.rules`, published, not test mode): every read and write needs `request.auth.uid == uid`, so one account cannot touch another's tree. A profile needs a first name of 1 to 40 characters, at most 30 categories, and a photo that is either absent or a string under 700,000 characters. A habit needs a title of 1 to 120 characters, a category of at most 40, a `frequency` of exactly `Daily` or `Weekly`, and at most 4,000 history entries. The `reviews` collection used by the portfolio site on the same project keeps its own rules.

**Local cache** (`lib/data/habit_database.dart`): one table, `habits_cache`, keyed by the Firestore document id, with the history map stored as JSON text. It is painted on launch before the network answers, then replaced inside a transaction with every Firestore snapshot, so it is always a copy of the cloud and never a second source of truth. Schema version 3: the upgrade path creates the cache table and copies any rows from the old `habits` and `habit_logs` tables, so an install that predates Firebase keeps its habits. On the web the same API runs on a WebAssembly SQLite build.

The offline path differs by platform. On Android and iOS the Firestore SDK keeps its own disk cache, so a write made with no connection survives a restart and is sent later. On the web that SDK persistence is left off (IndexedDB kept failing to take exclusive access), so queued writes live as long as the tab does and the SQLite cache is what survives a reload. The app's offline banner is raised only by a stream error or a rejected write, never by a Firestore "from cache" snapshot, which is set routinely on the web even on a good connection.

**SharedPreferences**: `darkMode`, `showQuote`, `profileJson` (the cached profile), `lastQuoteJson`, `profilePhoto`, the per-day counters (`key:yyyy-MM-dd`) and `cloudSeeded:{uid}` (guards the one-time upload of habits that only existed in the old local database).

**REST**: `GET https://dummyjson.com/quotes/random` with a 10 second timeout, parsed into the `Quote` model. `QuoteProvider` exposes four states: loading, success, error with a retry button, and offline showing the last saved quote from SharedPreferences.

## 3. Screens and navigation

1. **Sign in** (`sign_in_screen.dart`): email and password, show/hide password, password reset by email, and the first demo account pre-filled with one tap. Firebase error codes become sentences (`AuthService.message`).
2. **Sign up** (`sign_up_screen.dart`): step 1 is the account form (names, phone or email, email, password of at least 6 characters, repeat, weight, height, step goal, activity level, optional photo); step 2 is the categories and the starter habits. Creating the account writes Firebase Authentication, then the profile and the starter habits to Firestore, and deletes the new user again if the profile write fails. Sign in and sign up open each other with `pushReplacement`, so Back never returns to a half-filled form.
3. **Home** (`home_screen.dart`): two tabs. Today holds the progress card, the BMI / step goal / activity cards, the weekly chart and badges, the quote card, the category filter, the sort menu, the search field and the habit list. Categories holds a table of totals, a grid of category cards and an add-category dialog. The selected category filter is lifted into `HomeScreen` so both tabs share it.
4. **Habit form** (`habit_form_screen.dart`): add or edit, with validators, a category dropdown, a frequency radio group and an "already done today" checkbox.
5. **Habit details** (`habit_details_screen.dart`): the habit, its streak, the last seven days, a done switch, and Edit / Delete.
6. **Category** (`category_screen.dart`): the tool for that category plus its habits.
7. **Settings** (`settings_screen.dart`): name, dark mode, quote on or off, the signed-in email, and sign out. Signing out asks first, stops the listeners, removes the local copy of the profile and the photo, and signs out of Firebase; the profile and the habits stay in Firestore.

Navigation is plain `Navigator.push` with typed results: the habit form pops a `Habit` and the caller writes it. The dashboard is not pushed at all; it appears when `AuthGate` sees a session.

## 4. Category tools

Religion: the five daily prayers as a checklist. Sports: the step counter. Health: water glasses out of 8. Food: healthy meals out of 3. Any custom category: a daily note. Counters are stored in SharedPreferences under a key that carries the date, so every new day starts from zero.

## 5. Step counter

Uses the `pedometer` plugin. The sensor reports steps since the phone booted, so the first reading of each day is saved as a baseline and today's steps are the difference. Android needs the ACTIVITY_RECOGNITION permission, requested at runtime with `permission_handler`; iOS needs `NSMotionUsageDescription` (declared). On the web, when the permission is refused, or when the stream errors, the card says so in one line and shows manual plus and minus buttons instead. The sensor has not been checked against a real walk yet.

## 6. Profile photo and privacy

The system photo picker is used, so the app needs no gallery permission. The picker resizes to at most 512 px and re-encodes at quality 85, which also strips EXIF data such as GPS location. `PhotoService.validate` then checks the extension, the size (2 MB), the file signature (a renamed text file is rejected) and a real decode through the image codec.

The photo is stored as base64 in the user's own Firestore document at `users/{uid}.photo`, with the rules rejecting anything of 700,000 characters or more, plus a copy in SharedPreferences for an instant avatar. Cloud Storage for Firebase needs the Blaze (paid) plan and this project stays on Spark, so the one small avatar per account lives in the database the app already uses, under the same per-user rules. Moving it to Storage later is one field: upload the bytes and keep a download URL instead.

## 7. Bonus features

- **Completion history.** `logs.<yyyy-MM-dd>` in each habit document, written with a dotted field path.
- **Streaks and badges.** `HabitProvider.streakOf`, `bestStreak`, total completions and badges at 3, 7, 30 days and 50 ticks.
- **Weekly overview.** `StatsCard`: a seven-day bar chart drawn with plain containers, no chart package.
- **Search and sort.** A search field and the `HabitSort` menu (newest, name, streak, unfinished) on the Today tab.
- **Weekly habits that behave weekly.** `Habit.isDone` picks `isDoneThisWeek` for weekly habits, so a weekly habit stays done until Sunday.
- **Offline cache.** The SQLite table above, painted first on launch.

## 8. Testing

`test/` holds 28 tests: 26 unit tests and 2 widget tests. They need no Firebase project, because the provider tests drive an in-memory SQLite database and a fake repository that behaves like Firestore (one snapshot per change, and it can be told to fail writes).

| File | Tests | What they check |
|---|---|---|
| `habit_test.dart` | 6 | Model round trips (cache map, Firestore map), done today, history on tick and un-tick, the weekly rule, `Quote.fromJson` |
| `habit_provider_test.dart` | 10 | Empty start, add, tick and un-tick, edit, remove, newest first, category filter, rollback of a failed write, repaint before the write, `stop()` |
| `habit_history_test.dart` | 6 | Streaks, a broken streak, a day not ticked yet, the seven-day counts, totals and badges, a cached snapshot is not "offline" |
| `photo_service_test.dart` | 3 | Wrong extension, a fake image, an oversized file |
| `user_profile_test.dart` | 1 | BMI and its label |
| `widget_test.dart` | 2 | The progress card on an empty account, and a profile map round trip |

There is no automated end-to-end test in the repository. The previous `integration_test/habit_flow_test.dart` asserted on the pre-Firebase onboarding screens ("Create your account", a "Next" button, a "Finish" button) and would fail against the current app, so it was removed rather than left looking like coverage. The flow it was meant to prove (create an account, add a habit, restart, the habit is still there) is still checked by hand; a device test written against the Firebase flow is the next step.

The APK workflow (`.github/workflows/build-apk.yml`) runs `flutter analyze` and `flutter test` before it builds the release APK, so a commit that breaks either does not produce an APK. The web build is produced locally and deployed to Firebase Hosting.

## 9. Known limits

- The iOS build needs a Mac with Xcode; no iOS binary has been produced.
- The step sensor has not been compared with a real walk, and two devices have not been watched syncing side by side.
- Offline writes across a restart have not been run on a device.
- The security rules have no emulator test; a negative test (one account reading another's habits) would be the right next step.
- No reminders or notifications yet.

## 10. Running the project

```
flutter pub get
flutter run                 # Android device or emulator
flutter run -d chrome       # web
flutter test                # the 28 tests in test/

flutter build web --release
firebase deploy --only firestore:rules,hosting
node scripts/seed_demo.js   # re-creates the two demo accounts
```

Demo account: `demo@habittracker.app` / `demo1234` (5 habits, 12-day streak, 37 ticks, 4 categories). The seed script creates real Firebase Authentication users and writes their data with each user's own ID token, so the writes go through the published rules exactly as the app would write them.
