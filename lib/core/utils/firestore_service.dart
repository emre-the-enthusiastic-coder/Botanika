import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/app_logger.dart';

/// Centralized Firestore accessor.
/// All collections live under: users/{uid}/plants, users/{uid}/scenarioLogs
class FirestoreService {
  FirestoreService._();

  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static FirebaseAuth get auth => FirebaseAuth.instance;

  // ── Current user ───────────────────────────────────────────
  static User? get currentUser => auth.currentUser;
  static String? get currentUid => currentUser?.uid;

  // ── Collection refs ────────────────────────────────────────

  static CollectionReference<Map<String, dynamic>> usersCol() =>
      db.collection('users');

  static DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
      usersCol().doc(uid);

  static CollectionReference<Map<String, dynamic>> plantsCol(String uid) =>
      userDoc(uid).collection('plants');

  static CollectionReference<Map<String, dynamic>> scenariosCol() =>
      db.collection('scenarios');

  static CollectionReference<Map<String, dynamic>> scenarioLogsCol(
          String uid) =>
      userDoc(uid).collection('scenarioLogs');

  // ── User document ──────────────────────────────────────────

  /// Ensure a user document exists in Firestore.
  /// Creates it with default values if this is the first time.
  static Future<void> ensureUserDoc(String uid, {String? deviceId}) async {
    final ref = userDoc(uid);
    final snap = await ref.get().timeout(const Duration(seconds: 5));
    if (!snap.exists) {
      await ref.set({
        'uid': uid,
        'deviceId': deviceId ?? uid,
        'walletCoins': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppLogger.success('Firestore user doc created: $uid');
    }
  }
}
