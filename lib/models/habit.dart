/// Habit data class (Lecture 6: "Model the data").
/// A habit is "done" when it was completed today; the done date is stored
/// so the status resets automatically on a new day.
class Habit {
  final int? id;
  final String title;
  final String description;
  final String category;
  final String frequency; // Daily / Weekly
  final String? doneOn; // yyyy-MM-dd of the last completion, or null

  const Habit({
    this.id,
    required this.title,
    this.description = '',
    required this.category,
    this.frequency = 'Daily',
    this.doneOn,
  });

  static String todayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// A daily habit is done when it was completed today.
  bool get isDoneToday => doneOn == todayKey();

  /// A weekly habit counts as done if it was completed on any day of the
  /// current week (Monday to Sunday), so ticking it once is enough.
  bool get isDoneThisWeek {
    final on = doneOn;
    if (on == null) return false;
    final done = DateTime.tryParse(on);
    if (done == null) return false;
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final nextMonday = monday.add(const Duration(days: 7));
    return !done.isBefore(monday) && done.isBefore(nextMonday);
  }

  /// What the screens show: the rule above picked by the frequency.
  bool get isDone => frequency == 'Weekly' ? isDoneThisWeek : isDoneToday;

  Habit copyWith({
    int? id,
    String? title,
    String? description,
    String? category,
    String? frequency,
    String? doneOn,
    bool clearDone = false,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      doneOn: clearDone ? null : (doneOn ?? this.doneOn),
    );
  }

  Habit withDone(bool done) =>
      done ? copyWith(doneOn: todayKey()) : copyWith(clearDone: true);

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'description': description,
        'category': category,
        'frequency': frequency,
        'done_on': doneOn,
      };

  factory Habit.fromMap(Map<String, Object?> map) => Habit(
        id: map['id'] as int?,
        title: map['title'] as String,
        description: (map['description'] as String?) ?? '',
        category: map['category'] as String,
        frequency: (map['frequency'] as String?) ?? 'Daily',
        doneOn: map['done_on'] as String?,
      );
}

/// Life categories used to group habits.
/// These are only the suggestions shown on the sign-up screen.
/// The user's own list is stored in the profile and can grow.
const habitCategories = <String>[
  'Religion',
  'Health',
  'Sports',
  'Food',
  'Study',
  'Work',
  'Relationships',
];

/// Ready-made habit ideas per category (used on the "pick habits" step).
const habitSuggestions = <String, List<String>>{
  'Religion': ['Pray on time', 'Read Quran', 'Morning adhkar'],
  'Health': ['Drink 2L of water', 'Sleep before 11 PM', 'Eat fruit'],
  'Sports': ['Walk 20 minutes', 'Workout', 'Stretch'],
  'Food': ['Eat breakfast', 'No sugary drinks', 'Cook at home'],
  'Study': ['Study 1 hour', 'Read 10 pages', 'Review lecture notes'],
  'Work': ['Plan the day', 'Finish one task', 'Inbox check'],
  'Relationships': ['Call family', 'Message a friend'],
};

const habitFrequencies = <String>['Daily', 'Weekly'];
