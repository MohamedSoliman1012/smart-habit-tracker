import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/models/user_profile.dart';

void main() {
  test('BMI is weight / height squared', () {
    const p = UserProfile(
      firstName: 'A',
      lastName: 'B',
      contact: 'a@b.co',
      weightKg: 75,
      heightCm: 178,
      activityLevel: 'Low',
      stepGoal: 8000,
      categories: ['Health'],
    );
    expect(p.bmi.toStringAsFixed(1), '23.7');
    expect(p.bmiLabel, 'Normal');
  });
}
