import 'dart:math';

import '../core/utils/app_logger.dart';
import 'supabase_service.dart';

/// Service for fetching RPG scenarios and logging user choices.
class ScenarioService {
  ScenarioService._();

  /// Fetch a random scenario for the given plant type.
  /// Returns the scenario row as a Map, or null if none found.
  static Future<Map<String, dynamic>?> fetchRandomScenario(
      String plantType) async {
    final rows = await SupabaseService.client
        .from('scenarios')
        .select()
        .eq('plant_type', plantType);

    if (rows.isEmpty) {
      AppLogger.error('No scenarios found for plant_type: $plantType');
      return null;
    }

    // Pick a random scenario
    final random = Random();
    final scenario = rows[random.nextInt(rows.length)];
    AppLogger.success('Fetched scenario: ${scenario['id']}');
    return scenario;
  }

  /// Log the user's choice for a scenario.
  /// Uses upsert with the UNIQUE(user_id, scenario_id) constraint.
  static Future<void> logChoice({
    required String userId,
    required String scenarioId,
    required String chosenOption,
  }) async {
    await SupabaseService.client.from('user_scenario_logs').upsert(
      {
        'user_id': userId,
        'scenario_id': scenarioId,
        'chosen_option': chosenOption,
      },
      onConflict: 'user_id,scenario_id',
    );

    AppLogger.success(
        'Choice logged: user=$userId, scenario=$scenarioId, chose=$chosenOption');
  }

  /// Get community stats for a scenario.
  /// Returns the percentage that chose option 'a'.
  static Future<int> getCommunityPercentA(String scenarioId) async {
    final allLogs = await SupabaseService.client
        .from('user_scenario_logs')
        .select('chosen_option')
        .eq('scenario_id', scenarioId);

    if (allLogs.isEmpty) return 50; // Default 50/50 if no data

    final totalCount = allLogs.length;
    final aCount = allLogs
        .where((log) => log['chosen_option'] == 'a')
        .length;

    return ((aCount / totalCount) * 100).round();
  }
}
