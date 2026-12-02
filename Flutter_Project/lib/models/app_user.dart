import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final UserRole role;
  final String? profilePictureUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  final PlayerLevel playerLevel;
  final String? specialization;
  final String? bio;

  AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    this.role = UserRole.player,
    this.profilePictureUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.playerLevel = PlayerLevel.notEvaluated,
    this.specialization,
    this.bio,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  AppUser copyWith({
    String? fullName,
    String? email,
    UserRole? role,
    String? profilePictureUrl,
    PlayerLevel? playerLevel,
    String? specialization,
    String? bio,
    DateTime? updatedAt,
  }) {
    return AppUser(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      playerLevel: playerLevel ?? this.playerLevel,
      specialization: specialization ?? this.specialization,
      bio: bio ?? this.bio,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'full_name': fullName,
      'email': email,
      'role': role.name,
      'profile_picture_url': profilePictureUrl,
      'player_level': playerLevel.name,
      'specialization': specialization,
      'bio': bio,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map, String id) {
    final resolvedId = MapParsers.readString(map, ['id', 'uid'], fallback: id);
    return AppUser(
      uid: resolvedId,
      fullName: MapParsers.readString(map, ['full_name', 'fullName']),
      email: MapParsers.readString(map, ['email']),
      role: UserRole.fromString(MapParsers.readNullableString(map, ['role'])),
      profilePictureUrl: MapParsers.readNullableString(
        map,
        ['profile_picture_url', 'profilePictureUrl'],
      ),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      updatedAt: MapParsers.readDate(map, ['updated_at', 'updatedAt']),
      playerLevel: PlayerLevel.fromString(
        MapParsers.readNullableString(map, ['player_level', 'playerLevel']),
      ),
      specialization: MapParsers.readNullableString(map, ['specialization']),
      bio: MapParsers.readNullableString(map, ['bio']),
    );
  }
}
