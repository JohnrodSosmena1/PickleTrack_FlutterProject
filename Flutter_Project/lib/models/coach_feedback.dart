import '../core/utils/map_parsers.dart';

class CoachFeedback {
  final String id;
  final String roomId;
  final String coachId;
  final String coachName;
  final String playerId;
  final String? sessionId;
  final String? assignmentId;
  final String message;
  final DateTime createdAt;

  CoachFeedback({
    required this.id,
    required this.roomId,
    required this.coachId,
    required this.coachName,
    required this.playerId,
    this.sessionId,
    this.assignmentId,
    required this.message,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'coach_id': coachId,
      'coach_name': coachName,
      'player_id': playerId,
      'session_id': sessionId,
      'assignment_id': assignmentId,
      'message': message,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CoachFeedback.fromMap(Map<String, dynamic> map, String docId) {
    return CoachFeedback(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      roomId: MapParsers.readString(map, ['room_id', 'roomId']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      coachName: MapParsers.readString(map, ['coach_name', 'coachName']),
      playerId: MapParsers.readString(map, ['player_id', 'playerId']),
      sessionId: MapParsers.readNullableString(
        map,
        ['session_id', 'sessionId'],
      ),
      assignmentId: MapParsers.readNullableString(
        map,
        ['assignment_id', 'assignmentId'],
      ),
      message: MapParsers.readString(map, ['message']),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }
}
