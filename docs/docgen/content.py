# -*- coding: utf-8 -*-
"""Written content for the code documentation PDF.

Every entry is keyed by the block name produced by blocks.py. Each note answers
the three questions the tutor asks: what does this block do, how does it do it,
and why is it written that way.
"""

TITLE = "Smart Habit Tracker"
SUBTITLE = "Code documentation and study guide"
COURSE = "Mobile Programming, Fall 2026"
TEAM = [
    ("Team member", "Mohamed"),
    ("Team member", "Abdelrahman"),
    ("Team member", "Mahmoud"),
]

INTRO = """
This document explains the whole Smart Habit Tracker app, file by file and block by block.
It was written so that any team member can open it before a tutor discussion, find the part
being asked about, and explain what the code does, how it does it, and why it was written
that way.

The app is a Flutter application. It stores habits in SQLite, settings and small daily
counters in SharedPreferences, and fetches a daily quote from a REST API that returns JSON
which is parsed into a Dart model. It also has a sign-up flow, a dashboard, one tool per
life category, a photo picker with validation, dark mode and sign out.
"""

HOW_TO_USE = """
1. Start with "The brief, requirement by requirement" to see where each required item lives.
2. Use the code tree to find the file the tutor names.
3. In each file section, the code is shown in the order it appears in the file, and under
   every block there is a note: what it does, how it does it, why it is there.
4. The last chapter lists the questions a tutor usually asks, with the short answer and the
   file to open.
"""

ARCHITECTURE = """
The app uses three layers, and every file belongs to exactly one of them.

Data layer (lib/models, lib/data, lib/services). Models are plain Dart classes with
toMap/fromMap (SQLite) or fromJson (REST). HabitDatabase is the only file that talks SQL.
The services wrap one storage or network mechanism each: SettingsService and
DailyLogService for SharedPreferences, QuoteService for HTTP, PhotoService for the profile
photo.

State layer (lib/providers). Three ChangeNotifiers hold the state the screens need:
HabitProvider (habits plus their history), SettingsProvider (profile, dark mode, photo) and
QuoteProvider (loading / success / error for the network call). They are created once above
the MaterialApp with MultiProvider, so every screen reads the same objects.

UI layer (lib/screens, lib/widgets). Screens are pages with a Scaffold; widgets are the
smaller reusable pieces (habit row, glass card, progress card, stats card). Screens never
touch SQLite or SharedPreferences directly: they call a provider, and the provider calls the
service. That separation is why a storage change never breaks a screen.

The flow of one user action (ticking a habit) shows all three layers: the Checkbox in
HabitTile calls HabitProvider.setDone, the provider writes the habit row and the history row
through HabitDatabase, calls notifyListeners, and every widget that watched the provider
rebuilds with the new state.
"""

RUNNING = """
Requirements: Flutter 3.x with the Android toolchain, or Chrome for the web build.

    flutter pub get
    flutter run              # Android phone or emulator
    flutter run -d chrome    # web, useful on iPhone through Safari
    flutter test             # unit tests
    flutter analyze          # static analysis

Android needs the ACTIVITY_RECOGNITION permission for the step sensor; it is declared in
android/app/src/main/AndroidManifest.xml and requested at runtime.
"""

# path -> (one line purpose, {block name: note})
FILES = {}

FILES['lib/main.dart'] = ("Entry point. Starts Flutter, creates the three providers above the "
"whole app, builds the theme and decides which screen opens first.", {
 'main': "The program starts here. It calls WidgetsFlutterBinding.ensureInitialized() so the "
         "Flutter engine is ready before any plugin is used, then runApp with a MultiProvider "
         "that creates HabitProvider, SettingsProvider and QuoteProvider once. Each provider "
         "immediately starts loading its data with ..load() or ..fetch(). Why: the providers "
         "must live above MaterialApp so every screen shares the same instance and nothing is "
         "re-created on navigation.",
 'MyApp.build': "Builds MaterialApp: light and dark themes, the gradient background, and the "
                 "home screen chosen from the settings state (spinner, home or sign-up).",
 'MyApp': "The root widget. It watches SettingsProvider to read darkMode, builds MaterialApp "
          "with a light and a dark ThemeData, and a builder that paints the gradient behind "
          "every screen so the glass cards have something to blur. The home property picks "
          "the first screen: a spinner while settings are loading, HomeScreen if an account "
          "exists, OnboardingScreen if not. Why: this one boolean (hasAccount) is what makes "
          "the app open straight on the dashboard from the second launch onward.",
})

