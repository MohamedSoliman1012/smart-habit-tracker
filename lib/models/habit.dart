import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// Habit data class (Lecture 6: "Model the data").
/// A habit is "done" when it was completed today; the done date is stored
/// so the status resets automatically on a new day.
///
/// Since the Firebase rebuild the habit lives in Cloud Firestore as a document
/// under users/{uid}/habits/{id}. [id] is the Firestore document id, [logs] is
/// the completion history (one key per day, "yyyy-MM-dd"), and the same object
/// is written to the local SQLite cache so the app still paints with no signal.
class Habit {
  final String? id;
  final String title;
  final String description;
  final String category;
  final String frequency; // Daily / Weekly
  final String? doneOn; // yyyy-MM-dd of the last completion, or null
  final DateTime? createdAt;
  /// Days this habit was completed: "yyyy-MM-dd" -> true.
  final Map<String, bool> logs;

  const Habit({
    this.id,
    required this.title,
    this.description = '',
    required this.category,
    this.frequency = 'Daily',
    this.doneOn,
    this.createdAt,
    this.logs = const {},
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
    String? id,
    String? title,
    String? description,
    String? category,
    String? frequency,
    String? doneOn,
    DateTime? createdAt,
    Map<String, bool>? logs,
    bool clearDone = false,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      doneOn: clearDone ? null : (doneOn ?? this.doneOn),
      createdAt: createdAt ?? this.createdAt,
      logs: logs ?? this.logs,
    );
  }

  Habit withDone(bool done) => done
      ? copyWith(doneOn: todayKey(), logs: {...logs, todayKey(): true})
      : copyWith(clearDone: true, logs: {...logs}..remove(todayKey()));

  // ------------------------------------------------------------- Firestore

  /// Fields stored in the Firestore document. `createdAt` and `updatedAt` are
  /// added by the repository with server timestamps, so an edit never moves a
  /// habit to the top of the list.
  Map<String, Object?> toFirestore() => {
        'title': title,
        'description': description,
        'category': category,
        'frequency': frequency,
        'doneOn': doneOn,
        'logs': logs,
      };

  factory Habit.fromFirestore(String id, Map<String, dynamic> data) {
    final raw = data['logs'];
    final logs = <String, bool>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value == true) logs[key.toString()] = true;
      });
    }
    return Habit(
      id: id,
      title: (data['title'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      category: (data['category'] as String?) ?? 'General',
      frequency: (data['frequency'] as String?) ?? 'Daily',
      doneOn: data['doneOn'] as String?,
      createdAt: _toDate(data['createdAt']),
      logs: logs,
    );
  }

  static DateTime? _toDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }

  // ------------------------------------------------------- local SQLite cache

  /// The cache row. The history map is stored as JSON text (Lecture 9:
  /// jsonEncode / jsonDecode), because SQLite has no map column.
  Map<String, Object?> toCacheMap() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'frequency': frequency,
        'done_on': doneOn,
        'created_at': createdAt?.millisecondsSinceEpoch,
        'logs': jsonEncode(logs),
      };

  factory Habit.fromCacheMap(Map<String, Object?> map) {
    Map<String, bool> logs = const {};
    final raw = map['logs'] as String?;
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        logs = {
          for (final entry in decoded.entries)
            if (entry.value == true) entry.key.toString(): true,
        };
      }
    }
    final millis = map['created_at'] as int?;
    return Habit(
      id: map['id'] as String?,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'General',
      frequency: (map['frequency'] as String?) ?? 'Daily',
      doneOn: map['done_on'] as String?,
      createdAt: millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis),
      logs: logs,
    );
  }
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
