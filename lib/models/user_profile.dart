/// The account created on first launch (Lecture 6: model the data).
/// It is stored locally with SharedPreferences, so no server is needed.
class UserProfile {
  final String firstName;
  final String lastName;
  final String contact; // phone number or email
  final double weightKg;
  final double heightCm;
  final String activityLevel;
  final int stepGoal;
  final List<String> categories;

  const UserProfile({
    required this.firstName,
    required this.lastName,
    required this.contact,
    required this.weightKg,
    required this.heightCm,
    required this.activityLevel,
    required this.stepGoal,
    required this.categories,
  });

  /// Body mass index = kg / (m * m).
  double get bmi {
    final m = heightCm / 100;
    return m <= 0 ? 0 : weightKg / (m * m);
  }

  String get bmiLabel {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  UserProfile copyWith({List<String>? categories}) => UserProfile(
        firstName: firstName,
        lastName: lastName,
        contact: contact,
        weightKg: weightKg,
        heightCm: heightCm,
        activityLevel: activityLevel,
        stepGoal: stepGoal,
        categories: categories ?? this.categories,
      );
}

const activityLevels = <String>['Low', 'Moderate', 'High'];
