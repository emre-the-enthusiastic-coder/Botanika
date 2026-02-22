/// Data model for the `user_scenario_logs` table.
class UserScenarioLogModel {
  final String id;
  final String userId;
  final String scenarioId;
  final String chosenOption; // 'a' or 'b'
  final DateTime createdAt;

  const UserScenarioLogModel({
    required this.id,
    required this.userId,
    required this.scenarioId,
    required this.chosenOption,
    required this.createdAt,
  });

  // ── From Supabase JSON ──────────────────────────────────────
  factory UserScenarioLogModel.fromMap(Map<String, dynamic> map) {
    return UserScenarioLogModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      scenarioId: map['scenario_id'] as String,
      chosenOption: map['chosen_option'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  // ── To Supabase JSON ────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'scenario_id': scenarioId,
      'chosen_option': chosenOption,
    };
  }

  /// Minimal insert map (let Supabase handle id & timestamp).
  Map<String, dynamic> toInsertMap() {
    return {
      'user_id': userId,
      'scenario_id': scenarioId,
      'chosen_option': chosenOption,
    };
  }

  // ── Copy With ───────────────────────────────────────────────
  UserScenarioLogModel copyWith({
    String? id,
    String? userId,
    String? scenarioId,
    String? chosenOption,
    DateTime? createdAt,
  }) {
    return UserScenarioLogModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      scenarioId: scenarioId ?? this.scenarioId,
      chosenOption: chosenOption ?? this.chosenOption,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'UserScenarioLogModel(user: $userId, scenario: $scenarioId, chose: $chosenOption)';
}
