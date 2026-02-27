import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/plant_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/guest_auth_service.dart';
import '../../../services/local_scenario_service.dart';
import '../../../services/local_storage_service.dart';
import '../../../services/archetype_mapper.dart';
import '../../../services/plant_repository.dart';

// ── State ────────────────────────────────────────────────────

class GreenhouseState {
  final PlantModel? plant;
  final List<PlantModel> plants;
  final String speechText;
  final bool isWatering;
  final Map<String, String>? currentScenario;

  const GreenhouseState({
    this.plant,
    this.plants = const [],
    this.speechText = '',
    this.isWatering = false,
    this.currentScenario,
  });

  GreenhouseState copyWith({
    PlantModel? plant,
    List<PlantModel>? plants,
    String? speechText,
    bool? isWatering,
    Map<String, String>? currentScenario,
  }) =>
      GreenhouseState(
        plant: plant ?? this.plant,
        plants: plants ?? this.plants,
        speechText: speechText ?? this.speechText,
        isWatering: isWatering ?? this.isWatering,
        currentScenario: currentScenario ?? this.currentScenario,
      );
}

// ── Notifier ─────────────────────────────────────────────────

class GreenhouseNotifier extends StateNotifier<GreenhouseState> {
  GreenhouseNotifier() : super(const GreenhouseState());

  StreamSubscription<PlantModel?>? _modelStream;

  @override
  void dispose() {
    _modelStream?.cancel();
    super.dispose();
  }

  // ── Init ──────────────────────────────────────────────────

  /// Load existing plant from local storage (returning user).
  Future<bool> tryLoadSavedPlant() async {
    PlantModel? localPlant;
    final saved = await LocalStorageService.loadPlant();
    if (saved != null) {
      localPlant = PlantModel.fromMap(saved);
    }

    final remotePlants = await _loadRemotePlants();
    final mergedPlants = <PlantModel>[...remotePlants];

    if (localPlant != null &&
        !mergedPlants.any((plant) => plant.id == localPlant!.id)) {
      mergedPlants.insert(0, localPlant);
    }

    if (mergedPlants.isEmpty) return false;

    final activePlant = localPlant ?? mergedPlants.first;
    state = state.copyWith(
      plant: activePlant,
      plants: mergedPlants,
      speechText: _greetingFor(activePlant.speciesType),
    );

    await LocalStorageService.savePlant(activePlant.toMap());
    return true;
  }

  Future<List<PlantModel>> _loadRemotePlants() async {
    try {
      final uid = await GuestAuthService.ensureGuestUser()
          .timeout(const Duration(seconds: 5));
      final plants = await PlantRepository.fetchPlants(uid)
          .timeout(const Duration(seconds: 5));
      return plants;
    } catch (e, st) {
      AppLogger.warning('Could not load remote plants, using local fallback');
      AppLogger.error('Remote plant load error', e, st);
      return const [];
    }
  }

  /// Listen to Firestore for real-time model status updates (Tier 2 ready).
  void _listenToModelUpdates(String uid, String plantId) {
    _modelStream?.cancel();
    _modelStream = PlantRepository.streamPlant(uid, plantId).listen((updated) {
      if (updated == null) return;
      if (updated.has3dModel && state.plant?.modelStatus != '3d_ready') {
        AppLogger.success('3D model ready for ${updated.customName}!');
        final updatedPlants = state.plants
            .map((p) => p.id == updated.id ? updated : p)
            .toList();
        state = state.copyWith(plant: updated, plants: updatedPlants);
        LocalStorageService.savePlant(updated.toMap());
      }
    });
  }

  /// Trigger async 3D model generation via Genkit Cloud Function.
  Future<void> _triggerModelGeneration(PlantModel plant, String uid) async {
    final proxyUrl = dotenv.env['PLANT_ID_PROXY_URL'] ?? '';
    if (proxyUrl.isEmpty) return;
    // The 3D generation endpoint is at /generate3d
    final genUrl = proxyUrl.replaceAll('identifyPlantProxy', 'generate3dProxy');
    try {
      await PlantRepository.markGenerating(uid: uid, plantId: plant.id);
      final dio = Dio();
      await dio.post(genUrl, data: {
        'plantId': plant.id,
        'uid': uid,
        'speciesType': plant.speciesType,
        'customName': plant.customName,
      });
      AppLogger.info('3D generation triggered for ${plant.customName}');
    } catch (e, st) {
      AppLogger.warning('3D generation trigger failed (non-fatal)');
      AppLogger.error('generate3d error', e, st);
    }
  }

