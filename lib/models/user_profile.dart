/// The user's account (Lecture 6: model the data).
/// It lives in Cloud Firestore at users/{uid} and is cached locally as JSON,
/// so the dashboard can paint before the network answers.
class UserProfile {
  final String firstName;
  final String lastName;
  final String contact; // phone number or email typed by the user
  final String email; // the Firebase Authentication email
  final double weightKg;
  final double heightCm;
  final String activityLevel;
  final int stepGoal;
  final List<String> categories;
  /// Base64 profile picture. Firebase Storage needs the Blaze (paid) plan on a
  /// new project, so the avatar is stored in the Firestore document instead;
  /// see README "Where the profile photo is stored".
  final String? photo;

  const UserProfile({
    required this.firstName,
    required this.lastName,
    required this.contact,
    this.email = '',
    required this.weightKg,
    required this.heightCm,
    required this.activityLevel,
    required this.stepGoal,
    required this.categories,
    this.photo,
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

  String get fullName => '$firstName $lastName'.trim();

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    String? contact,
    String? email,
    double? weightKg,
    double? heightCm,
    String? activityLevel,
    int? stepGoal,
    List<String>? categories,
    String? photo,
  }) =>
      UserProfile(
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        contact: contact ?? this.contact,
        email: email ?? this.email,
        weightKg: weightKg ?? this.weightKg,
        heightCm: heightCm ?? this.heightCm,
        activityLevel: activityLevel ?? this.activityLevel,
        stepGoal: stepGoal ?? this.stepGoal,
        categories: categories ?? this.categories,
        photo: photo ?? this.photo,
      );

  Map<String, Object?> toMap() => {
        'firstName': firstName,
        'lastName': lastName,
        'contact': contact,
        'email': email,
        'weightKg': weightKg,
        'heightCm': heightCm,
        'activityLevel': activityLevel,
        'stepGoal': stepGoal,
        'categories': categories,
        'photo': photo,
      };

  factory UserProfile.fromMap(Map<String, Object?> map) => UserProfile(
        firstName: (map['firstName'] as String?) ?? '',
        lastName: (map['lastName'] as String?) ?? '',
        contact: (map['contact'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        weightKg: (map['weightKg'] as num?)?.toDouble() ?? 70,
        heightCm: (map['heightCm'] as num?)?.toDouble() ?? 170,
        activityLevel: (map['activityLevel'] as String?) ?? 'Moderate',
        stepGoal: (map['stepGoal'] as num?)?.toInt() ?? 8000,
        categories: (map['categories'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        photo: map['photo'] as String?,
      );
}

const activityLevels = <String>['Low', 'Moderate', 'High'];
