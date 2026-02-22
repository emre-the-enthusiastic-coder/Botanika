import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/utils/app_logger.dart';
import 'supabase_service.dart';

/// Guest authentication service.
/// Generates or retrieves a persistent device_id, then upserts
/// a row in the `users` table to create our guest user.
class GuestAuthService {
  GuestAuthService._();

  static const _deviceIdKey = 'botanika_device_id';

  /// Get or generate the persistent device ID.
  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);

    if (deviceId == null) {
      deviceId = const Uuid().v4();
      await prefs.setString(_deviceIdKey, deviceId);
      AppLogger.info('Generated new device_id: $deviceId');
    } else {
      AppLogger.info('Existing device_id: $deviceId');
    }

    return deviceId;
  }

  /// Upsert guest user into the `users` table.
  /// Returns the user's UUID (database `id` column).
  static Future<String> ensureGuestUser() async {
    final deviceId = await getDeviceId();

    // Check if user already exists
    final existing = await SupabaseService.client
        .from('users')
        .select('id')
        .eq('device_id', deviceId)
        .maybeSingle();

    if (existing != null) {
      final userId = existing['id'] as String;
      AppLogger.success('Guest user found: $userId');
      return userId;
    }

    // Insert new guest user
    final inserted = await SupabaseService.client
        .from('users')
        .insert({'device_id': deviceId})
        .select('id')
        .single();

    final userId = inserted['id'] as String;
    AppLogger.success('Guest user created: $userId');
    return userId;
  }
}