FILES['lib/models/habit.dart'] = ("The Habit data class plus the category and frequency lists. "
"One object = one row of the habits table.", {
 'Habit': "The model of one habit: id, title, description, category, frequency and doneOn "
          "(the date of the last completion, yyyy-MM-dd). It is immutable: every change "
          "returns a new object through copyWith. Why: immutable models make the provider's "
          "list safe to rebuild, and keeping only the last completion date means the daily "
          "reset needs no background job.",
 'Habit.todayKey': "Formats a DateTime as yyyy-MM-dd, with padLeft so months and days always "
                   "have two digits. Why: this exact string is the key used in SQLite, in the "
                   "history table and in SharedPreferences counters, so one format everywhere "
                   "means comparisons are simple string comparisons.",
 'Habit.isDoneToday': "True when doneOn equals today's key. This is the rule for daily habits.",
 'Habit.isDoneThisWeek': "True when the completion date falls between this week's Monday and "
                         "the next Monday. Why: a weekly habit should stay ticked all week "
                         "after one completion, and computing it from the stored date means no "
                         "extra table is needed.",
 'Habit.isDone': "The single getter the UI uses: it picks the weekly rule or the daily rule "
                 "from the frequency field. Why: screens never repeat that logic, so changing "
                 "the rule changes the whole app in one place.",
 'Habit.copyWith': "Returns a copy with the fields you pass, leaving the rest untouched. "
                   "clearDone exists because passing null cannot mean 'erase' when null also "
                   "means 'keep the old value'.",
 'Habit.withDone': "Shorthand used by the checkbox: sets doneOn to today or clears it.",
 'Habit.toMap': "Turns the object into the column names of the habits table. Why: sqflite "
                "works with maps, so the conversion lives in the model and the database file "
                "stays free of column knowledge.",
 'Habit.fromMap': "Rebuilds a Habit from a database row, with defaults for the nullable "
                  "columns so old rows never crash the app.",
 'habitCategories': "The suggested life categories shown on the sign-up screen. Why a constant: "
                    "they are only suggestions, the real list is stored per user in the profile.",
 'habitSuggestions': "Ready-made habit ideas per category, used on the second onboarding step "
                     "to fill the chips the user can pick from.",
 'habitFrequencies': "The two frequencies the form offers, Daily and Weekly.",
})

FILES['lib/models/user_profile.dart'] = ("The account created on first launch, stored in "
"SharedPreferences, plus the BMI calculation used by the dashboard.", {
 'UserProfile': "Holds the account fields: names, phone or email, weight, height, activity "
                "level, daily step goal and the chosen categories. It is stored as separate "
                "SharedPreferences keys, not as one JSON blob, because the settings screen "
                "reads and writes individual values.",
 'UserProfile.bmi': "Body mass index = weight / height in metres squared, guarded against a "
                    "zero height so the dashboard never divides by zero.",
 'UserProfile.bmiLabel': "Turns the BMI number into the word shown on the stats card "
                         "(Underweight, Normal, Overweight, Obese) using the standard bands.",
 'UserProfile.copyWith': "Returns a copy with a new category list. Used when the user adds a "
                         "category without touching the rest of the profile.",
 'activityLevels': "The three activity levels offered on the sign-up form.",
})

FILES['lib/models/quote.dart'] = ("The Dart model of the JSON returned by the quotes API.", {
 'Quote': "One quote: id, text and author. fromJson reads the three fields from the decoded "
          "map. Why a model at all: the brief requires converting JSON into a Dart object, and "
          "it keeps the rest of the app from touching raw maps.",
 'Quote.fromJson': "Maps the API's keys (quote, author, id) to the Dart field names. It casts "
                   "explicitly so a wrong type fails loudly instead of silently producing a "
                   "half-empty object.",
})

