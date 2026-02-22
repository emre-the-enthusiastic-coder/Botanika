/// Data model for the `users` table.
class UserModel {
  final String id;
  final String deviceId;
  final String? authId;
  final int walletCoins;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.deviceId,
    this.authId,
    this.walletCoins = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── From Supabase JSON ──────────────────────────────────────
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as String,
      deviceId: map['device_id'] as String,
      authId: map['auth_id'] as String?,
      walletCoins: map['wallet_coins'] as int? ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  // ── To Supabase JSON ────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'device_id': deviceId,
      'auth_id': authId,
      'wallet_coins': walletCoins,
    };
  }

  /// Minimal insert map (let Supabase handle id & timestamps).
  Map<String, dynamic> toInsertMap() {
    return {
      'device_id': deviceId,
      'auth_id': authId,
      'wallet_coins': walletCoins,
    };
  }

  // ── Copy With ───────────────────────────────────────────────
  UserModel copyWith({
    String? id,
    String? deviceId,
    String? authId,
    int? walletCoins,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      authId: authId ?? this.authId,
      walletCoins: walletCoins ?? this.walletCoins,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'UserModel(id: $id, deviceId: $deviceId, coins: $walletCoins)';
}
