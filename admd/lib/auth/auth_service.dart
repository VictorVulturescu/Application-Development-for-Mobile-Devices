import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Firebase owns the session; Google only supplies credentials for Google login.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    GoogleSignIn? google,
    this.googleConfigured = true,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final bool googleConfigured;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signUp(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signInWithGoogle() async {
    if (!googleConfigured) {
      throw FirebaseAuthException(code: 'operation-not-allowed');
    }
    final account = await _google.authenticate();
    final token = account.authentication.idToken;
    if (token == null) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: token),
    );
  }

  Future<void> signOut() async {
    // Always clear Firebase, even if clearing the Google session fails.
    try {
      await _google.signOut();
    } finally {
      await _auth.signOut();
    }
  }
}

String mapAuthError(String code, {bool signingUp = false}) {
  switch (code) {
    case 'network-request-failed':
      return 'Check your internet connection and try again.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'operation-not-allowed':
      return 'This sign-in method is currently unavailable.';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'weak-password':
      return 'Choose a stronger password with at least 6 characters.';
    case 'email-already-in-use':
      return signingUp
          ? 'Unable to create this account. Try signing in instead.'
          : 'Sign-in failed. Check your email and password.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'user-disabled':
      // These deliberately share one message to avoid account enumeration.
      return 'Sign-in failed. Check your email and password.';
    default:
      return 'Authentication failed. Please try again.';
  }
}
