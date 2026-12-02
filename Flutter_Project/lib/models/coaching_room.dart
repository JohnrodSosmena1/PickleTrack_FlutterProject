import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class CoachingRoom {
  final String id;
  final String coachId;
  final String coachName;
  final String? coachAvatarUrl;
  final String playerId;
  final String playerName;
  final String? playerAvatarUrl;
  final String? invitationId;
  final String programName;
  final DateTime startDate;
  final DateTime plannedEndDate;
  final DateTime? completedAt;
  final CoachingRoomStatus status;
  final String mainGoal;
  final List<String> secondaryGoals;
  final String trainingFrequency;
  final int totalSessions;
  final double? latestEvaluationScore;
  final String? completionNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  CoachingRoom({
    required this.id,
    required this.coachId,
    required this.coachName,
    this.coachAvatarUrl,
    required this.playerId,
    required this.playerName,
    this.playerAvatarUrl,
    this.invitationId,
    required this.programName,
    required this.startDate,
    required this.plannedEndDate,
    this.completedAt,
    this.status = CoachingRoomStatus.active,
    required this.mainGoal,
    this.secondaryGoals = const [],
    this.trainingFrequency = '2x per week',
    this.totalSessions = 0,
    this.latestEvaluationScore,
    this.completionNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isActive => status == CoachingRoomStatus.active;
  bool get isCompleted => status == CoachingRoomStatus.completed;
  bool get isArchived => status == CoachingRoomStatus.archived;

  CoachingRoom copyWith({
    String? programName,
    DateTime? startDate,
    DateTime? plannedEndDate,
    DateTime? completedAt,
    CoachingRoomStatus? status,
    String? mainGoal,
    List<String>? secondaryGoals,
    String? trainingFrequency,
    int? totalSessions,
    double? latestEvaluationScore,
    String? completionNotes,
    DateTime? updatedAt,
  }) {
    return CoachingRoom(
      id: id,
      coachId: coachId,
      coachName: coachName,
      coachAvatarUrl: coachAvatarUrl,
      playerId: playerId,
      playerName: playerName,
      playerAvatarUrl: playerAvatarUrl,
      invitationId: invitationId,
      programName: programName ?? this.programName,
      startDate: startDate ?? this.startDate,
      plannedEndDate: plannedEndDate ?? this.plannedEndDate,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      mainGoal: mainGoal ?? this.mainGoal,
      secondaryGoals: secondaryGoals ?? this.secondaryGoals,
      trainingFrequency: trainingFrequency ?? this.trainingFrequency,
      totalSessions: totalSessions ?? this.totalSessions,
      latestEvaluationScore:
          latestEvaluationScore ?? this.latestEvaluationScore,
      completionNotes: completionNotes ?? this.completionNotes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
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
      'player_avatar_url': playerAvatarUrl,
      'invitation_id': invitationId,
      'program_name': programName,
      'start_date': startDate.toIso8601String(),
      'planned_end_date': plannedEndDate.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'status': status.name,
      'main_goal': mainGoal,
      'secondary_goals': secondaryGoals,
      'training_frequency': trainingFrequency,
      'total_sessions': totalSessions,
      'latest_evaluation_score': latestEvaluationScore,
      'completion_notes': completionNotes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CoachingRoom.fromMap(Map<String, dynamic> map, String docId) {
    final now = DateTime.now();
    return CoachingRoom(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      coachName: MapParsers.readString(map, ['coach_name', 'coachName']),
      coachAvatarUrl: MapParsers.readNullableString(
        map,
        ['coach_avatar_url', 'coachAvatarUrl'],
      ),
      playerId: MapParsers.readString(map, ['player_id', 'playerId']),
      playerName: MapParsers.readString(map, ['player_name', 'playerName']),
      playerAvatarUrl: MapParsers.readNullableString(
        map,
        ['player_avatar_url', 'playerAvatarUrl'],
      ),
      invitationId: MapParsers.readNullableString(
        map,
        ['invitation_id', 'invitationId'],
      ),
      programName: MapParsers.readString(
        map,
        ['program_name', 'programName'],
        fallback: 'Training Program',
      ),
      startDate: MapParsers.readDate(map, ['start_date', 'startDate'], fallback: now),
      plannedEndDate: MapParsers.readDate(
        map,
        ['planned_end_date', 'plannedEndDate'],
        fallback: now.add(const Duration(days: 90)),
      ),
      completedAt: MapParsers.readNullableDate(
        map,
        ['completed_at', 'completedAt'],
      ),
      status: CoachingRoomStatus.fromString(
        MapParsers.readNullableString(map, ['status']),
      ),
      mainGoal: MapParsers.readString(map, ['main_goal', 'mainGoal']),
      secondaryGoals: MapParsers.readStringList(
        map,
        ['secondary_goals', 'secondaryGoals'],
      ),
      trainingFrequency: MapParsers.readString(
        map,
        ['training_frequency', 'trainingFrequency'],
        fallback: '2x per week',
      ),
      totalSessions: MapParsers.readInt(
        map,
        ['total_sessions', 'totalSessions'],
      ),
      latestEvaluationScore: MapParsers.readNullableDouble(
        map,
        ['latest_evaluation_score', 'latestEvaluationScore'],
      ),
      completionNotes: MapParsers.readNullableString(
        map,
        ['completion_notes', 'completionNotes'],
      ),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      updatedAt: MapParsers.readDate(map, ['updated_at', 'updatedAt']),
    );
  }
}
