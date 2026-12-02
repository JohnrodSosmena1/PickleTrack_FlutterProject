import '../core/utils/map_parsers.dart';

/// Represents a community Open Play / pickup pickleball session for any user.
class OpenPlaySession {
  final String id;
  final String hostId;
  final String hostName;
  final String hostRole; // 'player' | 'coach'
  final String title;
  final String? courtId;
  final String courtName;
  final String city;
  final DateTime dateTime;
  final int durationMinutes;
  final String skillBracket;
  final int maxPlayers;
  final List<String> participantIds;
  final List<String> participantNames;
  final double feePerPlayer;
  final String notes;
  final String status; // 'open' | 'full' | 'completed' | 'cancelled'
  final DateTime createdAt;

  const OpenPlaySession({
    required this.id,
    required this.hostId,
    required this.hostName,
    this.hostRole = 'player',
    required this.title,
    this.courtId,
    required this.courtName,
    required this.city,
    required this.dateTime,
    this.durationMinutes = 120,
    this.skillBracket = 'All Levels',
    this.maxPlayers = 8,
    this.participantIds = const [],
    this.participantNames = const [],
    this.feePerPlayer = 0.0,
    this.notes = '',
    this.status = 'open',
    required this.createdAt,
  });

  int get playerCount => participantIds.length;
  int get spotsLeft => (maxPlayers - participantIds.length).clamp(0, maxPlayers);
  bool get isFull => spotsLeft <= 0;
  bool hasJoined(String userId) => participantIds.contains(userId);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'host_id': hostId,
      'host_name': hostName,
      'host_role': hostRole,
      'title': title,
      'court_id': courtId,
      'court_name': courtName,
      'city': city,
      'date_time': dateTime.toIso8601String(),
      'duration_minutes': durationMinutes,
      'skill_bracket': skillBracket,
      'max_players': maxPlayers,
      'participant_ids': participantIds,
      'participant_names': participantNames,
      'fee_per_player': feePerPlayer,
      'notes': notes,
      'status': isFull ? 'full' : status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory OpenPlaySession.fromMap(Map<String, dynamic> map, {String? id}) {
    return OpenPlaySession(
      id: id ?? MapParsers.readString(map, ['id']),
      hostId: MapParsers.readString(map, ['host_id', 'hostId']),
      hostName: MapParsers.readString(map, ['host_name', 'hostName']),
      hostRole: MapParsers.readString(
        map,
        ['host_role', 'hostRole'],
        fallback: 'player',
      ),
      title: MapParsers.readString(map, ['title']),
      courtId: MapParsers.readNullableString(map, ['court_id', 'courtId']),
      courtName: MapParsers.readString(
        map,
        ['court_name', 'courtName', 'venue'],
      ),
      city: MapParsers.readString(map, ['city'], fallback: 'Manila'),
      dateTime: MapParsers.readDate(map, ['date_time', 'dateTime']),
      durationMinutes: MapParsers.readInt(
        map,
        ['duration_minutes', 'durationMinutes'],
        fallback: 120,
      ),
      skillBracket: MapParsers.readString(
        map,
        ['skill_bracket', 'skillBracket'],
        fallback: 'All Levels',
      ),
      maxPlayers: MapParsers.readInt(
        map,
        ['max_players', 'maxPlayers'],
        fallback: 8,
      ),
      participantIds: MapParsers.readStringList(
        map,
        ['participant_ids', 'participantIds'],
      ),
      participantNames: MapParsers.readStringList(
        map,
        ['participant_names', 'participantNames'],
      ),
      feePerPlayer: MapParsers.readDouble(
        map,
        ['fee_per_player', 'feePerPlayer'],
      ),
      notes: MapParsers.readString(map, ['notes']),
      status: MapParsers.readString(map, ['status'], fallback: 'open'),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }

  OpenPlaySession copyWith({
    String? id,
    String? hostId,
    String? hostName,
    String? hostRole,
    String? title,
    String? courtId,
    String? courtName,
    String? city,
    DateTime? dateTime,
    int? durationMinutes,
    String? skillBracket,
    int? maxPlayers,
    List<String>? participantIds,
    List<String>? participantNames,
    double? feePerPlayer,
    String? notes,
    String? status,
    DateTime? createdAt,
  }) {
    return OpenPlaySession(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      hostName: hostName ?? this.hostName,
      hostRole: hostRole ?? this.hostRole,
      title: title ?? this.title,
      courtId: courtId ?? this.courtId,
      courtName: courtName ?? this.courtName,
      city: city ?? this.city,
      dateTime: dateTime ?? this.dateTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      skillBracket: skillBracket ?? this.skillBracket,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      participantIds: participantIds ?? this.participantIds,
      participantNames: participantNames ?? this.participantNames,
      feePerPlayer: feePerPlayer ?? this.feePerPlayer,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