FILES['lib/data/habit_database.dart'] = ("The only file that writes SQL. One table for habits, "
"one for their history, plus the version-2 migration.", {
 'HabitDatabase': "A singleton wrapper around sqflite. It keeps one open Database, creates the "
                  "schema on first run and upgrades it later, and exposes plain methods "
                  "(insert, getAll, update, delete) so the provider never writes SQL itself. "
                  "Why a singleton: opening the database file twice would be wasteful and can "
                  "corrupt state, so the app shares one connection.",
 'HabitDatabase.useDatabase': "Lets tests (and any other platform) hand in an already-open "
                              "database, which is how the unit tests run the real SQL against "
                              "an in-memory database instead of mocking it.",
 'HabitDatabase.database': "Returns the open database, opening it the first time. On web "
                           "sqflite cannot run, so the code picks the WebAssembly "
                           "implementation (databaseFactoryFfiWeb) and stores the file under a "
                           "plain name; on a phone it uses the normal factory and the "
                           "application databases folder. Why: the same API then works in the "
                           "browser and on Android without a second code path in the screens.",
 'HabitDatabase.createSchema': "Creates both tables on a fresh install: habits with the six "
                               "columns, and habit_logs for the history.",
 'HabitDatabase.upgradeSchema': "Runs when an existing install opens the database at a higher "
                                "version. Version 2 only adds the history table, so that is "
                                "all it does. Why: users who already had the app must not lose "
                                "their habits when the schema changes.",
 'HabitDatabase._createLogTable': "The history table: one row per habit per completed day, "
                                  "with (habit_id, date) as the primary key so the same day "
                                  "can never be counted twice, and IF NOT EXISTS so the "
                                  "upgrade is safe to run.",
 'HabitDatabase.insert': "Inserts a habit and returns the new row id. The id key is removed "
                         "from the map first because SQLite assigns it.",
 'HabitDatabase.getAll': "Reads every habit, newest first. The rows are mapped to Habit "
                         "objects with Habit.fromMap.",
 'HabitDatabase.update': "Writes a habit back, matched by id.",
 'HabitDatabase.delete': "Deletes one habit row by id.",
 'HabitDatabase.deleteAll': "Empties both tables. Used by sign out, so the next person who "
                            "opens the app starts from the sign-up screen with no leftovers.",
 'HabitDatabase.setLog': "Records or removes one completion. Inserting with ConflictAlgorithm"
                         ".ignore makes ticking twice harmless, and the delete branch is how "
                         "unticking removes the day from the history.",
 'HabitDatabase.getLogs': "Reads the whole history once and groups it into a map of habit id "
                          "to the set of days. Why load everything: the app is personal and "
                          "small, and one query keeps the streak maths pure Dart.",
 'HabitDatabase.deleteLogsFor': "Removes the history of one habit, called when that habit is "
                                "deleted so no orphan rows stay behind.",
})

FILES['lib/providers/habit_provider.dart'] = ("The state of the habit list and its history: "
"loading, CRUD, done/undone, streaks, weekly counts and badges.", {
 'HabitProvider': "A ChangeNotifier that owns the habit list and the history map. Every screen "
                  "reads it with context.watch and calls its methods to change data; after "
                  "each change it calls notifyListeners so the UI rebuilds. Why a provider and "
                  "not setState: the list is needed by the home tab, the category screens and "
                  "the details screen, so the state has to live above all of them.",
 'HabitProvider.load': "Loads habits and history together, with a loading flag and an error "
                       "message. Why both flags: the UI shows a spinner while loading and a "
                       "retry button if SQLite fails, which is the state handling the course "
                       "asks for.",
 'HabitProvider.byCategory': "Filters the list by category, or returns everything when the "
                             "filter is null.",
 'HabitProvider.add': "Inserts a habit, puts the returned row at the top of the list, and if "
                      "the form already marked it done, writes the history row too, so the "
                      "streak and the chart include it immediately.",
 'HabitProvider.edit': "Updates the row in SQLite and replaces the object in the list at the "
                       "same position, so the list does not jump around after an edit.",
 'HabitProvider.remove': "Deletes the habit and its history, then removes it from both "
                         "in-memory structures.",
 'HabitProvider.setDone': "The Done / Not Done action. It writes the habit row through edit "
                          "(which is what the list shows) and the history row through setLog "
                          "(which is what the streaks and chart use), then notifies. Why two "
                          "writes: one is the current state, the other is the record of the "
                          "day, and the app needs both.",
 'HabitProvider.clearAll': "Empties habits, history and the database for sign out.",
 'HabitProvider.logsFor': "The set of days one habit was completed. Returns an empty set "
                          "instead of null so callers never null-check.",
 'HabitProvider.streakOf': "Counts consecutive days back from today. If today is not ticked "
                           "yet it starts from yesterday, so a streak is not lost just because "
                           "the user opened the app in the morning. The loop walks back one day "
                           "at a time while the set contains that day.",
 'HabitProvider.bestStreak': "The highest streak of any habit, used for the badges.",
 'HabitProvider.lastDays': "The number of habits completed on each of the last seven days, "
                           "oldest first. The chart widget turns these numbers into bar "
                           "heights.",
 'HabitProvider.totalCompletions': "Every completion ever recorded, shown under the chart.",
 'HabitProvider.badges': "Milestone labels derived from the best streak and the total: three "
                         "days, one week, one month, fifty ticks. Why derived and not stored: "
                         "no extra state can get out of sync.",
})

