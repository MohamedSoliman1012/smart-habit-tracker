import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/habit.dart';

/// One Firestore snapshot: the habits plus whether they came from the device
/// cache (offline) instead of the server.
class HabitSnapshot {
  const HabitSnapshot({
    required this.habits,
    required this.fromCache,
    required this.pendingWrites,
  });
  final List<Habit> habits;
  final bool fromCache;
  final bool pendingWrites;
}

/// Cloud Firestore as the source of truth for habits.
/// Path: users/{uid}/habits/{habitId}. The stream is real-time: every device
/// signed in to the account sees the same list, and writes made offline are
/// queued by the SDK and sent when the connection comes back.
class HabitRepository {
  HabitRepository({FirebaseFirestore? firestore})
      // ignore: prefer_initializing_formals
      : _firestore = firestore;
  final FirebaseFirestore? _firestore;

  /// Created on first use, so a test can subclass this repository without a
  /// running Firebase app.
  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _habits(String uid) =>
      _db.collection('users').doc(uid).collection('habits');

  Stream<HabitSnapshot> watch(String uid) => _habits(uid).snapshots().map(
        (snap) => HabitSnapshot(
          habits: snap.docs
              .map((doc) => Habit.fromFirestore(doc.id, doc.data()))
              .toList(),
          fromCache: snap.metadata.isFromCache,
          pendingWrites: snap.metadata.hasPendingWrites,
        ),
      );

  Future<String> add(String uid, Habit habit) async {
    final ref = _habits(uid).doc();
    await ref.set({
      ...habit.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(String uid, Habit habit) async {
    final id = habit.id;
    if (id == null) return;
    await _habits(uid).doc(id).update({
      ...habit.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String uid, String habitId) =>
      _habits(uid).doc(habitId).delete();

  /// Mark a habit done / not done for [day] ("yyyy-MM-dd"). The history map is
  /// updated with a dotted field path so two devices ticking different days
  /// never overwrite each other's history.
  Future<void> setDone(String uid, String habitId, String day, bool done) =>
      _habits(uid).doc(habitId).update({
        'doneOn': done ? day : null,
        'logs.$day': done ? true : FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Upload habits that only existed in the old local database (one-time
  /// migration for an install that predates Firebase).
  Future<void> addAll(String uid, List<Habit> habits) async {
    if (habits.isEmpty) return;
    final batch = _db.batch();
    for (final habit in habits) {
      batch.set(_habits(uid).doc(), {
        ...habit.toFirestore(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> deleteAll(String uid) async {
    final docs = await _habits(uid).get();
    if (docs.docs.isEmpty) return;
    final batch = _db.batch();
    for (final doc in docs.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
