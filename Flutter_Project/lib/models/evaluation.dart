import '../core/constants/app_constants.dart';
import '../core/utils/map_parsers.dart';

class Evaluation {
  final String id;
  final String roomId;
  final String coachId;
  final String playerId;
  final String? sessionId;
  final String evaluationType; // 'initial', 'progress', 'final', 'baseline'
  final DateTime evaluationDate;
  final Map<String, int> skillRatings; // Skill name -> rating (1-10)
  final Map<String, String> observations; // Skill name -> observation note
  final String? generalNotes;
  final String? feedback;
  final List<String> keyTakeaways;
  final double overallScore;
  final PlayerLevel assignedLevel;
  final DateTime createdAt;

  Evaluation({
    required this.id,
    required this.roomId,
    required this.coachId,
    required this.playerId,
    this.sessionId,
    this.evaluationType = 'progress',
    required this.evaluationDate,
    required this.skillRatings,
    this.observations = const {},
    this.generalNotes,
    this.feedback,
    this.keyTakeaways = const [],
    double? overallScore,
    this.assignedLevel = PlayerLevel.intermediate,
    DateTime? createdAt,
  })  : overallScore = overallScore ?? _calculateAverage(skillRatings),
        createdAt = createdAt ?? DateTime.now();

  static double _calculateAverage(Map<String, int> ratings) {
    if (ratings.isEmpty) return 0.0;
    int sum = 0;
    for (final score in ratings.values) {
      sum += score;
    }
    return double.parse((sum / ratings.length).toStringAsFixed(1));
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'coach_id': coachId,
      'player_id': playerId,
      'session_id': sessionId,
      'evaluation_type': evaluationType,
      'evaluation_date': evaluationDate.toIso8601String(),
      'skill_ratings': skillRatings,
      'observations': observations,
      'general_notes': generalNotes,
      'feedback': feedback,
      'key_takeaways': keyTakeaways,
      'overall_score': overallScore,
      'assigned_level': assignedLevel.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Evaluation.fromMap(Map<String, dynamic> map, String docId) {
    final rawRatings =
        MapParsers.pick(map, ['skill_ratings', 'skillRatings']) as Map? ?? {};
    final parsedRatings = rawRatings.map(
      (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 5),
    );
    final rawObservations =
        MapParsers.pick(map, ['observations']) as Map? ?? {};
    final parsedObservations = rawObservations.map(
      (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
    );

    return Evaluation(
      id: docId.isNotEmpty ? docId : MapParsers.readString(map, ['id']),
      roomId: MapParsers.readString(map, ['room_id', 'roomId']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      playerId: MapParsers.readString(map, ['player_id', 'playerId']),
      sessionId: MapParsers.readNullableString(map, ['session_id', 'sessionId']),
      evaluationType: MapParsers.readString(
        map,
        ['evaluation_type', 'evaluationType'],
        fallback: 'progress',
      ),
      evaluationDate: MapParsers.readDate(
        map,
        ['evaluation_date', 'evaluationDate'],
      ),
      skillRatings: parsedRatings,
      observations: parsedObservations,
      generalNotes: MapParsers.readNullableString(
        map,
        ['general_notes', 'generalNotes'],
      ),
      feedback: MapParsers.readNullableString(map, ['feedback']),
      keyTakeaways: MapParsers.readStringList(
        map,
        ['key_takeaways', 'keyTakeaways'],
      ),
      overallScore: MapParsers.readNullableDouble(
        map,
        ['overall_score', 'overallScore'],
      ),
      assignedLevel: PlayerLevel.fromString(
        MapParsers.readNullableString(map, ['assigned_level', 'assignedLevel']),
      ),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }
}
