import '../core/utils/map_parsers.dart';

class DrillAssignment {
  final String id;
  final String roomId;
  final String programId;
  final String drillId;
  final String drillName;
  final String drillCategory;
  final int targetRepetitions;
  final int targetSuccessfulAttempts;
  final double targetAccuracy;
  final int weekNumber;
  final DateTime? scheduledDate;
  final String? instructions;
  final String? coachNotes;
  final String status; // 'assigned', 'in_progress', 'passed', 'needs_improvement', 'failed', 'completed'
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isPassed => status == 'passed' || status == 'completed';

  String get statusLabel {
    switch (status) {
      case 'passed':
      case 'completed':
        return 'Passed';
      case 'needs_improvement':
        return 'Needs Improvement';
      case 'failed':
        return 'Failed';
      case 'in_progress':
        return 'In Progress';
      default:
        return 'Assigned';
    }
  }

  DrillAssignment copyWith({
    String? status,
    String? coachNotes,
    String? instructions,
    int? weekNumber,
    int? targetRepetitions,
    int? targetSuccessfulAttempts,
    double? targetAccuracy,
    DateTime? updatedAt,
  }) {
    return DrillAssignment(
      id: id,
      roomId: roomId,
      programId: programId,
      drillId: drillId,
      drillName: drillName,
      drillCategory: drillCategory,
      targetRepetitions: targetRepetitions ?? this.targetRepetitions,
      targetSuccessfulAttempts:
          targetSuccessfulAttempts ?? this.targetSuccessfulAttempts,
      targetAccuracy: targetAccuracy ?? this.targetAccuracy,
      weekNumber: weekNumber ?? this.weekNumber,
      scheduledDate: scheduledDate,
      instructions: instructions ?? this.instructions,
      coachNotes: coachNotes ?? this.coachNotes,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  DrillAssignment({
    required this.id,
    required this.roomId,
    required this.programId,
    required this.drillId,
    required this.drillName,
    required this.drillCategory,
    this.targetRepetitions = 20,
    this.targetSuccessfulAttempts = 14,
    this.targetAccuracy = 70.0,
    this.weekNumber = 1,
    this.scheduledDate,
    this.instructions,
    this.coachNotes,
    this.status = 'assigned',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'program_id': programId,
      'drill_id': drillId,
      'drill_name': drillName,
      'drill_category': drillCategory,
      'target_repetitions': targetRepetitions,
      'target_successful_attempts': targetSuccessfulAttempts,
      'target_accuracy': targetAccuracy,
      'week_number': weekNumber,
      'scheduled_date': scheduledDate?.toIso8601String(),
      'instructions': instructions,
      'coach_notes': coachNotes,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory DrillAssignment.fromMap(Map<String, dynamic> map, String docId) {
    return DrillAssignment(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      roomId: MapParsers.readString(map, ['room_id', 'roomId']),
      programId: MapParsers.readString(map, ['program_id', 'programId']),
      drillId: MapParsers.readString(map, ['drill_id', 'drillId']),
      drillName: MapParsers.readString(map, ['drill_name', 'drillName']),
      drillCategory: MapParsers.readString(
        map,
        ['drill_category', 'drillCategory'],
      ),
      targetRepetitions: MapParsers.readInt(
        map,
        ['target_repetitions', 'targetRepetitions'],
        fallback: 20,
      ),
      targetSuccessfulAttempts: MapParsers.readInt(
        map,
        ['target_successful_attempts', 'targetSuccessfulAttempts'],
        fallback: 14,
      ),
      targetAccuracy: MapParsers.readDouble(
        map,
        ['target_accuracy', 'targetAccuracy'],
        fallback: 70.0,
      ),
      weekNumber: MapParsers.readInt(
        map,
        ['week_number', 'weekNumber'],
        fallback: 1,
      ),
      scheduledDate: MapParsers.readNullableDate(
        map,
        ['scheduled_date', 'scheduledDate'],
      ),
      instructions: MapParsers.readNullableString(map, ['instructions']),
      coachNotes: MapParsers.readNullableString(
        map,
        ['coach_notes', 'coachNotes'],
      ),
      status: MapParsers.readString(map, ['status'], fallback: 'assigned'),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      updatedAt: MapParsers.readDate(map, ['updated_at', 'updatedAt']),
    );
  }
}