FILES['lib/providers/quote_provider.dart'] = ("State of the daily quote: loading, success, "
"error, plus retry.", {
 'QuoteStatus': "The three states of a network request. An enum instead of booleans because "
                "only one of them can be true at a time.",
 'QuoteProvider': "Calls QuoteService and keeps the last quote, the status and an error "
                  "message. Why a separate provider: the quote is independent of the habits, "
                  "so a failed request must not disturb the rest of the screen.",
 'QuoteProvider.fetch': "Sets loading, awaits the service, and stores either the quote or a "
                        "friendly error, then notifies. The screen shows a retry button when "
                        "the status is error.",
})

FILES['lib/providers/settings_provider.dart'] = ("The account, the photo and the preferences "
"(dark mode, quote on/off), read from and written to SharedPreferences.", {
 'SettingsProvider': "Holds everything that is not a habit: the profile, the photo bytes, "
                     "dark mode, the user name and the quote switch. It also exposes hasAccount, "
                     "which main.dart uses to decide the first screen.",
 'SettingsProvider.load': "Reads every preference once at startup and sets loaded = true. "
                          "Why the flag: the app must not flash the sign-up screen before the "
                          "stored account has been read.",
 'SettingsProvider.setDarkMode': "Updates the field, notifies first, then saves. Why notify "
                                 "before saving: the UI flips immediately and the disk write "
                                 "happens behind it.",
 'SettingsProvider.setUserName': "Trims and saves the display name, used by the settings "
                                 "screen.",
 'SettingsProvider.setShowQuote': "Turns the daily quote card on or off and remembers it.",
 'SettingsProvider.createAccount': "Called when the sign-up form is submitted: stores the "
                                   "profile, sets the name and notifies, which makes "
                                   "hasAccount true and main.dart swaps to the home screen.",
 'SettingsProvider.addCategory': "Adds a category to the profile if it is not already there "
                                 "(case-insensitive), then saves the profile.",
 'SettingsProvider.setPhoto': "Keeps the validated photo bytes in memory and saves or deletes "
                              "the file through PhotoService.",
 'SettingsProvider.signOut': "Clears the account and the photo. Because hasAccount becomes "
                             "false, the app returns to the sign-up screen without any "
                             "navigation call.",
})

FILES['lib/services/settings_service.dart'] = ("SharedPreferences keys in one place: dark mode, "
"name, quote switch and the profile fields.", {
 'SettingsService': "Wraps SharedPreferencesAsync. Every key name is a private constant here, "
                    "so no other file can typo a key. Why async: the plugin reads from disk, "
                    "and the async API avoids blocking the first frame.",
 'SettingsService.getDarkMode': "Reads the dark mode flag, defaulting to false on a fresh "
                                "install.",
 'SettingsService.setDarkMode': "Saves the dark mode flag.",
 'SettingsService.getUserName': "Reads the stored display name.",
 'SettingsService.setUserName': "Saves the display name.",
 'SettingsService.getShowQuote': "Reads the quote switch, defaulting to true.",
 'SettingsService.setShowQuote': "Saves the quote switch.",
 'SettingsService.getProfile': "Rebuilds the profile from individual keys. If firstName is "
                               "missing it returns null, which is how the app knows the "
                               "account was never created.",
 'SettingsService.saveProfile': "Writes every profile field. Numbers are stored as ints "
                                "because SharedPreferences has no double setter.",
 'SettingsService.clearAccount': "Removes every key but keeps dark mode, so signing out does "
                                 "not flash a white screen at night.",
})

FILES['lib/services/daily_log_service.dart'] = ("Per-day counters for the category tools "
"(prayers, water, meals, steps, notes).", {
 'DailyLogService': "Stores small numbers and short lists under a key that includes the date, "
                    "for example water:2026-12-05. Why the date in the key: every new day "
                    "starts from zero without any reset code running.",
 'DailyLogService._key': "Builds that dated key from the name and today's date.",
 'DailyLogService.getCount': "Reads today's counter, 0 if it was never set.",
 'DailyLogService.setCount': "Writes today's counter, clamping negatives to zero.",
 'DailyLogService.getList': "Reads today's list, used by the prayers checklist and the daily "
                            "note.",
 'DailyLogService.setList': "Writes today's list.",
})

FILES['lib/services/quote_service.dart'] = ("The REST client: one GET request and JSON decoding.", {
 'QuoteService': "Holds the http.Client and the endpoint. The client is injectable so a test "
                 "can pass a fake one instead of hitting the network.",
 'QuoteService.fetchRandomQuote': "Sends GET to the DummyJSON random quote endpoint with a ten "
                                  "second timeout, checks for status 200, decodes the body with "
                                  "jsonDecode and returns Quote.fromJson. Any other status "
                                  "throws, which the provider turns into the error state. Why "
                                  "a timeout: without one a dead network leaves the card "
                                  "spinning forever.",
})

