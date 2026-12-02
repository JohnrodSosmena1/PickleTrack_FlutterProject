import '../core/utils/map_parsers.dart';
import '../core/utils/validators.dart';

class DrillResult {
  final String id;
  final String roomId;
  final String sessionId;
  final String? playerId;
  final String drillId;
  final String drillName;
  final String? assignmentId;
  final int attempts;
  final int successfulAttempts;
  final double accuracy; // percentage e.g. 70.0
  final String status; // 'passed', 'needs_improvement', 'failed'
  final String? notes;
  final String recordedBy;
  final bool isSolo;
  final DateTime createdAt;

  static String inferStatusFromAccuracy(double accuracy) {
    if (accuracy >= 70.0) return 'passed';
    if (accuracy >= 45.0) return 'needs_improvement';
    return 'failed';
  }

  static double defaultAccuracyForStatus(String status) {
    switch (status) {
      case 'passed':
        return 100.0;
      case 'needs_improvement':
        return 60.0;
      case 'failed':
        return 25.0;
      default:
        return 70.0;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'passed':
        return 'Passed';
      case 'needs_improvement':
        return 'Needs Improvement';
      case 'failed':
        return 'Failed';
      default:
        return 'Passed';
    }
  }

  DrillResult({
    required this.id,
    required this.roomId,
    required this.sessionId,
    this.playerId,
    required this.drillId,
    required this.drillName,
    this.assignmentId,
    this.attempts = 1,
    this.successfulAttempts = 1,
    double? accuracy,
    String? status,
    this.notes,
    required this.recordedBy,
    this.isSolo = false,
    DateTime? createdAt,
  })  : accuracy = accuracy ??
            (status != null
                ? defaultAccuracyForStatus(status)
                : Validators.calculateAccuracy(successfulAttempts, attempts)),
        status = status ??
            inferStatusFromAccuracy(
              accuracy ??
                  Validators.calculateAccuracy(successfulAttempts, attempts),
            ),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'session_id': sessionId,
      'player_id': playerId ?? recordedBy,
      'drill_id': drillId,
      'drill_name': drillName,
      'assignment_id': assignmentId,
      'attempts': attempts,
      'successful_attempts': successfulAttempts,
      'accuracy': accuracy,
      'status': status,
      'notes': notes,
      'recorded_by': recordedBy,
      'is_solo': isSolo || roomId == 'solo',
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory DrillResult.fromMap(Map<String, dynamic> map, String docId) {
    final rawStatus = MapParsers.readNullableString(map, ['status']);
    final att = MapParsers.readInt(map, ['attempts']);
    final succ = MapParsers.readInt(
      map,
      ['successful_attempts', 'successfulAttempts'],
    );
    final acc = MapParsers.readNullableDouble(map, ['accuracy']) ??
        (rawStatus != null
            ? defaultAccuracyForStatus(rawStatus)
            : Validators.calculateAccuracy(succ, att));
    final roomId = MapParsers.readString(
      map,
      ['room_id', 'roomId'],
      fallback: 'solo',
    );
    return DrillResult(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      roomId: roomId,
      sessionId: MapParsers.readString(
        map,
        ['session_id', 'sessionId'],
        fallback: 'solo',
      ),
      playerId: MapParsers.readNullableString(map, ['player_id', 'playerId']),
      drillId: MapParsers.readString(map, ['drill_id', 'drillId']),
      drillName: MapParsers.readString(map, ['drill_name', 'drillName']),
      assignmentId: MapParsers.readNullableString(
        map,
        ['assignment_id', 'assignmentId'],
      ),
      attempts: att,
      successfulAttempts: succ,
      accuracy: acc,
      status: rawStatus ?? inferStatusFromAccuracy(acc),
      notes: MapParsers.readNullableString(map, ['notes']),
      recordedBy: MapParsers.readString(
        map,
        ['recorded_by', 'recordedBy', 'player_id'],
      ),
      isSolo: MapParsers.readBool(
        map,
        ['is_solo', 'isSolo'],
        fallback: roomId == 'solo',
      ),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }
}
