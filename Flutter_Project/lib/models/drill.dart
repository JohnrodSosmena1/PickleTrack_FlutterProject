import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class Drill {
  final String id;
  final String name;
  final String category;
  final DrillDifficulty difficulty;
  final String objective;
  final String description;
  final List<String> instructions;
  final int recommendedRepetitions;
  final String equipment;
  final String? imageUrl;
  final String? creatorId;
  final bool isPublic;
  final DateTime createdAt;

  Drill({
    required this.id,
    required this.name,
    required this.category,
    required this.difficulty,
    required this.objective,
    required this.description,
    this.instructions = const [],
    this.recommendedRepetitions = 20,
    this.equipment = 'Paddle, 4+ Pickleballs, Court',
    this.imageUrl,
    this.creatorId,
    this.isPublic = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'difficulty': difficulty.name,
      'objective': objective,
      'description': description,
      'instructions': instructions,
      'recommended_repetitions': recommendedRepetitions,
      'equipment': equipment,
      'image_url': imageUrl,
      'creator_id': creatorId,
      'is_public': isPublic,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Drill.fromMap(Map<String, dynamic> map, String docId) {
    return Drill(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      name: MapParsers.readString(map, ['name']),
      category: MapParsers.readString(map, ['category']),
      difficulty: DrillDifficulty.fromString(
        MapParsers.readNullableString(map, ['difficulty']),
      ),
      objective: MapParsers.readString(map, ['objective']),
      description: MapParsers.readString(map, ['description']),
      instructions: MapParsers.readStringList(map, ['instructions']),
      recommendedRepetitions: MapParsers.readInt(
        map,
        ['recommended_repetitions', 'recommendedRepetitions'],
        fallback: 20,
      ),
      equipment: MapParsers.readString(
        map,
        ['equipment'],
        fallback: 'Paddle, Balls',
      ),
      imageUrl: MapParsers.readNullableString(map, ['image_url', 'imageUrl']),
      creatorId: MapParsers.readNullableString(
        map,
        ['creator_id', 'creatorId'],
      ),
      isPublic: MapParsers.readBool(
        map,
        ['is_public', 'isPublic'],
        fallback: true,
      ),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }
}