FILES['lib/screens/onboarding_screen.dart'] = ("First-launch flow in two steps: the account form, "
"then choosing categories and starter habits.", {
 'OnboardingScreen': "A two-step page. Step 0 is the account form, step 1 is the category and "
                     "habit picker. One StatefulWidget holds both steps and a single _step "
                     "counter decides which is built. Why one screen instead of two pages: the "
                     "user can go back from step 1 to step 0 without losing what was typed.",
 '_OnboardingScreenState': "The state of the flow: controllers for the six fields, the chosen "
                           "activity level, the photo bytes, the selected categories and the "
                           "chosen habits, plus the saving flag.",
 '_OnboardingScreenState.dispose': "Disposes the controllers so the text editing resources are "
                                   "released when the screen is gone.",
 '_OnboardingScreenState._required': "Validator for the name fields: empty is an error, "
                                     "otherwise null (valid).",
 '_OnboardingScreenState._validateContact': "Accepts either a phone number (7 to 15 digits, "
                                            "allowing + and spaces) or an email. Why one field "
                                            "for both: the brief asks for phone or email, so "
                                            "the validator tries both patterns.",
 '_OnboardingScreenState._validateNumber': "Shared validator for weight, height and step goal: "
                                           "must parse as a number and sit inside the given "
                                           "range, with the field name in the message.",
 '_OnboardingScreenState._pickPhoto': "Opens the photo picker through PhotoService, shows an "
                                      "error message if the file is rejected, and stores the "
                                      "bytes for the avatar preview.",
 '_OnboardingScreenState._next': "Moves from step 0 to step 1, but only after the form "
                                 "validates, so the user cannot skip the account fields.",
 '_OnboardingScreenState._addCategory': "Dialog that adds a custom category to the list, "
                                        "ignoring empty and duplicate names.",
 '_OnboardingScreenState._finish': "Creates the habits the user picked (keeping only those "
                                   "whose category is still selected), saves the photo, then "
                                   "creates the account. Saving the account is the last step "
                                   "because that is what flips hasAccount and moves the app "
                                   "to the home screen.",
 '_OnboardingScreenState.build': "The Scaffold with the app bar, the step title and the "
                                 "current step body, centred and width-limited so the form does "
                                 "not stretch on tablets.",
 '_OnboardingScreenState._accountStep': "The form itself: hero image, greeting, avatar, the six "
                                        "TextFormFields, the activity level radios and the Next "
                                        "button. It is a ListView so it scrolls on small phones "
                                        "and the keyboard does not cover a field.",
 '_OnboardingScreenState._field': "Builds one labelled TextFormField with an icon, the right "
                                  "keyboard type and autovalidation as the user types. Why a "
                                  "helper: the six fields differ only in label, icon, validator "
                                  "and keyboard.",
 '_OnboardingScreenState._habitsStep': "The second step: category chips (plus Add category), "
                                       "the suggested habits for every selected category, and "
                                       "the Finish button, which stays disabled until at least "
                                       "one category is chosen.",
})

