import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/utils/app_logger.dart';
import '../core/utils/firestore_service.dart';

/// Guest and Firebase Auth user management.
/// Replaces the old Supabase-based GuestAuthService.
///
/// Flow:
///   1. If Firebase has a signed-in user → use their uid.
///   2. Otherwise → Firebase anonymous sign-in.
///   3. Ensure a Firestore user document exists for that uid.
class GuestAuthService {
  GuestAuthService._();

  static const _deviceIdKey = 'botanika_device_id';

  /// Returns the persistent device ID (used as a stable identifier).
  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null) {
      deviceId = const Uuid().v4();
      await prefs.setString(_deviceIdKey, deviceId);
      AppLogger.info('Generated new device_id: $deviceId');
    }
    return deviceId;
  }

  /// Ensures a Firebase user exists (anonymous fallback) and that their
  /// Firestore document is present. Returns the Firebase UID.
  static Future<String> ensureGuestUser() async {
    // 1. Already signed in?
    User? user = FirebaseAuth.instance.currentUser;

    // 2. Anonymous sign-in if not authenticated
    if (user == null) {
      try {
        final result = await FirebaseAuth.instance
            .signInAnonymously()
            .timeout(const Duration(seconds: 5));
        user = result.user;
        AppLogger.success('Anonymous sign-in: ${user?.uid}');
      } catch (e, st) {
        AppLogger.error('Anonymous sign-in failed', e, st);
        // Offline fallback: return device_id as pseudo-uid
        return getDeviceId();
      }
    }

    if (user == null) return getDeviceId();

    final uid = user.uid;
    final deviceId = await getDeviceId();

    // 3. Ensure Firestore user doc
    try {
      await FirestoreService.ensureUserDoc(uid, deviceId: deviceId);
    } catch (e, st) {
      AppLogger.warning('Could not ensure Firestore user doc (offline?)');
      AppLogger.error('ensureUserDoc error', e, st);
    }

    return uid;
  }
}
