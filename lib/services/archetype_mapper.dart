import 'package:flutter/material.dart';

import '../core/models/plant_archetype.dart';
import '../core/utils/app_logger.dart';

/// Maps recognized plant species to their 3D archetype + color override.
///
/// If the AI recognizes "Sansevieria", we load the 'leafy_type' base model
/// but apply a custom color filter. This lets us support thousands of
/// species with a handful of base 3D models.
class ArchetypeMapper {
  ArchetypeMapper._();

  // ── Species → Archetype Mapping ───────────────────────────────
  // ~50 common species mapped to their closest archetype.

  static const Map<String, PlantArchetype> _speciesMap = {
    // ── Cactus Type ─────────────────────────────────────────────
    'cactus': PlantArchetype.cactusType,
    'opuntia': PlantArchetype.cactusType,
    'cereus': PlantArchetype.cactusType,
    'mammillaria': PlantArchetype.cactusType,
    'echinocactus': PlantArchetype.cactusType,
    'barrel cactus': PlantArchetype.cactusType,
    'prickly pear': PlantArchetype.cactusType,
    'saguaro': PlantArchetype.cactusType,

    // ── Leafy Type ──────────────────────────────────────────────
    'sansevieria': PlantArchetype.leafyType,
    'snake plant': PlantArchetype.leafyType,
    'dracaena': PlantArchetype.leafyType,
    'calathea': PlantArchetype.leafyType,
    'maranta': PlantArchetype.leafyType,
    'fern': PlantArchetype.leafyType,
    'boston fern': PlantArchetype.leafyType,
    'bird of paradise': PlantArchetype.leafyType,
    'palm': PlantArchetype.leafyType,
    'areca palm': PlantArchetype.leafyType,
    'monstera': PlantArchetype.leafyType,
    'philodendron': PlantArchetype.leafyType,
    'dieffenbachia': PlantArchetype.leafyType,
    'aglaonema': PlantArchetype.leafyType,
    'peace lily': PlantArchetype.leafyType,
    'spathiphyllum': PlantArchetype.leafyType,
    'rubber plant': PlantArchetype.leafyType,
    'ficus': PlantArchetype.leafyType,
    'caladium': PlantArchetype.leafyType,

    // ── Flowering Type ──────────────────────────────────────────
    'orchid': PlantArchetype.floweringType,
    'phalaenopsis': PlantArchetype.floweringType,
    'rose': PlantArchetype.floweringType,
    'lily': PlantArchetype.floweringType,
    'tulip': PlantArchetype.floweringType,
    'sunflower': PlantArchetype.floweringType,
    'begonia': PlantArchetype.floweringType,
    'geranium': PlantArchetype.floweringType,
    'hibiscus': PlantArchetype.floweringType,
    'jasmine': PlantArchetype.floweringType,
    'lavender': PlantArchetype.floweringType,
    'chrysanthemum': PlantArchetype.floweringType,
    'dahlia': PlantArchetype.floweringType,
    'petunia': PlantArchetype.floweringType,
    'anthurium': PlantArchetype.floweringType,

    // ── Vine Type ───────────────────────────────────────────────
    'pothos': PlantArchetype.vineType,
    'ivy': PlantArchetype.vineType,
    'hoya': PlantArchetype.vineType,
    'string of pearls': PlantArchetype.vineType,
    'tradescantia': PlantArchetype.vineType,
    'creeping fig': PlantArchetype.vineType,
    'string of hearts': PlantArchetype.vineType,

    // ── Succulent Type ──────────────────────────────────────────
    'echeveria': PlantArchetype.succulentType,
    'aloe': PlantArchetype.succulentType,
    'aloe vera': PlantArchetype.succulentType,
    'jade plant': PlantArchetype.succulentType,
    'crassula': PlantArchetype.succulentType,
    'haworthia': PlantArchetype.succulentType,
    'sedum': PlantArchetype.succulentType,
    'sempervivum': PlantArchetype.succulentType,
    'lithops': PlantArchetype.succulentType,
    'aeonium': PlantArchetype.succulentType,

    // ── Tree Type ───────────────────────────────────────────────
    'bonsai': PlantArchetype.treeType,
    'fiddle leaf fig': PlantArchetype.treeType,
    'ficus lyrata': PlantArchetype.treeType,
    'money tree': PlantArchetype.treeType,
    'pachira': PlantArchetype.treeType,
    'schefflera': PlantArchetype.treeType,
    'umbrella tree': PlantArchetype.treeType,
    'norfolk island pine': PlantArchetype.treeType,
    'citrus': PlantArchetype.treeType,
    'lemon tree': PlantArchetype.treeType,
  };

