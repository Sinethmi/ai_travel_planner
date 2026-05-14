import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Singleton GoogleSignIn instance prevents "already in progress" crash
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  // ── Register ───────────────────────────────────────────────────────────────
  Future<UserCredential?> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw _handleError(e);
    }
  }

  // ── Login ──────────────────────────────────────────────────────────────────
  Future<UserCredential?> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
          email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw _handleError(e);
    }
  }

  // ── Google Sign-In (FIXED) ─────────────────────────────────────────────────
  // Fix 1: signOut before signIn → forces account picker to appear every time
  // Fix 2: null-check tokens → missing SHA fingerprint caused null token crash
  // Fix 3: broad catch → surfaces readable error instead of silent finish
  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _googleSignIn.signOut(); // force account picker

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // user cancelled

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken;

      if (accessToken == null || idToken == null) {
        throw 'Google Sign-In failed: missing tokens.\n'
            'Please add your SHA-1 and SHA-256 fingerprints in Firebase console\n'
            'and re-download google-services.json.';
      }

      final credential = GoogleAuthProvider.credential(
          accessToken: accessToken, idToken: idToken);

      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw _handleError(e);
    } catch (e) {
      if (e is String) rethrow;
      throw 'Google Sign-In failed. Please try again.\nError: $e';
    }
  }

  // ── Sign out ───────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // ── Current user ───────────────────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Password reset ─────────────────────────────────────────────────────────
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleError(e);
    }
  }

  // ── Change password (requires re-auth) ────────────────────────────────────
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw 'You are not logged in.';
    if (user.email == null) throw 'No email on this account.';
    try {
      final cred = EmailAuthProvider.credential(
          email: user.email!, password: currentPassword);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw _handleError(e);
    }
  }

  // ── Update display name ────────────────────────────────────────────────────
  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw 'You are not logged in.';
    await user.updateDisplayName(name);
    await user.reload();
  }

  // ── Check if email/password account ───────────────────────────────────────
  bool get isEmailPasswordUser =>
      _auth.currentUser?.providerData
          .any((p) => p.providerId == 'password') ??
      false;

  // ── Error messages ─────────────────────────────────────────────────────────
  String _handleError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'requires-recent-login':
        return 'Please log out and back in before changing your password.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check and try again.';
      default:
        return 'Something went wrong. Please try again. (${e.code})';
    }
  }
}