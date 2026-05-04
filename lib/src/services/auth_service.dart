import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SignInCancelledException implements Exception {
  const SignInCancelledException();

  @override
  String toString() => 'Google sign-in was cancelled.';
}

class AuthService {
  AuthService.firebase(this._auth, this._googleSignIn);

  const AuthService.disabled()
      : _auth = null,
        _googleSignIn = null;

  final FirebaseAuth? _auth;
  final GoogleSignIn? _googleSignIn;

  bool get isConfigured => _auth != null;

  User? get currentUser => _auth?.currentUser;

  Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) {
      return Stream<User?>.value(null);
    }
    return auth.authStateChanges();
  }

  Future<User?> ensureSignedIn() async {
    final auth = _auth;
    if (auth == null) {
      return null;
    }

    final current = auth.currentUser;
    if (current != null) {
      return current;
    }

    final credential = await auth.signInAnonymously();
    return credential.user;
  }

  Future<UserCredential> signInWithGoogle() async {
    final auth = _requireAuth();
    final googleSignIn = _requireGoogleSignIn();

    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw const SignInCancelledException();
    }

    final googleAuth = await googleUser.authentication;
    if (googleAuth.accessToken == null && googleAuth.idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-google-token',
        message: 'Google did not return an auth token.',
      );
    }

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final current = auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        return await current.linkWithCredential(credential);
      } on FirebaseAuthException catch (error) {
        if (_shouldSignInInstead(error.code)) {
          return auth.signInWithCredential(credential);
        }
        rethrow;
      }
    }

    return auth.signInWithCredential(credential);
  }

  Future<void> signOutToGuest() async {
    final auth = _requireAuth();
    final googleSignIn = _googleSignIn;

    if (googleSignIn != null) {
      await googleSignIn.signOut();
    }
    await auth.signOut();
    await auth.signInAnonymously();
  }

  FirebaseAuth _requireAuth() {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase Auth is not configured yet.');
    }
    return auth;
  }

  GoogleSignIn _requireGoogleSignIn() {
    final googleSignIn = _googleSignIn;
    if (googleSignIn == null) {
      throw StateError('Google Sign-In is not configured yet.');
    }
    return googleSignIn;
  }

  bool _shouldSignInInstead(String code) {
    return code == 'credential-already-in-use' ||
        code == 'email-already-in-use' ||
        code == 'provider-already-linked';
  }
}