FILES['lib/screens/home_screen.dart'] = ("The dashboard. Two tabs: Today (progress, stats, quote, "
"searchable habit list) and Categories (totals table plus a grid).", {
 'HomeScreen': "The screen with the TabBar and the floating Add habit button. It owns the "
               "selected category so both tabs agree on the filter (state lifted up).",
 '_HomeScreenState': "Holds the category filter and the navigation calls.",
 '_HomeScreenState._setCategory': "Updates the filter; setState rebuilds both tabs.",
 '_HomeScreenState._addHabit': "Pushes the habit form and waits for the Habit it returns. If "
                               "the form was cancelled the result is null and nothing happens; "
                               "otherwise the habit is saved and a snackbar confirms it. Why "
                               "the pop-with-result pattern: the form does not need to know "
                               "where the data goes.",
 '_HomeScreenState.build': "Builds the Scaffold, the glass app bar with the settings button and "
                           "the two tabs, and the floating action button.",
 'HabitSort': "The four orderings the list offers: newest, name, longest streak, unfinished "
              "first.",
 'TodayTab': "The first tab. It is stateful because it owns the search text and the chosen "
             "sort.",
 '_TodayTabState': "Holds the query and the sort mode.",
 '_TodayTabState._visible': "Applies the category filter, then the search filter (title, "
                            "description or category contains the query, case-insensitive), "
                            "then the chosen sort. Why in one method: the list is built from a "
                            "single source, so the order and the filter can never disagree.",
 '_TodayTabState.build': "Shows a spinner while loading, an error with a retry button on "
                         "failure, otherwise a scrollable list: progress card, stats cards, "
                         "quote, category dropdown, sort menu, search field and the habit rows. "
                         "Pull to refresh reloads habits and the quote.",
 '_DismissibleHabit': "One swipeable habit row.",
 '_DismissibleHabit.build': "Wraps the habit tile in a Dismissible with a red delete "
                            "background. A confirmation dialog runs before the swipe completes, "
                            "and after the delete a snackbar offers Undo, which re-adds the "
                            "same habit. Why confirm: an accidental swipe would otherwise lose "
                            "the habit and its history.",
 'CategoriesTab': "The second tab: a Table of totals, an Add category button and a GridView of "
                  "category cards whose column count depends on the screen width.",
 'CategoriesTab.build': "Builds that table, button and grid. The grid uses shrinkWrap inside a "
                        "ListView so it scrolls with the page.",
 '_CategoryCard': "One card in the grid.",
 '_CategoryCard.build': "Shows the category icon, the done / total counts and a progress bar. "
                        "Tapping it plays the tap feedback and opens the category screen.",
 'Future': "The Add category dialog: a small AlertDialog with one TextField that returns the "
           "typed name, which is then saved through SettingsProvider.addCategory.",
})

FILES['lib/screens/category_screen.dart'] = ("One screen per category, with a tool that fits the "
"category and the habits that belong to it.", {
 'CategoryScreen': "Builds the page for one category name and picks the tool: Religion shows the "
                   "prayers, Sports the step counter, Health the water counter, Food the meal "
                   "counter and anything custom a daily note. Why a switch on the name: the "
                   "brief asks each category to have its own real function, and a switch keeps "
                   "that mapping readable in one place.",
 'CategoryScreen._tool': "The switch that returns the right tool widget, passing the step goal "
                         "from the profile to the Sports tool.",
 'CategoryScreen.build': "The Scaffold for one category: the tool card on top, then the "
                         "category's habits as tiles that open the details screen.",
 '_CounterTool': "A reusable counter card: title, icon, target and unit.",
 '_CounterToolState': "Reads today's count from DailyLogService when the screen opens.",
 '_CounterToolState.initState': "Loads the saved count after the first frame, guarded by "
                               "mounted so a quick back-press cannot set state on a dead widget.",
 '_CounterToolState._change': "Clamps the count to a sane range, updates the UI and saves it.",
 '_CounterToolState.build': "Shows the count, a progress bar against the target and the plus "
                            "and minus buttons.",
 '_PrayerTool': "The Religion tool: the five daily prayers as checkboxes.",
 '_PrayerToolState': "Keeps the list of prayers already ticked today.",
 '_PrayerToolState.initState': "Loads today's list from SharedPreferences.",
 '_PrayerToolState._toggle': "Adds or removes one prayer and saves the list.",
 '_PrayerToolState.build': "Renders the five CheckboxListTiles and the x / 5 counter.",
 '_NoteTool': "The tool for custom categories: a free-text note saved per day.",
 '_NoteToolState': "Holds the controller and the storage key built from the category name.",
 '_NoteToolState.initState': "Loads the note that was saved earlier today.",
 '_NoteToolState.dispose': "Disposes the controller.",
 '_NoteToolState.build': "A multiline TextField with a save button that writes the note and "
                         "confirms with a snackbar.",
 '_StepTool': "The Sports tool: a real step counter with a manual fallback.",
 '_StepToolState': "Keeps the step count, the sensor subscription and a status line that tells "
                   "the user whether the numbers come from the sensor or from the buttons.",
 '_StepToolState.initState': "Starts the tool as soon as the card is created.",
 '_StepToolState._start': "Reads today's stored steps, then on web stops with a manual-mode "
                          "message. On a phone it requests the ACTIVITY_RECOGNITION permission "
                          "and subscribes to Pedometer.stepCountStream. If permission is "
                          "refused or the device has no sensor, it falls back to manual mode "
                          "instead of failing.",
 '_StepToolState._setStatus': "Updates the status line, guarded by mounted.",
 '_StepToolState._onStep': "The sensor callback. The sensor reports steps since boot, so the "
                           "first reading of the day is stored as a baseline and subtracted "
                           "from every later reading; that difference is today's steps, saved "
                           "to SharedPreferences each time.",
 '_StepToolState._change': "The manual fallback: adds or removes 500 steps and saves.",
 '_StepToolState.dispose': "Cancels the sensor subscription so the stream does not keep the "
                           "screen alive.",
 '_StepToolState.build': "Shows the steps against the goal, a progress bar, the status line and, "
                         "when the sensor is not delivering, the manual buttons.",
})

