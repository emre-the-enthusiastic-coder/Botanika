/// Data model for the `scenarios` table.
class ScenarioModel {
  final String id;
  final String plantType;
  final String storyText;
  final String optionA;
  final String optionB;
  final DateTime createdAt;

  const ScenarioModel({
    required this.id,
    required this.plantType,
    required this.storyText,
    required this.optionA,
    required this.optionB,
    required this.createdAt,
  });

  // ── From Supabase JSON ──────────────────────────────────────
  factory ScenarioModel.fromMap(Map<String, dynamic> map) {
    return ScenarioModel(
      id: map['id'] as String,
      plantType: map['plant_type'] as String,
      storyText: map['story_text'] as String,
      optionA: map['option_a'] as String,
      optionB: map['option_b'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  // ── To Supabase JSON ────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'plant_type': plantType,
      'story_text': storyText,
      'option_a': optionA,
      'option_b': optionB,
    };
  }

  // ── Copy With ───────────────────────────────────────────────
  ScenarioModel copyWith({
    String? id,
    String? plantType,
    String? storyText,
    String? optionA,
    String? optionB,
    DateTime? createdAt,
  }) {
    return ScenarioModel(
      id: id ?? this.id,
      plantType: plantType ?? this.plantType,
      storyText: storyText ?? this.storyText,
      optionA: optionA ?? this.optionA,
      optionB: optionB ?? this.optionB,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'ScenarioModel(id: $id, plantType: $plantType, story: ${storyText.substring(0, 40)}...)';
}
