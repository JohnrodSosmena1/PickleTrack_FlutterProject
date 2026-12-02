import '../core/utils/map_parsers.dart';

class CourtApplication {
  final String id;
  final String courtId;
  final String courtName;
  final String coachId;
  final String coachName;
  final String status; // 'pending', 'accepted', 'withdrawn'
  final String pitch;
  final DateTime appliedAt;

  const CourtApplication({
    required this.id,
    required this.courtId,
    required this.courtName,
    required this.coachId,
    required this.coachName,
    this.status = 'pending',
    required this.pitch,
    required this.appliedAt,
  });

  factory CourtApplication.fromMap(Map<String, dynamic> map, {String? id}) {
    return CourtApplication(
      id: id ?? MapParsers.readString(map, ['id']),
      courtId: MapParsers.readString(map, ['court_id', 'courtId']),
      courtName: MapParsers.readString(map, ['court_name', 'courtName']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      coachName: MapParsers.readString(map, ['coach_name', 'coachName']),
      status: MapParsers.readString(map, ['status'], fallback: 'pending'),
      pitch: MapParsers.readString(map, ['pitch']),
      appliedAt: MapParsers.readDate(map, ['applied_at', 'appliedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'court_id': courtId,
      'court_name': courtName,
      'coach_id': coachId,
      'coach_name': coachName,
      'status': status,
      'pitch': pitch,
      'applied_at': appliedAt.toIso8601String(),
    };
  }

  CourtApplication copyWith({
    String? id,
    String? courtId,
    String? courtName,
    String? coachId,
    String? coachName,
    String? status,
    String? pitch,
    DateTime? appliedAt,
  }) {
    return CourtApplication(
      id: id ?? this.id,
      courtId: courtId ?? this.courtId,
      courtName: courtName ?? this.courtName,
      coachId: coachId ?? this.coachId,
      coachName: coachName ?? this.coachName,
      status: status ?? this.status,
      pitch: pitch ?? this.pitch,
      appliedAt: appliedAt ?? this.appliedAt,
    );
  }
}
