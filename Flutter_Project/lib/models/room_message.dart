import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class RoomMessage {
  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final UserRole senderRole;
  final String? senderAvatarUrl;
  final String text;
  final DateTime createdAt;

  RoomMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    this.senderAvatarUrl,
    required this.text,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_role': senderRole.name,
      'sender_avatar_url': senderAvatarUrl,
      'text': text,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory RoomMessage.fromMap(Map<String, dynamic> map, [String? docId]) {
    final resolvedId = (docId != null && docId.isNotEmpty)
        ? docId
        : MapParsers.readString(map, ['id']);
    return RoomMessage(
      id: resolvedId,
      roomId: MapParsers.readString(map, ['room_id', 'roomId']),
      senderId: MapParsers.readString(map, ['sender_id', 'senderId']),
      senderName: MapParsers.readString(map, ['sender_name', 'senderName']),
      senderRole: UserRole.fromString(
        MapParsers.readString(map, ['sender_role', 'senderRole'],
            fallback: 'player'),
      ),
      senderAvatarUrl: MapParsers.readNullableString(
        map,
        ['sender_avatar_url', 'senderAvatarUrl'],
      ),
      text: MapParsers.readString(map, ['text', 'message']),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }
}
