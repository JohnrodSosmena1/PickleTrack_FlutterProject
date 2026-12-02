import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class ActivityItem {
  final String id;
  final String actorId;
  final String actorName;
  final String? roomId;
  final String? recipientId;
  final ActivityType type;
  final String description;
  final DateTime createdAt;

  ActivityItem({
    required this.id,
    required this.actorId,
    required this.actorName,
    this.roomId,
    this.recipientId,
    required this.type,
    required this.description,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'actor_id': actorId,
      'actor_name': actorName,
      'room_id': roomId,
      'recipient_id': recipientId,
      'type': type.name,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ActivityItem.fromMap(Map<String, dynamic> map, String docId) {
    return ActivityItem(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      actorId: MapParsers.readString(map, ['actor_id', 'actorId']),
      actorName: MapParsers.readString(map, ['actor_name', 'actorName']),
      roomId: MapParsers.readNullableString(map, ['room_id', 'roomId']),
      recipientId: MapParsers.readNullableString(
        map,
        ['recipient_id', 'recipientId'],
      ),
      type: ActivityType.fromString(MapParsers.readNullableString(map, ['type'])),
      description: MapParsers.readString(map, ['description']),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }
}