  /// Create a brand-new plant in Firestore + local cache.
  /// Immediately shows Tier 1 image, then triggers async 3D generation.
  Future<void> createPlant({
    required String species,
    required String customName,
  }) async {
    final archetypeResult = ArchetypeMapper.mapSpecies(species);
    final archetypeKey = ArchetypeMapper.archetypeToString(archetypeResult.archetype);
    final colorHex = archetypeResult.colorOverride != null
        ? '#${archetypeResult.colorOverride!.toARGB32().toRadixString(16).substring(2)}'
        : null;

    AppLogger.info('Creating plant: $customName ($species) → $archetypeKey');

    String uid = const Uuid().v4(); // offline fallback id
    PlantModel plant;

    try {
      uid = await GuestAuthService.ensureGuestUser();
      plant = await PlantRepository.createPlant(
        uid: uid,
        speciesType: species,
        customName: customName,
        archetype: archetypeKey,
        colorFilter: colorHex,
      );
    } catch (e, st) {
      AppLogger.warning('Firestore createPlant failed — offline plant created');
      AppLogger.error('createPlant error', e, st);
      final now = DateTime.now();
      plant = PlantModel(
        id: const Uuid().v4(),
        userId: uid,
        speciesType: species,
        customName: customName,
        archetype: archetypeKey,
        colorFilter: colorHex,
        modelStatus: 'pending',
        createdAt: now,
        updatedAt: now,
      );
    }

    await LocalStorageService.savePlant(plant.toMap());
    AppLogger.success('Plant created locally: $customName [$archetypeKey]');

    final updatedPlants = [
      plant,
      ...state.plants.where((p) => p.id != plant.id),
    ];

    state = state.copyWith(
      plant: plant,
      plants: updatedPlants,
      speechText: _greetingFor(species),
    );

    // Tier 2: start real-time listener + trigger async 3D generation
    _listenToModelUpdates(uid, plant.id);
    _triggerModelGeneration(plant, uid); // fire-and-forget
  }

  Future<void> selectPlant(String plantId) async {
    if (!state.plants.any((plant) => plant.id == plantId)) {
      return;
    }

    final selected = state.plants.firstWhere((plant) => plant.id == plantId);

    state = state.copyWith(
      plant: selected,
      speechText: _greetingFor(selected.speciesType),
    );
    await LocalStorageService.savePlant(selected.toMap());
  }

  // ── Core Loop ─────────────────────────────────────────────

  /// Start the watering animation (UI only, instant).
  void startWatering() {
    if (state.plant == null || state.isWatering) return;
    state = state.copyWith(isWatering: true);
  }

  /// Complete watering: update level in memory + persist locally.
  Future<void> completeWatering() async {
    if (state.plant == null) return;

    final watered = state.plant!.water(AppConstants.waterPerTap);
    final updatedPlants = state.plants
        .map((plant) => plant.id == watered.id ? watered : plant)
        .toList();

    state = state.copyWith(
      plant: watered,
      plants: updatedPlants,
      isWatering: false,
      speechText: _waterReactionFor(watered.speciesType),
    );

    await LocalStorageService.savePlant(watered.toMap());

    try {
      final uid = await GuestAuthService.ensureGuestUser()
          .timeout(const Duration(seconds: 3));
      await PlantRepository.updateWaterLevel(
        uid: uid,
        plantId: watered.id,
        newLevel: watered.waterLevel,
      );
    } catch (e, st) {
      AppLogger.warning('Failed to sync water level to Firestore (non-fatal)');
      AppLogger.error('updateWaterLevel error', e, st);
    }
  }

