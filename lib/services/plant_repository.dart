import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/app_logger.dart';
import '../core/utils/firestore_service.dart';
import '../features/greenhouse/models/plant_model.dart';

/// CRUD repository for the plants subcollection.
/// Path: users/{uid}/plants/{plantId}
///
/// Replaces the old Supabase-based PlantService.
class PlantRepository {
  PlantRepository._();

  // ── Fetch ─────────────────────────────────────────────────

  /// Fetch all plants for a user, ordered by creation time.
  static Future<List<PlantModel>> fetchPlants(String uid) async {
    final snap = await FirestoreService.plantsCol(uid)
        .orderBy('createdAt', descending: true)
        .get()
        .timeout(const Duration(seconds: 5));

    final plants = snap.docs
        .map((doc) => PlantModel.fromFirestore(doc.id, doc.data()))
        .toList();

    AppLogger.info('Fetched ${plants.length} plants for uid: $uid');
    return plants;
  }

  /// Stream a single plant document (for real-time 3D model ready events).
  static Stream<PlantModel?> streamPlant(String uid, String plantId) {
    return FirestoreService.plantsCol(uid).doc(plantId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return PlantModel.fromFirestore(snap.id, snap.data()!);
    });
  }

  // ── Create ────────────────────────────────────────────────

  /// Create a new plant document. Returns the created PlantModel.
  static Future<PlantModel> createPlant({
    required String uid,
    required String speciesType,
    required String customName,
    required String archetype,
    String? colorFilter,
  }) async {
    final now = DateTime.now();
    final data = {
      'userId': uid,
      'speciesType': speciesType,
      'customName': customName,
      'waterLevel': 50,
      'traitScore': 0,
      'archetype': archetype,
      'modelUrl': null,
      'modelStatus': 'pending', // Tier 1 — awaiting generation
      'colorFilter': colorFilter,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final ref = await FirestoreService.plantsCol(uid).add(data);
    AppLogger.success('Plant created: ${ref.id} ($customName)');

    return PlantModel(
      id: ref.id,
      userId: uid,
      speciesType: speciesType,
      customName: customName,
      archetype: archetype,
      colorFilter: colorFilter,
      modelStatus: 'pending',
      createdAt: now,
      updatedAt: now,
    );
  }

  // ── Update ────────────────────────────────────────────────

  static Future<void> updateWaterLevel({
    required String uid,
    required String plantId,
    required int newLevel,
  }) async {
    await FirestoreService.plantsCol(uid).doc(plantId).update({
      'waterLevel': newLevel.clamp(0, 100),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    AppLogger.info('Water level updated: $plantId → $newLevel');
  }

  static Future<void> updateTraitScore({
    required String uid,
    required String plantId,
    required int newScore,
  }) async {
    await FirestoreService.plantsCol(uid).doc(plantId).update({
      'traitScore': newScore,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    AppLogger.info('Trait score updated: $plantId → $newScore');
  }

  /// Called by Genkit function webhook when 3D model is ready.
  static Future<void> setModelUrl({
    required String uid,
    required String plantId,
    required String modelUrl,
  }) async {
    await FirestoreService.plantsCol(uid).doc(plantId).update({
      'modelUrl': modelUrl,
      'modelStatus': '3d_ready',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    AppLogger.success('Model URL set for plant $plantId: $modelUrl');
  }

  /// Mark model as currently being generated.
  static Future<void> markGenerating({
    required String uid,
    required String plantId,
  }) async {
    await FirestoreService.plantsCol(uid).doc(plantId).update({
      'modelStatus': 'generating',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    AppLogger.info('Plant $plantId marked as generating 3D model');
  }
}
