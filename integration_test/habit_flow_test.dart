// End-to-end flow used for the Firebase Test Lab run:
// onboarding -> add a habit -> restart the app -> the habit is still there.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_habit_tracker/main.dart';
import 'package:smart_habit_tracker/providers/habit_provider.dart';
import 'package:smart_habit_tracker/providers/quote_provider.dart';
import 'package:smart_habit_tracker/providers/settings_provider.dart';

/// Builds the app the same way main() does, so pumping it twice is the same as
/// killing and relaunching the app.
Widget buildApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => HabitProvider()..load()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
      ChangeNotifierProvider(create: (_) => QuoteProvider()..fetch()),
    ],
    child: const MyApp(),
  );
}

Future<void> settle(WidgetTester tester, {int seconds = 8}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboard, add a habit, restart, habit persists',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    // ---- 1. Onboarding ----
    expect(find.text('Create your account'), findsOneWidget,
        reason: 'first launch should open onboarding');

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(6));
    await tester.enterText(fields.at(0), 'Test');
    await tester.enterText(fields.at(1), 'User');
    await tester.enterText(fields.at(2), 'test@example.com');
    await tester.enterText(fields.at(3), '70');
    await tester.enterText(fields.at(4), '175');
    await tester.enterText(fields.at(5), '8000');
    await settle(tester, seconds: 2);

    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await settle(tester, seconds: 2);

    // ---- 2. Pick one category, finish onboarding ----
    final chips = find.byType(FilterChip);
    expect(chips, findsWidgets);
    await tester.tap(chips.first);
    await settle(tester, seconds: 2);
    await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
    await settle(tester, seconds: 6);

    expect(find.text('Smart Habit Tracker'), findsOneWidget,
        reason: 'finishing onboarding should land on the home screen');

    // ---- 3. Add a habit ----
    const habitName = 'Read 10 pages';
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add habit'));
    await settle(tester, seconds: 3);

    final formFields = find.byType(TextFormField);
    expect(formFields, findsWidgets);
    await tester.enterText(formFields.first, habitName);
    await settle(tester, seconds: 2);
    await tester.tap(find.widgetWithText(FilledButton, 'Save habit'));
    await settle(tester, seconds: 4);

    expect(find.text(habitName), findsWidgets,
        reason: 'the new habit should appear on the home screen');

    // ---- 4. Restart: fresh widget tree, fresh providers, same disk ----
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(buildApp());
    await settle(tester, seconds: 8);

    expect(find.text('Create your account'), findsNothing,
        reason: 'the saved account should skip onboarding after a restart');
    expect(find.text(habitName), findsWidgets,
        reason: 'the habit must still exist after a restart');
  });
}
