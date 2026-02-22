import '../core/utils/app_logger.dart';
import 'supabase_service.dart';

/// CRUD service for the `plants` table.
class PlantService {
  PlantService._();

  /// Insert a new plant for the given user.
  /// Returns the full plant row as a Map.
  static Future<Map<String, dynamic>> createPlant({
    required String userId,
    required String speciesType,
    required String customName,
  }) async {
    final row = await SupabaseService.client
        .from('plants')
        .insert({
          'user_id': userId,
          'species_type': speciesType,
          'custom_name': customName,
          'water_level': 50,
          'trait_score': 0,
        })
        .select()
        .single();

    AppLogger.success('Plant created: ${row['id']} ($customName)');
    return row;
  }

  /// Fetch all plants for a user.
  static Future<List<Map<String, dynamic>>> fetchPlants(String userId) async {
    final rows = await SupabaseService.client
        .from('plants')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    AppLogger.info('Fetched ${rows.length} plants for user $userId');
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Update water level for a plant.
  static Future<void> updateWaterLevel({
    required String plantId,
    required int newLevel,
  }) async {
    await SupabaseService.client
        .from('plants')
        .update({
          'water_level': newLevel.clamp(0, 100),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', plantId);

    AppLogger.info('Water level updated: $plantId → $newLevel');
  }

  /// Update trait score for a plant.
  static Future<void> updateTraitScore({
    required String plantId,
    required int newScore,
  }) async {
    await SupabaseService.client
        .from('plants')
        .update({
          'trait_score': newScore,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', plantId);

    AppLogger.info('Trait score updated: $plantId → $newScore');
  }
}
