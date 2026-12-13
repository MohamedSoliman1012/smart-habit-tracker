import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Bumped when a sign-in finished but the auth stream never announced it.
///
/// On the web the Firebase SDK can resolve a session (the credential is stored
/// and a reload finds the user) while `signInWithEmailAndPassword`'s future and
/// `authStateChanges()` never settle, which used to leave the sign-in button
/// spinning on a screen the user had already left. The gate listens to this and
/// re-reads `currentUser` when a screen nudges it.
final ValueNotifier<int> authRefreshTick = ValueNotifier<int>(0);

/// Firebase Authentication (the brief: "implement Firebase Authentication for
/// secure user sign-in/sign-up"). Accounts are real Firebase accounts; the
/// password never touches the app's own storage.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserCredential> signUp(String email, String password) =>
      _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

  Future<UserCredential> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  /// Turn a FirebaseAuthException code into a sentence a user can act on.
  static String message(Object error) {
    if (error is! FirebaseAuthException) return 'Something went wrong. Try again.';
    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email. Sign in instead.';
      case 'weak-password':
        return 'Use a password with at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email and password sign-in is not enabled for this project.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a minute and try again.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      case 'unauthorized-domain':
        return 'This web address is not authorised for sign-in in Firebase.';
      default:
        return error.message ?? 'Sign-in failed. Try again.';
    }
  }
}
