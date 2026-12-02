import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class TrainingSession {
  final String id;
  final String roomId;
  final String coachId;
  final String playerId;
  final DateTime sessionDate;
  final String? startTime;
  final String? endTime;
  final AttendanceStatus attendanceStatus;
  final SessionStatus sessionStatus;
  final List<String> drillsCovered;
  final String? notes;
  final String? feedback;
  final String location;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrainingSession({
    required this.id,
    required this.roomId,
    required this.coachId,
    required this.playerId,
    required this.sessionDate,
    this.startTime = '5:00 PM',
    this.endTime = '6:30 PM',
    this.attendanceStatus = AttendanceStatus.present,
    this.sessionStatus = SessionStatus.completed,
    this.drillsCovered = const [],
    this.notes,
    this.feedback,
    this.location = 'Davao Courts',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String get durationLabel {
    if (startTime != null && endTime != null) {
      try {
        final startParts = _parseHourMinute(startTime!);
        final endParts = _parseHourMinute(endTime!);
        if (startParts != null && endParts != null) {
          int diffMinutes = (endParts.$1 * 60 + endParts.$2) - (startParts.$1 * 60 + startParts.$2);
          if (diffMinutes < 0) diffMinutes += 24 * 60;
          final h = diffMinutes ~/ 60;
          final m = diffMinutes % 60;
          if (h > 0) {
            return '${h}h ${m.toString().padLeft(2, '0')}m';
          } else {
            return '${m}m';
          }
        }
      } catch (_) {}
    }
    return '1h 00m';
  }

  static (int, int)? _parseHourMinute(String timeStr) {
    final clean = timeStr.trim().toUpperCase();
    final isPm = clean.endsWith('PM');
    final isAm = clean.endsWith('AM');
    final noMeridiem = clean.replaceAll('AM', '').replaceAll('PM', '').trim();
    final parts = noMeridiem.split(':');
    if (parts.length != 2) return null;
    int hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    if (isPm && hour < 12) hour += 12;
    if (isAm && hour == 12) hour = 0;
    return (hour, minute);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'coach_id': coachId,
      'player_id': playerId,
      'session_date': sessionDate.toIso8601String(),
      'start_time': startTime,
      'end_time': endTime,
      'attendance_status': attendanceStatus.name,
      'session_status': sessionStatus.name,
      'drills_covered': drillsCovered,
      'notes': notes,
      'feedback': feedback,
      'location': location,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory TrainingSession.fromMap(Map<String, dynamic> map, String docId) {
    return TrainingSession(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      roomId: MapParsers.readString(map, ['room_id', 'roomId']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      playerId: MapParsers.readString(map, ['player_id', 'playerId']),
      sessionDate: MapParsers.readDate(map, ['session_date', 'sessionDate']),
      startTime: MapParsers.readNullableString(
        map,
        ['start_time', 'startTime'],
      ),
      endTime: MapParsers.readNullableString(map, ['end_time', 'endTime']),
      attendanceStatus: AttendanceStatus.fromString(
        MapParsers.readNullableString(
          map,
          ['attendance_status', 'attendanceStatus'],
        ),
      ),
      sessionStatus: SessionStatus.fromString(
        MapParsers.readNullableString(map, ['session_status', 'sessionStatus']),
      ),
      drillsCovered: MapParsers.readStringList(
        map,
        ['drills_covered', 'drillsCovered'],
      ),
      notes: MapParsers.readNullableString(map, ['notes']),
      feedback: MapParsers.readNullableString(map, ['feedback']),
      location: MapParsers.readNullableString(map, ['location']) ?? 'Davao Courts',
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      updatedAt: MapParsers.readDate(map, ['updated_at', 'updatedAt']),
    );
  }
}
