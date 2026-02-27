import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/app_logger.dart';
import '../core/utils/firestore_service.dart';

/// Service for fetching RPG scenarios and logging user choices.
/// Replaces the old Supabase-based ScenarioService.
class ScenarioService {
  ScenarioService._();

  /// Fetch a random scenario for the given plant type from Firestore.
  static Future<Map<String, dynamic>?> fetchRandomScenario(
      String plantType) async {
    try {
      final snap = await FirestoreService.scenariosCol()
          .where('plantType', isEqualTo: plantType)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snap.docs.isEmpty) {
        AppLogger.warning('No scenarios in Firestore for: $plantType');
        return null;
      }

      final random = Random();
      final doc = snap.docs[random.nextInt(snap.docs.length)];
      AppLogger.success('Fetched scenario: ${doc.id}');
      return {'id': doc.id, ...doc.data()};
    } catch (e, st) {
      AppLogger.error('fetchRandomScenario failed', e, st);
      return null;
    }
  }

  /// Log the user's choice for a scenario.
  static Future<void> logChoice({
    required String uid,
    required String scenarioId,
    required String chosenOption,
  }) async {
    try {
      await FirestoreService.scenarioLogsCol(uid)
          .doc(scenarioId) // doc id = scenarioId → natural uniqueness
          .set(
        {
          'scenarioId': scenarioId,
          'chosenOption': chosenOption,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true), // upsert
      );
      AppLogger.success(
          'Choice logged: uid=$uid, scenario=$scenarioId, chose=$chosenOption');
    } catch (e, st) {
      AppLogger.error('logChoice failed', e, st);
    }
  }

  /// Get community % for option A (heuristic — counts all users' logs).
  static Future<int> getCommunityPercentA(String scenarioId) async {
    try {
      final snap = await FirestoreService.db
          .collectionGroup('scenarioLogs')
          .where('scenarioId', isEqualTo: scenarioId)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snap.docs.isEmpty) return 50;
      final aCount =
          snap.docs.where((d) => d.data()['chosenOption'] == 'a').length;
      return ((aCount / snap.docs.length) * 100).round();
    } catch (_) {
      return 50; // Fallback if collectionGroup query fails (needs index)
    }
  }
}
