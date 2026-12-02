import '../core/utils/map_parsers.dart';

enum CoachingRequestType {
  coaching,
  session,
}

enum CoachingRequestStatus {
  pending,
  accepted,
  declined,
}

class CoachingRequest {
  final String id;
  final CoachingRequestType requestType;
  final String targetId;
  final String targetTitle;
  final String playerId;
  final String playerName;
  final String playerEmail;
  final String coachId;
  final String coachName;
  final String preferredSchedule;
  final String skillLevel;
  final String? message;
  final CoachingRequestStatus status;
  final DateTime createdAt;
  final DateTime? respondedAt;

  const CoachingRequest({
    required this.id,
    required this.requestType,
    required this.targetId,
    required this.targetTitle,
    required this.playerId,
    required this.playerName,
    required this.playerEmail,
    required this.coachId,
    required this.coachName,
    required this.preferredSchedule,
    required this.skillLevel,
    this.message,
    this.status = CoachingRequestStatus.pending,
    required this.createdAt,
    this.respondedAt,
  });

  bool get isPending => status == CoachingRequestStatus.pending;
  bool get isAccepted => status == CoachingRequestStatus.accepted;
  bool get isDeclined => status == CoachingRequestStatus.declined;

  factory CoachingRequest.fromMap(Map<String, dynamic> map, {String? id}) {
    final reqTypeRaw = MapParsers.readString(
      map,
      ['request_type', 'requestType'],
      fallback: 'coaching',
    );
    final statusRaw = MapParsers.readString(
      map,
      ['status'],
      fallback: 'pending',
    );

    return CoachingRequest(
      id: id ?? MapParsers.readString(map, ['id']),
      requestType: reqTypeRaw == 'session'
          ? CoachingRequestType.session
          : CoachingRequestType.coaching,
      targetId: MapParsers.readString(
        map,
        ['target_id', 'targetId', 'session_id'],
      ),
      targetTitle: MapParsers.readString(
        map,
        ['target_title', 'targetTitle'],
      ),
      playerId: MapParsers.readString(map, ['player_id', 'playerId']),
      playerName: MapParsers.readString(map, ['player_name', 'playerName']),
      playerEmail: MapParsers.readString(
        map,
        ['player_email', 'playerEmail'],
      ),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      coachName: MapParsers.readString(map, ['coach_name', 'coachName']),
      preferredSchedule: MapParsers.readString(
        map,
        ['preferred_schedule', 'preferredSchedule'],
      ),
      skillLevel: MapParsers.readString(
        map,
        ['skill_level', 'skillLevel'],
        fallback: 'Beginner',
      ),
      message: MapParsers.readNullableString(map, ['message']),
      status: statusRaw == 'accepted'
          ? CoachingRequestStatus.accepted
          : statusRaw == 'declined'
              ? CoachingRequestStatus.declined
              : CoachingRequestStatus.pending,
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      respondedAt: MapParsers.readNullableDate(
        map,
        ['responded_at', 'respondedAt'],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'request_type': requestType.name,
      'target_id': targetId,
      'session_id': requestType == CoachingRequestType.session && targetId.isNotEmpty
          ? targetId
          : null,
      'target_title': targetTitle,
      'player_id': playerId,
      'player_name': playerName,
      'player_email': playerEmail,
      'coach_id': coachId,
      'coach_name': coachName,
      'preferred_schedule': preferredSchedule,
      'skill_level': skillLevel,
      'message': message,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'responded_at': respondedAt?.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  CoachingRequest copyWith({
    String? id,
    CoachingRequestType? requestType,
    String? targetId,
    String? targetTitle,
    String? playerId,
    String? playerName,
    String? playerEmail,
    String? coachId,
    String? coachName,
    String? preferredSchedule,
    String? skillLevel,
    String? message,
    CoachingRequestStatus? status,
    DateTime? createdAt,
    DateTime? respondedAt,
  }) {
    return CoachingRequest(
      id: id ?? this.id,
      requestType: requestType ?? this.requestType,
      targetId: targetId ?? this.targetId,
      targetTitle: targetTitle ?? this.targetTitle,
      playerId: playerId ?? this.playerId,
      playerName: playerName ?? this.playerName,
      playerEmail: playerEmail ?? this.playerEmail,
      coachId: coachId ?? this.coachId,
      coachName: coachName ?? this.coachName,
      preferredSchedule: preferredSchedule ?? this.preferredSchedule,
      skillLevel: skillLevel ?? this.skillLevel,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }
}
