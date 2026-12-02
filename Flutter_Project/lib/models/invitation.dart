import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class Invitation {
  final String id;
  final String coachId;
  final String coachName;
  final String? coachAvatarUrl;
  final String playerId;
  final String playerName;
  final String playerEmail;
  final String proposedProgramName;
  final String proposedDuration; // e.g. '3 Months'
  final DateTime proposedStartDate;
  final String? message;
  final InvitationStatus status;
  final DateTime createdAt;
  final DateTime? respondedAt;

  Invitation({
    required this.id,
    required this.coachId,
    required this.coachName,
    this.coachAvatarUrl,
    required this.playerId,
    required this.playerName,
    required this.playerEmail,
    required this.proposedProgramName,
    this.proposedDuration = '3 Months',
    required this.proposedStartDate,
    this.message,
    this.status = InvitationStatus.pending,
    DateTime? createdAt,
    this.respondedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPending => status == InvitationStatus.pending;
  bool get isAccepted => status == InvitationStatus.accepted;
  bool get isDeclined => status == InvitationStatus.declined;

  Invitation copyWith({
    InvitationStatus? status,
    DateTime? respondedAt,
    String? message,
    String? playerId,
  }) {
    return Invitation(
      id: id,
      coachId: coachId,
      coachName: coachName,
      coachAvatarUrl: coachAvatarUrl,
      playerId: playerId ?? this.playerId,
      playerName: playerName,
      playerEmail: playerEmail,
      proposedProgramName: proposedProgramName,
      proposedDuration: proposedDuration,
      proposedStartDate: proposedStartDate,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'coach_id': coachId,
      'coach_name': coachName,
      'coach_avatar_url': coachAvatarUrl,
      'player_id': playerId,
      'player_name': playerName,
      'player_email': playerEmail,
      'proposed_program_name': proposedProgramName,
      'proposed_duration': proposedDuration,
      'proposed_start_date': proposedStartDate.toIso8601String(),
      'message': message,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'responded_at': respondedAt?.toIso8601String(),
    };
  }

  factory Invitation.fromMap(Map<String, dynamic> map, String docId) {
    return Invitation(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      coachName: MapParsers.readString(map, ['coach_name', 'coachName']),
      coachAvatarUrl: MapParsers.readNullableString(
        map,
        ['coach_avatar_url', 'coachAvatarUrl'],
      ),
      playerId: MapParsers.readString(map, ['player_id', 'playerId']),
      playerName: MapParsers.readString(map, ['player_name', 'playerName']),
      playerEmail: MapParsers.readString(map, ['player_email', 'playerEmail']),
      proposedProgramName: MapParsers.readString(
        map,
        ['proposed_program_name', 'proposedProgramName'],
        fallback: 'Training Program',
      ),
      proposedDuration: MapParsers.readString(
        map,
        ['proposed_duration', 'proposedDuration'],
        fallback: '3 Months',
      ),
      proposedStartDate: MapParsers.readDate(
        map,
        ['proposed_start_date', 'proposedStartDate'],
      ),
      message: MapParsers.readNullableString(map, ['message']),
      status: InvitationStatus.fromString(
        MapParsers.readNullableString(map, ['status']),
      ),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      respondedAt: MapParsers.readNullableDate(
        map,
        ['responded_at', 'respondedAt'],
      ),
    );
  }
}
