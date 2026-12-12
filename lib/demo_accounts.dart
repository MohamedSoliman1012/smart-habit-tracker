/// Demo accounts seeded in Firebase Authentication and Cloud Firestore by
/// scripts/seed_demo.js, so the app can be shown with real data straight away.
/// The same credentials are printed on the sign-in screen as a small hint.
class DemoAccount {
  const DemoAccount({
    required this.email,
    required this.password,
    required this.label,
    required this.description,
  });
  final String email;
  final String password;
  final String label;
  final String description;
}

const demoAccounts = <DemoAccount>[
  DemoAccount(
    email: 'demo@habittracker.app',
    password: 'demo1234',
    label: 'Demo account',
    description: '5 habits, 6 week streaks',
  ),
  DemoAccount(
    email: 'demo2@habittracker.app',
    password: 'demo1234',
    label: 'Second demo',
    description: 'Study and fitness focus',
  ),
];
