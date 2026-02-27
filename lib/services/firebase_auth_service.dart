import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/utils/app_logger.dart';
import '../core/utils/firestore_service.dart';
import 'guest_auth_service.dart';

/// Firebase Authentication service.
/// Supports Google Sign-In and Anonymous (guest) sign-in.
/// After any sign-in, ensures a Firestore user document exists.
class FirebaseAuthService {
  FirebaseAuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  static User? get currentUser => _auth.currentUser;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Sign-in Methods ────────────────────────────────────────

  static Future<User?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        AppLogger.info('Google Sign-In cancelled by user');
        return null;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      final user = result.user;
      if (user != null) {
        AppLogger.success('Signed in with Google: ${user.email}');
        await _syncToFirestore(user.uid);
      }
      return user;
    } catch (e, st) {
      AppLogger.error('Google Sign-In failed', e, st);
      rethrow;
    }
  }

  static Future<User?> signInAnonymously() async {
    try {
      final result = await _auth.signInAnonymously();
      final user = result.user;
      if (user != null) {
        AppLogger.info('Signed in anonymously: ${user.uid}');
        await _syncToFirestore(user.uid);
      }
      return user;
    } catch (e, st) {
      AppLogger.error('Anonymous sign-in failed', e, st);
      rethrow;
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    AppLogger.info('User signed out');
  }

  // ── Internal ───────────────────────────────────────────────

  /// Ensures a Firestore user doc exists for this uid.
  static Future<void> _syncToFirestore(String uid) async {
    try {
      final deviceId = await GuestAuthService.getDeviceId();
      await FirestoreService.ensureUserDoc(uid, deviceId: deviceId);
    } catch (e, st) {
      AppLogger.error('_syncToFirestore failed', e, st);
    }
  }
}
