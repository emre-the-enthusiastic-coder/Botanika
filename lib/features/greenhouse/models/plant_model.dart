/// Data model for a plant in the Botanika game.
/// Uses camelCase keys matching Firestore document fields.
class PlantModel {
  final String id;
  final String userId;
  final String speciesType;
  final String customName;
  final int waterLevel;
  final int traitScore;
  final String archetype;

  /// Tier 1: always 'assets/images/plant_sprout.png' until model is ready.
  /// Tier 2: Firebase Storage URL of the generated GLB (async).
  final String? modelUrl;

  /// '3d_ready' | 'generating' | 'pending' — drives which viewer to show.
  final String modelStatus;

  final String? colorFilter;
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
    this.modelStatus = 'pending',
    this.colorFilter,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── From Firestore document ────────────────────────────────
  factory PlantModel.fromFirestore(String docId, Map<String, dynamic> data) {
    return PlantModel(
      id: docId,
      userId: data['userId'] as String? ?? '',
      speciesType: data['speciesType'] as String? ?? 'unknown',
      customName: data['customName'] as String? ?? 'Unnamed Sprout',
      waterLevel: (data['waterLevel'] as num?)?.toInt() ?? 50,
      traitScore: (data['traitScore'] as num?)?.toInt() ?? 0,
      archetype: data['archetype'] as String? ?? 'leafyType',
      modelUrl: data['modelUrl'] as String?,
      modelStatus: data['modelStatus'] as String? ?? 'pending',
      colorFilter: data['colorFilter'] as String?,
      createdAt: _parseDate(data['createdAt']),
      updatedAt: _parseDate(data['updatedAt']),
    );
  }

  /// Also supports old snake_case local SharedPreferences format
  factory PlantModel.fromMap(Map<String, dynamic> map) {
    // Support both camelCase (Firestore) and snake_case (legacy local)
    return PlantModel(
      id: map['id'] as String? ?? map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? map['user_id'] as String? ?? '',
      speciesType: map['speciesType'] as String? ?? map['species_type'] as String? ?? 'unknown',
      customName: map['customName'] as String? ?? map['custom_name'] as String? ?? 'Unnamed Sprout',
      waterLevel: (map['waterLevel'] as num?)?.toInt() ?? (map['water_level'] as num?)?.toInt() ?? 50,
      traitScore: (map['traitScore'] as num?)?.toInt() ?? (map['trait_score'] as num?)?.toInt() ?? 0,
      archetype: map['archetype'] as String? ?? 'leafyType',
      modelUrl: map['modelUrl'] as String? ?? map['model_url'] as String?,
      modelStatus: map['modelStatus'] as String? ?? 'pending',
      colorFilter: map['colorFilter'] as String? ?? map['color_filter'] as String?,
      createdAt: _parseDate(map['createdAt'] ?? map['created_at']),
      updatedAt: _parseDate(map['updatedAt'] ?? map['updated_at']),
    );
  }

  // ── To Firestore document ──────────────────────────────────
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'speciesType': speciesType,
      'customName': customName,
      'waterLevel': waterLevel,
      'traitScore': traitScore,
      'archetype': archetype,
      'modelUrl': modelUrl,
      'modelStatus': modelStatus,
      'colorFilter': colorFilter,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Compact local cache map (SharedPreferences)
  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'speciesType': speciesType,
        'customName': customName,
        'waterLevel': waterLevel,
        'traitScore': traitScore,
        'archetype': archetype,
        'modelUrl': modelUrl,
        'modelStatus': modelStatus,
        'colorFilter': colorFilter,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  // ── Copy With ──────────────────────────────────────────────
  PlantModel copyWith({
    String? id,
    String? userId,
    String? speciesType,
    String? customName,
    int? waterLevel,
    int? traitScore,
    String? archetype,
    String? modelUrl,
    String? modelStatus,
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
      modelStatus: modelStatus ?? this.modelStatus,
      colorFilter: colorFilter ?? this.colorFilter,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ── Game Helpers ───────────────────────────────────────────
  PlantModel water(int amount) =>
      copyWith(waterLevel: (waterLevel + amount).clamp(0, 100));

  PlantModel adjustTrait(int delta) =>
      copyWith(traitScore: traitScore + delta);

  PlantModel withModelUrl(String url) =>
      copyWith(modelUrl: url, modelStatus: '3d_ready');

  bool get has3dModel => modelStatus == '3d_ready' && modelUrl != null;
  bool get isGenerating => modelStatus == 'generating';

  static DateTime _parseDate(dynamic val) {
    if (val == null) return DateTime.now();
    if (val is DateTime) return val;
    return DateTime.tryParse(val.toString()) ?? DateTime.now();
  }

  @override
  String toString() =>
      'PlantModel(id: $id, name: $customName, species: $speciesType, '
      'modelStatus: $modelStatus, water: $waterLevel)';
}
