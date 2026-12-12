import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_habit_tracker/models/user_profile.dart';
import 'package:smart_habit_tracker/providers/habit_provider.dart';
import 'package:smart_habit_tracker/providers/settings_provider.dart';
import 'package:smart_habit_tracker/widgets/progress_card.dart';

void main() {
  testWidgets('progress card greets the user and shows the progress bar',
      (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => HabitProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ],
        child: const MaterialApp(home: Scaffold(body: ProgressCard())),
      ),
    );

    expect(find.text('Hello!'), findsOneWidget);
    expect(find.text('Add your first habit to get started.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  test('a profile without a photo still reports a BMI', () {
    const profile = UserProfile(
      firstName: 'Mohamed',
      lastName: 'S',
      contact: '01000000000',
      email: 'demo@habittracker.app',
      weightKg: 70,
      heightCm: 175,
      activityLevel: 'Moderate',
      stepGoal: 8000,
      categories: ['Health'],
    );
    expect(profile.bmiLabel, 'Normal');
    expect(profile.fullName, 'Mohamed S');
    final map = profile.toMap();
    expect(UserProfile.fromMap(map).email, 'demo@habittracker.app');
  });
}
