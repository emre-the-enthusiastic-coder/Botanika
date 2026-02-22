/// Data model for the `plants` table.
class PlantModel {
  final String id;
  final String userId;
  final String speciesType;
  final String customName;
  final int waterLevel;
  final int traitScore;
  final String archetype;      // e.g. 'cactusType', 'leafyType'
  final String? modelUrl;      // Custom GLB URL from generative service
  final String? colorFilter;   // Hex color override for archetype model
  final DateTime createdAt;
  final DateTime updatedAt;

  const PlantModel({
    required this.id,
    required this.userId,
    required this.speciesType,
    this.customName = 'Unnamed Sprout',
    this.waterLevel = 50,
    this.traitScore = 0,
    this.archetype = 'leafyType',
    this.modelUrl,
    this.colorFilter,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── From Supabase / Local JSON ─────────────────────────────
  factory PlantModel.fromMap(Map<String, dynamic> map) {
    return PlantModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      speciesType: map['species_type'] as String,
      customName: map['custom_name'] as String? ?? 'Unnamed Sprout',
      waterLevel: map['water_level'] as int? ?? 50,
      traitScore: map['trait_score'] as int? ?? 0,
      archetype: map['archetype'] as String? ?? 'leafyType',
      modelUrl: map['model_url'] as String?,
      colorFilter: map['color_filter'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  // ── To JSON ─────────────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'species_type': speciesType,
      'custom_name': customName,
      'water_level': waterLevel,
      'trait_score': traitScore,
      'archetype': archetype,
      'model_url': modelUrl,
      'color_filter': colorFilter,
    };
  }

  /// Minimal insert map (let Supabase handle id & timestamps).
  Map<String, dynamic> toInsertMap() {
    return {
      'user_id': userId,
      'species_type': speciesType,
      'custom_name': customName,
      'water_level': waterLevel,
      'trait_score': traitScore,
      'archetype': archetype,
      'model_url': modelUrl,
      'color_filter': colorFilter,
    };
  }

  // ── Copy With ───────────────────────────────────────────────
  PlantModel copyWith({
    String? id,
    String? userId,
    String? speciesType,
    String? customName,
    int? waterLevel,
    int? traitScore,
    String? archetype,
    String? modelUrl,
    String? colorFilter,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlantModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      speciesType: speciesType ?? this.speciesType,
      customName: customName ?? this.customName,
      waterLevel: waterLevel ?? this.waterLevel,
      traitScore: traitScore ?? this.traitScore,
      archetype: archetype ?? this.archetype,
      modelUrl: modelUrl ?? this.modelUrl,
      colorFilter: colorFilter ?? this.colorFilter,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────
  /// Clamp water level within 0–100 after watering.
  PlantModel water(int amount) {
    final newLevel = (waterLevel + amount).clamp(0, 100);
    return copyWith(waterLevel: newLevel);
  }

  /// Adjust trait score after an RPG choice.
  PlantModel adjustTrait(int delta) {
    return copyWith(traitScore: traitScore + delta);
  }

  /// Update the custom 3D model URL (from generative service).
  PlantModel withModelUrl(String url) {
    return copyWith(modelUrl: url);
  }

  @override
  String toString() =>
      'PlantModel(id: $id, name: $customName, species: $speciesType, '
      'archetype: $archetype, water: $waterLevel, trait: $traitScore, '
      'modelUrl: ${modelUrl ?? "none"})';
}