  /// Pick a random scenario from local content.
  Map<String, String> pickScenario() {
    if (state.plant == null) {
      return LocalScenarioService.getRandomScenario('cactus');
    }
    final scenario =
        LocalScenarioService.getRandomScenario(state.plant!.speciesType);
    state = state.copyWith(currentScenario: scenario);
    return scenario;
  }

  /// Get community % for current scenario (deterministic mock).
  int getCommunityPercentA() {
    final id = state.currentScenario?['id'] ?? '';
    return LocalScenarioService.getCommunityPercentA(id);
  }

  /// Apply choice: update trait_score in memory + persist locally.
  Future<void> applyChoice(String chosenOption, int traitDelta) async {
    if (state.plant == null) return;

    final updated = state.plant!.adjustTrait(traitDelta);
    final updatedPlants = state.plants
        .map((plant) => plant.id == updated.id ? updated : plant)
        .toList();

    state = state.copyWith(
      plant: updated,
      plants: updatedPlants,
      speechText: _choiceReactionFor(updated.speciesType, chosenOption),
    );

    await LocalStorageService.savePlant(updated.toMap());

    try {
      final uid = await GuestAuthService.ensureGuestUser()
          .timeout(const Duration(seconds: 3));
      await PlantRepository.updateTraitScore(
        uid: uid,
        plantId: updated.id,
        newScore: updated.traitScore,
      );
    } catch (e, st) {
      AppLogger.warning('Failed to sync trait score to Firestore (non-fatal)');
      AppLogger.error('updateTraitScore error', e, st);
    }
  }

  /// Update speech bubble directly.
  void setSpeech(String text) => state = state.copyWith(speechText: text);

  /// Update the plant's custom 3D model URL (from Generative3DService).
  Future<void> setModelUrl(String url) async {
    if (state.plant == null) return;

    final updated = state.plant!.withModelUrl(url);
    final updatedPlants = state.plants
        .map((plant) => plant.id == updated.id ? updated : plant)
        .toList();
    state = state.copyWith(plant: updated, plants: updatedPlants);

    await LocalStorageService.savePlant(updated.toMap());
    AppLogger.success('Custom 3D model URL set: $url');
  }

  // ── Dialogue ─────────────────────────────────────────────

  String _greetingFor(String species) {
    switch (species) {
      case 'cactus':
        return 'Yo! I\u2019m here. Don\u2019t expect me to be nice about it. \ud83c\udf35';
      case 'orchid':
        return 'Finally, a stage worthy of my beauty! \ud83c\udf38';
      case 'sansevieria':
        return 'Reporting for duty. What\u2019s the mission? \ud83c\udf3f';
      default:
        return 'I\u2019m a mystery plant. Handle with curiosity! \ud83c\udf31';
    }
  }

  String _waterReactionFor(String species) {
    switch (species) {
      case 'cactus':
        return 'Ugh, didn\u2019t even ASK for that. But... thanks. \ud83d\udca7';
      case 'orchid':
        return 'Mmm, hydration. My petals are GLOWING! \u2728';
      case 'sansevieria':
        return 'Water received. Status: still standing. \ud83d\udcaa';
      default:
        return 'Ahh, refreshing! \ud83d\udca7';
    }
  }

  String _choiceReactionFor(String species, String option) {
    switch (species) {
      case 'cactus':
        return option == 'a'
            ? 'Hah! The prickly way. I approve. \ud83d\ude0f'
            : 'Going soft? Fine, but don\u2019t tell the succulents. \ud83e\udd2b';
      case 'orchid':
        return option == 'a'
            ? 'Dramatic? I prefer \u201cexpressive.\u201d \ud83d\udc85'
            : 'Inner peace is overrated, but I\u2019ll try. \ud83e\uddd8';
      case 'sansevieria':
        return option == 'a'
            ? 'Pain is temporary. Glory is forever. \u2694\ufe0f'
            : 'Even warriors need rest. Smart call. \ud83c\udf96\ufe0f';
      default:
        return 'Interesting choice! \ud83c\udfb2';
    }
  }
}

// ── Provider ──────────────────────────────────────────────────

final greenhouseProvider =
    StateNotifierProvider<GreenhouseNotifier, GreenhouseState>(
  (ref) => GreenhouseNotifier(),
);
