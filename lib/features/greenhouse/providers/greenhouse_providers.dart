import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/plant_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../services/local_storage_service.dart';
import '../../../services/local_scenario_service.dart';
import '../../../services/archetype_mapper.dart';
import '../../../core/utils/app_logger.dart';

// ── State ────────────────────────────────────────────────────

class GreenhouseState {
  final PlantModel? plant;
  final String speechText;
  final bool isWatering;
  final Map<String, String>? currentScenario;

  const GreenhouseState({
    this.plant,
    this.speechText = '',
    this.isWatering = false,
    this.currentScenario,
  });

  GreenhouseState copyWith({
    PlantModel? plant,
    String? speechText,
    bool? isWatering,
    Map<String, String>? currentScenario,
  }) =>
      GreenhouseState(
        plant: plant ?? this.plant,
        speechText: speechText ?? this.speechText,
        isWatering: isWatering ?? this.isWatering,
        currentScenario: currentScenario ?? this.currentScenario,
      );
}

// ── Notifier ─────────────────────────────────────────────────

class GreenhouseNotifier extends StateNotifier<GreenhouseState> {
  GreenhouseNotifier() : super(const GreenhouseState());

  // ── Init ──────────────────────────────────────────────────

  /// Load existing plant from local storage (returning user).
  Future<bool> tryLoadSavedPlant() async {
    final saved = await LocalStorageService.loadPlant();
    if (saved == null) return false;
    final plant = PlantModel.fromMap(saved);
    state = state.copyWith(
      plant: plant,
      speechText: _greetingFor(plant.speciesType),
    );
    return true;
  }

  /// Create a brand-new plant and persist it locally.
  /// Now resolves archetype via [ArchetypeMapper].
  Future<void> createPlant({
    required String species,
    required String customName,
  }) async {
    // Resolve archetype for this species
    final archetypeResult = ArchetypeMapper.mapSpecies(species);
    final archetypeKey = ArchetypeMapper.archetypeToString(archetypeResult.archetype);
    final colorHex = archetypeResult.colorOverride != null
        ? '#${archetypeResult.colorOverride!.value.toRadixString(16).substring(2)}'
        : null;

    AppLogger.info(
      'Creating plant: $customName ($species) → archetype: $archetypeKey',
    );

    final now = DateTime.now();
    final plant = PlantModel(
      id: const Uuid().v4(),
      userId: 'local',
      speciesType: species,
      customName: customName,
      waterLevel: 50,
      traitScore: 0,
      archetype: archetypeKey,
      modelUrl: null,          // No custom model yet — uses archetype fallback
      colorFilter: colorHex,
      createdAt: now,
      updatedAt: now,
    );

    // Save to SharedPreferences immediately
    await LocalStorageService.savePlant(plant.toMap());
    AppLogger.success('New plant created: $customName ($species) [archetype: $archetypeKey]');

    state = state.copyWith(
      plant: plant,
      speechText: _greetingFor(species),
    );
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
    state = state.copyWith(
      plant: watered,
      isWatering: false,
      speechText: _waterReactionFor(watered.speciesType),
    );

    // Persist only water_level — O(1) local write, instant
    await LocalStorageService.updatePlantField(
        'water_level', watered.waterLevel);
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
    state = state.copyWith(
      plant: updated,
      speechText: _choiceReactionFor(updated.speciesType, chosenOption),
    );

    await LocalStorageService.updatePlantField(
        'trait_score', updated.traitScore);
  }

  /// Update speech bubble directly.
  void setSpeech(String text) => state = state.copyWith(speechText: text);

  /// Update the plant's custom 3D model URL (from Generative3DService).
  Future<void> setModelUrl(String url) async {
    if (state.plant == null) return;

    final updated = state.plant!.withModelUrl(url);
    state = state.copyWith(plant: updated);

    await LocalStorageService.updatePlantField('model_url', url);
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