  // ── Species-specific color overrides ──────────────────────────
  static const Map<String, Color> _colorOverrides = {
    'orchid': Color(0xFFE91E8C),
    'phalaenopsis': Color(0xFFCE93D8),
    'rose': Color(0xFFE53935),
    'sunflower': Color(0xFFFFEB3B),
    'lavender': Color(0xFF9C27B0),
    'hibiscus': Color(0xFFFF5722),
    'jasmine': Color(0xFFFFF9C4),
    'aloe vera': Color(0xFF66BB6A),
    'jade plant': Color(0xFF4CAF50),
    'pothos': Color(0xFF81C784),
    'string of pearls': Color(0xFFA5D6A7),
    'monstera': Color(0xFF2E7D32),
    'calathea': Color(0xFF7B1FA2),
    'tradescantia': Color(0xFF9C27B0),
    'begonia': Color(0xFFFF8A80),
    'anthurium': Color(0xFFD32F2F),
    'tulip': Color(0xFFF44336),
    'chrysanthemum': Color(0xFFFF9800),
  };

  /// Map a species string (from Plant.id API) to its archetype + config.
  ///
  /// Returns [ArchetypeResult] with the resolved archetype, visual config,
  /// optional color override, and cleaned species name.
  static ArchetypeResult mapSpecies(String? species) {
    if (species == null || species.trim().isEmpty) {
      return _defaultResult('unknown');
    }

    final cleaned = species.toLowerCase().trim();

    // Try exact match first
    if (_speciesMap.containsKey(cleaned)) {
      return _buildResult(cleaned, _speciesMap[cleaned]!);
    }

    // Try partial/contains match
    for (final entry in _speciesMap.entries) {
      if (cleaned.contains(entry.key) || entry.key.contains(cleaned)) {
        AppLogger.info(
          'ArchetypeMapper: "$cleaned" partial-matched to "${entry.key}" → ${entry.value.name}',
        );
        return _buildResult(cleaned, entry.value);
      }
    }

    // Default: leafy type (safest visual for unknown plants)
    AppLogger.info(
      'ArchetypeMapper: "$cleaned" has no mapping → defaulting to leafyType',
    );
    return _defaultResult(cleaned);
  }

  /// Convert archetype enum to a storable string key.
  static String archetypeToString(PlantArchetype archetype) {
    return archetype.name; // e.g. 'cactusType'
  }

  /// Parse a stored string key back to an archetype enum.
  static PlantArchetype archetypeFromString(String key) {
    return PlantArchetype.values.firstWhere(
      (a) => a.name == key,
      orElse: () => PlantArchetype.leafyType,
    );
  }

  // ── Private helpers ───────────────────────────────────────────

  static ArchetypeResult _buildResult(String species, PlantArchetype archetype) {
    final config = archetypeConfigs[archetype]!;
    return ArchetypeResult(
      archetype: archetype,
      config: config,
      colorOverride: _colorOverrides[species],
      speciesName: species,
    );
  }

  static ArchetypeResult _defaultResult(String species) {
    return _buildResult(species, PlantArchetype.leafyType);
  }
}
