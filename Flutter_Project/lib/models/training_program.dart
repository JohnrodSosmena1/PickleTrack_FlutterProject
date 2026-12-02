import '../core/utils/map_parsers.dart';

class TrainingProgram {
  final String id;
  final String roomId;
  final String name;
  final String description;
  final String mainGoal;
  final List<String> secondaryGoals;
  final DateTime startDate;
  final DateTime endDate;
  final String trainingFrequency;
  final String status; // 'active', 'completed', 'paused'
  final DateTime createdAt;
  final DateTime updatedAt;

  TrainingProgram({
    required this.id,
    required this.roomId,
    required this.name,
    required this.description,
    required this.mainGoal,
    this.secondaryGoals = const [],
    required this.startDate,
    required this.endDate,
    this.trainingFrequency = '2x per week',
    this.status = 'active',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'name': name,
      'description': description,
      'main_goal': mainGoal,
      'secondary_goals': secondaryGoals,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'training_frequency': trainingFrequency,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory TrainingProgram.fromMap(Map<String, dynamic> map, String docId) {
    final now = DateTime.now();
    return TrainingProgram(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      roomId: MapParsers.readString(map, ['room_id', 'roomId']),
      name: MapParsers.readString(
        map,
        ['name'],
        fallback: 'Training Program',
      ),
      description: MapParsers.readString(map, ['description']),
      mainGoal: MapParsers.readString(map, ['main_goal', 'mainGoal']),
      secondaryGoals: MapParsers.readStringList(
        map,
        ['secondary_goals', 'secondaryGoals'],
      ),
      startDate: MapParsers.readDate(map, ['start_date', 'startDate'], fallback: now),
      endDate: MapParsers.readDate(
        map,
        ['end_date', 'endDate'],
        fallback: now.add(const Duration(days: 90)),
      ),
      trainingFrequency: MapParsers.readString(
        map,
        ['training_frequency', 'trainingFrequency'],
        fallback: '2x per week',
      ),
      status: MapParsers.readString(map, ['status'], fallback: 'active'),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
      updatedAt: MapParsers.readDate(map, ['updated_at', 'updatedAt']),
    );
  }
}
