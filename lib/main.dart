import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/habit_provider.dart';
import 'providers/quote_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Lecture 7: provide the models above every widget that needs them.
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HabitProvider()..load()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
        ChangeNotifierProvider(create: (_) => QuoteProvider()..fetch()),
      ],
      child: const MyApp(),
    ),
  );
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
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent),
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
      // First launch: create the account. Later launches go straight home.
      home: !settings.loaded
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : settings.hasAccount
              ? const HomeScreen()
              : const OnboardingScreen(),
    );
  }
}
