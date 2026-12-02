import '../core/utils/map_parsers.dart';

/// Represents a recorded Singles or Doubles pickleball match for any player.
class MatchRecord {
  final String id;
  final String userId;
  final String matchType; // 'Singles' | 'Doubles'
  final DateTime playedAt;
  final String venue;
  final String? partnerName;
  final List<String> opponentNames;
  final int myScore;
  final int opponentScore;
  final List<Map<String, int>> games;
  final bool won;
  final String notes;
  final double ratingDelta;
  final DateTime createdAt;

  const MatchRecord({
    required this.id,
    required this.userId,
    this.matchType = 'Doubles',
    required this.playedAt,
    this.venue = '',
    this.partnerName,
    this.opponentNames = const [],
    required this.myScore,
    required this.opponentScore,
    this.games = const [],
    required this.won,
    this.notes = '',
    this.ratingDelta = 0.0,
    required this.createdAt,
  });

  String get scoreSummary {
    if (games.isNotEmpty) {
      return games.map((g) => '${g['my'] ?? 0}-${g['opp'] ?? 0}').join(', ');
    }
    return '$myScore - $opponentScore';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'match_type': matchType,
      'played_at': playedAt.toIso8601String(),
      'venue': venue,
      'partner_name': partnerName,
      'opponent_names': opponentNames,
      'my_score': myScore,
      'opponent_score': opponentScore,
      'games': games,
      'won': won,
      'notes': notes,
      'rating_delta': ratingDelta,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory MatchRecord.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawGames = MapParsers.pick(map, ['games']);
    final parsedGames = <Map<String, int>>[];
    if (rawGames is List) {
      for (final g in rawGames) {
        if (g is Map) {
          parsedGames.add({
            'my': (g['my'] as num?)?.toInt() ?? 0,
            'opp': (g['opp'] as num?)?.toInt() ?? 0,
          });
        }
      }
    }
    return MatchRecord(
      id: id ?? MapParsers.readString(map, ['id']),
      userId: MapParsers.readString(map, ['user_id', 'userId']),
      matchType: MapParsers.readString(
        map,
        ['match_type', 'matchType'],
        fallback: 'Doubles',
      ),
      playedAt: MapParsers.readDate(map, ['played_at', 'playedAt']),
      venue: MapParsers.readString(map, ['venue']),
      partnerName: MapParsers.readNullableString(
        map,
        ['partner_name', 'partnerName'],
      ),
      opponentNames: MapParsers.readStringList(
        map,
        ['opponent_names', 'opponentNames'],
      ),
      myScore: MapParsers.readInt(map, ['my_score', 'myScore']),
      opponentScore: MapParsers.readInt(
        map,
        ['opponent_score', 'opponentScore'],
      ),
      games: parsedGames,
      won: MapParsers.readBool(map, ['won'], fallback: true),
      notes: MapParsers.readString(map, ['notes']),
      ratingDelta: MapParsers.readDouble(map, ['rating_delta', 'ratingDelta']),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }

  MatchRecord copyWith({
    String? id,
    String? userId,
    String? matchType,
    DateTime? playedAt,
    String? venue,
    String? partnerName,
    List<String>? opponentNames,
    int? myScore,
    int? opponentScore,
    List<Map<String, int>>? games,
    bool? won,
    String? notes,
    double? ratingDelta,
    DateTime? createdAt,
  }) {
    return MatchRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      matchType: matchType ?? this.matchType,
      playedAt: playedAt ?? this.playedAt,
      venue: venue ?? this.venue,
      partnerName: partnerName ?? this.partnerName,
      opponentNames: opponentNames ?? this.opponentNames,
      myScore: myScore ?? this.myScore,
      opponentScore: opponentScore ?? this.opponentScore,
      games: games ?? this.games,
      won: won ?? this.won,
      notes: notes ?? this.notes,
      ratingDelta: ratingDelta ?? this.ratingDelta,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