FILES['lib/screens/habit_form_screen.dart'] = ("The add / edit habit form with validation.", {
 'HabitFormScreen': "The page. It takes an optional Habit: null means add, an object means "
                    "edit, and the same form serves both.",
 '_HabitFormScreenState': "Holds the form key, the controllers, the chosen category, frequency "
                          "and done-today flag.",
 '_HabitFormScreenState.initState': "Pre-fills every field from the habit being edited, so "
                                    "editing starts from the current values.",
 '_HabitFormScreenState.dispose': "Disposes the controllers.",
 '_HabitFormScreenState._validateTitle': "The title validator: required, and at least three "
                                         "characters. Why a custom message: the tutor sees "
                                         "validation behaviour straight from this function.",
 '_HabitFormScreenState._save': "Validates the form, checks that a category was chosen, builds "
                                "the Habit (keeping the old done date when editing) and pops "
                                "with it as the result. The screen that pushed the form decides "
                                "what to do with the object.",
 '_HabitFormScreenState.build': "The form: title, description with a 120 character limit, "
                                "category dropdown, frequency radios, an already-done checkbox "
                                "and the save button.",
})

FILES['lib/screens/habit_details_screen.dart'] = ("Read-only summary of one habit with edit, "
"delete, streak and the last seven days.", {
 '_WeekHistory': "Seven circles, one per day, filled when the habit was completed that day.",
 '_WeekHistory.build': "Compares each of the last seven date keys with the history set and "
                       "draws a filled or empty circle plus the weekday letter.",
 '_WeekHistory._letter': "Turns a weekday number into M, T, W, T, F, S, S.",
 'HabitDetailsScreen': "The page. It looks the habit up in the provider by id instead of taking "
                       "the object, so it always shows the current version after an edit.",
 'HabitDetailsScreen.build': "Shows the icon, title, chips (category, frequency, streak), the "
                             "description, the week history and a switch for done today. If the "
                             "habit was deleted while this page was open, it shows a friendly "
                             "message instead of crashing.",
 'HabitDetailsScreen._edit': "Pushes the form in edit mode, saves the returned habit and "
                             "confirms with a snackbar.",
 'HabitDetailsScreen._delete': "Asks for confirmation, deletes through the provider, closes the "
                               "page and shows a snackbar. The messenger is captured before the "
                               "await so the snackbar still works after this screen is gone.",
})

FILES['lib/screens/settings_screen.dart'] = ("Preferences: dark mode, display name, quote switch "
"and sign out.", {
 'SettingsScreen': "The settings page with a small form for the name.",
 '_SettingsScreenState': "Holds the name controller and the form key.",
 '_SettingsScreenState.initState': "Fills the name field with the stored name.",
 '_SettingsScreenState.dispose': "Disposes the controller.",
 '_SettingsScreenState._saveName': "Validates and saves the display name, then confirms with a "
                                   "snackbar.",
 '_SettingsScreenState.build': "Lists the switches (dark mode, quote), the name form and the "
                               "sign out button.",
 '_SettingsScreenState._signOut': "Confirms first, then clears habits and the account. Why a "
                                  "confirmation dialog: signing out deletes the account and the "
                                  "habits stored on the device, and that cannot be undone.",
})

FILES['lib/services/photo_service.dart'] = ("The profile photo: picking, validating, saving and "
"loading, with no upload anywhere.", {
 'PhotoResult': "A small result object: either the bytes or an error message, so the caller "
                "gets one value and does not need try/catch.",
 'PhotoService': "Owns the photo work. It validates before saving and stores the bytes in the "
                 "app documents folder, not in SharedPreferences, because images do not belong "
                 "in key-value storage.",
 'PhotoService.load': "Reads the saved photo file if it exists, otherwise returns null.",
 'PhotoService.save': "Writes the bytes to photo.jpg.",
 'PhotoService.remove': "Deletes the file if it exists.",
 'PhotoService.pick': "Opens the system photo picker and passes the chosen file through "
                      "validate, so the caller only sees a valid image or an error.",
 'PhotoService.validate': "The security check, in order: the file size limit, the extension "
                          "check, the magic-byte signature check (so a renamed text file is "
                          "rejected), the decode check, then a resize and re-encode to 512 px "
                          "which also strips EXIF data such as the location. Why: it proves the "
                          "bytes really are an image and keeps private metadata out of the "
                          "stored copy.",
 'PhotoService._hasImageSignature': "Compares the first bytes of the file with the known "
                                    "signatures of JPEG, PNG and GIF. A file cannot fake this "
                                    "by changing its extension.",
})

