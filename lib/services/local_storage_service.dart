import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/app_logger.dart';

/// Local-first storage for all game state.
/// Zero network calls in the hot path — all reads/writes are instant.
class LocalStorageService {
  LocalStorageService._();

  static const _keyPlant = 'botanika_plant';
  static const _keyDeviceId = 'botanika_device_id';

  // ── Device ID ──────────────────────────────────────────────

  static Future<String?> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDeviceId);
  }

  static Future<void> saveDeviceId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDeviceId, id);
  }

  // ── Plant ──────────────────────────────────────────────────

  /// Save the active plant as JSON.
  static Future<void> savePlant(Map<String, dynamic> plant) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPlant, jsonEncode(plant));
    AppLogger.info('Plant saved locally: ${plant['custom_name']}');
  }

  /// Load the active plant, or null if none exists.
  static Future<Map<String, dynamic>?> loadPlant() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPlant);
    if (raw == null) return null;
    final plant = jsonDecode(raw) as Map<String, dynamic>;
    AppLogger.info('Plant loaded locally: ${plant['custom_name']}');
    return plant;
  }

  /// Update a single field on the saved plant (e.g. water_level).
  static Future<void> updatePlantField(String key, dynamic value) async {
    final plant = await loadPlant();
    if (plant == null) return;
    plant[key] = value;
    plant['updated_at'] = DateTime.now().toIso8601String();
    await savePlant(plant);
  }

  /// Delete the saved plant (e.g. for reset / new game).
  static Future<void> clearPlant() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPlant);
    AppLogger.info('Plant cleared from local storage');
  }

  /// Check if a plant already exists (returning user).
  static Future<bool> hasPlant() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyPlant);
  }
}
