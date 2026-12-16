import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/habit_provider.dart';
import 'providers/quote_provider.dart';
import 'providers/settings_provider.dart';
import 'services/analytics_service.dart';
import 'services/auth_service.dart';
import 'services/step_service.dart';
import 'screens/home_screen.dart';
import 'screens/sign_in_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase is initialised once, before any widget asks for a service
  // (Firebase Authentication, Cloud Firestore).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Usage events (sign in, sign up, habits, screen views). Started in the
  // background on purpose: analytics may be blocked or unavailable, and the
  // first frame must never wait for it or fail because of it.
  Analytics.instance.start();
  // On mobile Firestore keeps its own disk cache. On the web, IndexedDB
  // persistence keeps failing to take exclusive access ("Failed to obtain
  // exclusive access to the persistence layer"), which silently downgrades to
  // a memory cache and marks every snapshot as "from cache". The app's own
  // SQLite cache is the offline story on the web, so persistence is only
  // switched on where it actually works.
  if (!kIsWeb) {
    try {
      FirebaseFirestore.instance.settings =
          const Settings(persistenceEnabled: true);
    } catch (_) {
      // A platform that rejects the settings keeps its default cache.
    }
  }
  runApp(const HabitApp());
}

/// Lecture 7: provide the models above every widget that needs them.
class HabitApp extends StatelessWidget {
  const HabitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HabitProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
        ChangeNotifierProvider(create: (_) => QuoteProvider()..fetch()),
        // The step sensor is read for the whole life of the app, so the
        // dashboard card and the Sports tool always show the same count.
        ChangeNotifierProvider(create: (_) => StepService()..start()),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final dark = settings.darkMode;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Habit Tracker',
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
        ),
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
        ),
      ),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      // A soft colourful gradient behind every screen, so the glass cards
      // have something to blur (the "Liquid Glass" look).
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF06312C), Color(0xFF14213D), Color(0xFF1B3A4B)]
                : const [Color(0xFFB9F3E4), Color(0xFFD6E6FF), Color(0xFFFFE3F1)],
          ),
        ),
        child: child,
      ),
      home: const AuthGate(),
    );
  }
}

/// Decides what the user sees from the Firebase Authentication session:
/// signed out -> the sign-in screen, signed in -> their dashboard.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  User? _user;
  bool _settled = false;
  StreamSubscription<User?>? _sub;

  @override
  void initState() {
    super.initState();
    // The session Firebase already restored, if any, decides the first frame.
    _user = FirebaseAuth.instance.currentUser;
    _settled = _user != null;
    _sub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;
      setState(() {
        _user = user;
        _settled = true;
      });
    });
    // A sign-in that finished without the stream saying so still gets through.
    authRefreshTick.addListener(_rereadUser);
  }

  void _rereadUser() {
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _user = user;
      _settled = true;
    });
  }

  @override
  void dispose() {
    authRefreshTick.removeListener(_rereadUser);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_settled) {
      return const SplashScreen(message: 'Loading your account...');
    }
    final user = _user;
    if (user == null) return const SignInScreen();
    return SessionScope(uid: user.uid, child: const ProfileGate());
  }
}

/// Binds the providers to the signed-in user as soon as a session starts.
class SessionScope extends StatefulWidget {
  const SessionScope({super.key, required this.uid, required this.child});
  final String uid;
  final Widget child;

  @override
  State<SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<SessionScope> {
  late HabitProvider _habits;
  late SettingsProvider _settings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _habits = context.read<HabitProvider>();
    _settings = context.read<SettingsProvider>();
    _bind();
  }

  @override
  void didUpdateWidget(SessionScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) _bind();
  }

  void _bind() {
    _habits.start(widget.uid);
    _settings.bind(widget.uid);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Waits for the profile document, then shows the dashboard.
class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key});

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 10), () {
      if (mounted) setState(() => _timedOut = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    if (settings.profile != null) return const HomeScreen();
    if (!_timedOut) {
      return const SplashScreen(message: 'Loading your profile...');
    }
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              const Text(
                'We could not load your profile from the cloud.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small loading screen that keeps the gradient background.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.message = 'Loading...'});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.self_improvement,
                size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 12),
            Text(message),
          ],
        ),
      ),
    );
  }
}
