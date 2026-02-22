import 'package:flutter/material.dart';

/// 3D archetype categories for plant species.
/// Each archetype maps to a base GLB model and default visual properties.
enum PlantArchetype {
  cactusType,     // Round, spiny, desert plants
  leafyType,      // Tall leaves, blade-like (Sansevieria, Snake Plant)
  floweringType,  // Blooming plants (Orchid, Rose, Lily)
  vineType,       // Climbing/trailing plants (Pothos, Ivy)
  succulentType,  // Fleshy, compact rosettes (Echeveria, Aloe)
  treeType,       // Small trees / bonsai
}

/// Visual configuration tied to each archetype.
class ArchetypeConfig {
  final PlantArchetype archetype;
  final String baseModelAsset;  // Local GLB asset path (fallback)
  final Color primaryColor;
  final Color accentColor;
  final String personality;     // RPG personality tag

  const ArchetypeConfig({
    required this.archetype,
    required this.baseModelAsset,
    required this.primaryColor,
    required this.accentColor,
    required this.personality,
  });
}

/// Result of mapping a species string to its archetype.
class ArchetypeResult {
  final PlantArchetype archetype;
  final ArchetypeConfig config;
  final Color? colorOverride;   // Species-specific tint (nullable)
  final String speciesName;     // Cleaned species name

  const ArchetypeResult({
    required this.archetype,
    required this.config,
    this.colorOverride,
    required this.speciesName,
  });

  /// The GLB model path to use for this plant.
  String get baseModelUrl => config.baseModelAsset;
}

/// Default visual configs for each archetype.
const Map<PlantArchetype, ArchetypeConfig> archetypeConfigs = {
  PlantArchetype.cactusType: ArchetypeConfig(
    archetype: PlantArchetype.cactusType,
    baseModelAsset: 'assets/models/cactus_base.glb',
    primaryColor: Color(0xFF4CAF50),
    accentColor: Color(0xFF8BC34A),
    personality: 'grumpy',
  ),
  PlantArchetype.leafyType: ArchetypeConfig(
    archetype: PlantArchetype.leafyType,
    baseModelAsset: 'assets/models/leafy_base.glb',
    primaryColor: Color(0xFF388E3C),
    accentColor: Color(0xFFFFEB3B),
    personality: 'stoic',
  ),
  PlantArchetype.floweringType: ArchetypeConfig(
    archetype: PlantArchetype.floweringType,
    baseModelAsset: 'assets/models/flowering_base.glb',
    primaryColor: Color(0xFFE91E63),
    accentColor: Color(0xFFF48FB1),
    personality: 'dramatic',
  ),
  PlantArchetype.vineType: ArchetypeConfig(
    archetype: PlantArchetype.vineType,
    baseModelAsset: 'assets/models/vine_base.glb',
    primaryColor: Color(0xFF66BB6A),
    accentColor: Color(0xFFA5D6A7),
    personality: 'chill',
  ),
  PlantArchetype.succulentType: ArchetypeConfig(
    archetype: PlantArchetype.succulentType,
    baseModelAsset: 'assets/models/succulent_base.glb',
    primaryColor: Color(0xFF81C784),
    accentColor: Color(0xFFDCEDC8),
    personality: 'zen',
  ),
  PlantArchetype.treeType: ArchetypeConfig(
    archetype: PlantArchetype.treeType,
    baseModelAsset: 'assets/models/tree_base.glb',
    primaryColor: Color(0xFF5D4037),
    accentColor: Color(0xFF2E7D32),
    personality: 'wise',
  ),
};
