import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  // Singleton: one shared AuthService instance.
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Currently authenticated Firebase user.
  User? get currentUser => _auth.currentUser;

  // Observe authentication changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Login using email and password.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Register a new user and save their display name on the Firebase profile.
  Future<UserCredential> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final trimmedName = name.trim();
    if (trimmedName.isNotEmpty && credential.user != null) {
      await credential.user!.updateDisplayName(trimmedName);
      await credential.user!.reload();
    }

    return credential;
  }

  // Update the signed-in user's display name in Firebase Auth.
  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final trimmed = name.trim();
    if (trimmed == (user.displayName ?? '')) return;
    await user.updateDisplayName(trimmed);
    await user.reload();
  }

  // Logout.
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Send password reset email.
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // Re-authenticate with email & password before sensitive account changes.
  Future<User> _reauthenticate(String currentPassword) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user found.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    return user;
  }

  // Change password (requires current password for Firebase re-authentication).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = await _reauthenticate(currentPassword);
    await user.updatePassword(newPassword);
  }

  // Permanently delete the Firebase Auth account (requires current password).
  // Optionally runs [beforeDelete] after re-authentication succeeds (while the
  // user is still authenticated) so Firestore data can be cleaned up safely.
  Future<void> deleteAccount({
    required String currentPassword,
    Future<void> Function(String uid)? beforeDelete,
  }) async {
    final user = await _reauthenticate(currentPassword);
    if (beforeDelete != null) {
      await beforeDelete(user.uid);
    }
    await user.delete();
  }

  // Convert FirebaseAuthException codes into user-friendly messages.
  static String friendlyErrorMessage(
    FirebaseAuthException e, {
    String fallback = 'Authentication failed. Please try again.',
    bool isReauth = false,
  }) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return isReauth
            ? 'Current password is incorrect.'
            : 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      case 'requires-recent-login':
        return 'For your security, please log out and log back in before trying again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled for this app.';
      case 'no-current-user':
        return 'You are not signed in. Please log in again.';
      default:
        return fallback;
    }
  }
}