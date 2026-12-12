import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

/// Reads and writes users/{uid} in Cloud Firestore.
/// Every document is scoped to the signed-in user by the security rules
/// (firestore.rules), so one account can never read another's data.
class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
      // ignore: prefer_initializing_formals
      : _firestore = firestore;
  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> doc(String uid) =>
      _db.collection('users').doc(uid);

  /// Real-time profile: the greeting, categories and avatar follow the
  /// Firestore document, so a change on another device shows up here.
  Stream<UserProfile?> watchProfile(String uid) => doc(uid).snapshots().map(
        (snap) => snap.exists ? UserProfile.fromMap(snap.data()!) : null,
      );

  Future<UserProfile?> getProfile(String uid) async {
    final snap = await doc(uid).get();
    return snap.exists ? UserProfile.fromMap(snap.data()!) : null;
  }

  Future<void> saveProfile(String uid, UserProfile profile) =>
      doc(uid).set(profile.toMap(), SetOptions(merge: true));

  Future<void> savePhoto(String uid, String? base64Photo) =>
      doc(uid).update({'photo': base64Photo});

  /// Remove the profile document (used when an account is deleted).
  Future<void> deleteProfile(String uid) => doc(uid).delete();
}