FILES['lib/services/sound.dart'] = ("Tap feedback used across the app.", {
 'tapFeedback': "Plays the system click and a light haptic. Why the system services instead of "
                "an audio package: no asset files, no extra permission, and it respects the "
                "phone's silent mode.",
})

FILES['lib/widgets/glass_card.dart'] = ("The glass look: a blurred, translucent, bordered card "
"used by almost every panel.", {
 'GlassCard': "Wraps any child in a rounded ClipRRect plus a BackdropFilter blur, then paints a "
              "translucent white fill and a light border. Why: this is what gives the app the "
              "liquid-glass appearance, and doing it once means every panel looks the same.",
 'GlassCard.build': "Reads the brightness from the theme so the fill and border are stronger in "
                    "light mode and softer in dark mode, then builds the blurred container.",
})

FILES['lib/widgets/glass_app_bar.dart'] = ("A frosted app bar so scrolled content never slides "
"under the title.", {
 'glassAppBar': "Builds an AppBar with a transparent background and a blurred, translucent "
                "overlay behind it. Why: the app bars are transparent so the gradient shows "
                "through, and without the blur the list text used to slide visibly under the "
                "title.",
})

FILES['lib/widgets/habit_tile.dart'] = ("One habit row, plus the category icon mapping.", {
 'HabitTile': "A ListTile with the category icon, the title (struck through when done), chips "
              "for category, frequency and streak, and a Checkbox that calls "
              "HabitProvider.setDone. Why the checkbox here: Done / Not Done is a required "
              "feature and should be one tap from the list.",
 'HabitTile.build': "Builds the tile and reads the current streak so a habit with two or more "
                    "days shows a flame chip.",
 'categoryIcon': "Maps a category name to an icon, with a sensible default for custom "
                 "categories. Why a function: the icon is needed in several widgets, and one "
                 "mapping keeps them consistent.",
})

FILES['lib/widgets/profile_avatar.dart'] = ("The circular avatar that shows the photo or an icon.", {
 'ProfileAvatar': "Shows the photo bytes when there are any and a person icon otherwise.",
 'ProfileAvatar.build': "Clips the image into a circle with a coloured ring, so the dashboard and "
                        "the sign-up preview look identical.",
})

FILES['lib/widgets/progress_card.dart'] = ("The greeting card with today's progress.", {
 'ProgressCard': "Shows the avatar, a greeting with the user's first name, the done / total line "
                 "and a progress bar with a percentage.",
 'ProgressCard.build': "Watches HabitProvider for the counts and selects only the user name from "
                       "SettingsProvider, so this card does not rebuild when unrelated settings "
                       "change.",
})

FILES['lib/widgets/quote_card.dart'] = ("The daily quote card with its three states.", {
 'QuoteCard': "Shows the quote, its author, a refresh button, and a retry button when the "
              "request failed. It hides itself when the user turned the quote off in settings.",
 'QuoteCard.build': "Switches on QuoteStatus: a spinner while loading, the error message with "
                    "retry on failure, the quote text when it succeeded.",
})

FILES['lib/widgets/stats_card.dart'] = ("The weekly summary: a seven-day bar chart, the streak and "
"the badges.", {
 'StatsCard': "Shows the last seven days as bars, the best streak, the total ticks and any "
              "earned badges.",
 'StatsCard.build': "Reads the counts from HabitProvider.lastDays, finds the tallest day so the "
                    "bars can be scaled, and builds one _Bar per day. Why scale by the maximum: "
                    "the chart then uses the full height whatever the user's habit count is.",
 'StatsCard._weekdayLetter': "Turns each of the seven dates into its weekday letter for the "
                             "axis label.",
 '_Bar': "One bar of the chart.",
 '_Bar.build': "Draws the count, an AnimatedContainer whose height is proportional to that day, "
               "and the weekday letter. Empty days keep a 4-pixel stub so the axis stays "
               "readable. Why AnimatedContainer: the bars grow into place when the data "
               "changes instead of jumping.",
})

FILES['lib/widgets/stats_row.dart'] = ("Three small cards with BMI, daily step goal and activity "
"level.", {
 'StatsRow': "Reads the profile and shows the three numbers, or nothing at all when there is no "
             "profile.",
 'StatsRow.build': "Lays out three equal cards in a Row.",
 '_StatCard': "One of the three cards.",
 '_StatCard.build': "Expanded, so the three share the width equally, with an icon, the value and "
                    "a small label.",
})
