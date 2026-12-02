import '../core/utils/map_parsers.dart';
import '../core/utils/time_utils.dart';

/// Represents a court reservation made by a user from the Explore module.
class CourtBooking {
  final String id;
  final String userId;
  final String userName;
  final String courtId;
  final String courtName;
  final String city;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final int durationMinutes;
  final double totalFee;
  final String status; // 'confirmed' | 'cancelled'
  final String notes;
  final DateTime createdAt;

  const CourtBooking({
    required this.id,
    required this.userId,
    required this.userName,
    required this.courtId,
    required this.courtName,
    this.city = 'Manila',
    required this.startDateTime,
    required this.endDateTime,
    this.durationMinutes = 60,
    this.totalFee = 0.0,
    this.status = 'confirmed',
    this.notes = '',
    required this.createdAt,
  });

  bool get isConfirmed => status.toLowerCase() == 'confirmed';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  String get formattedTimeRange =>
      TimeUtils.formatTimeRange(startDateTime, endDateTime);

  String get durationLabel {
    if (durationMinutes >= 60 && durationMinutes % 60 == 0) {
      final hrs = durationMinutes ~/ 60;
      return '$hrs hr${hrs == 1 ? '' : 's'}';
    }
    return '$durationMinutes min';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'user_name': userName,
      'court_id': courtId,
      'court_name': courtName,
      'city': city,
      'start_date_time': startDateTime.toIso8601String(),
      'end_date_time': endDateTime.toIso8601String(),
      'duration_minutes': durationMinutes,
      'total_fee': totalFee,
      'status': status,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CourtBooking.fromMap(Map<String, dynamic> map, {String? id}) {
    final start = MapParsers.readDate(map, ['start_date_time', 'startDateTime']);
    final duration = MapParsers.readInt(
      map,
      ['duration_minutes', 'durationMinutes'],
      fallback: 60,
    );
    final parsedEnd = map['end_date_time'] != null || map['endDateTime'] != null
        ? MapParsers.readDate(map, ['end_date_time', 'endDateTime'])
        : start.add(Duration(minutes: duration));

    return CourtBooking(
      id: id ?? MapParsers.readString(map, ['id']),
      userId: MapParsers.readString(map, ['user_id', 'userId']),
      userName: MapParsers.readString(map, ['user_name', 'userName']),
      courtId: MapParsers.readString(map, ['court_id', 'courtId']),
      courtName: MapParsers.readString(map, ['court_name', 'courtName']),
      city: MapParsers.readString(map, ['city'], fallback: 'Manila'),
      startDateTime: start,
      endDateTime: parsedEnd,
      durationMinutes: duration,
      totalFee: MapParsers.readDouble(map, ['total_fee', 'totalFee']),
      status: MapParsers.readString(map, ['status'], fallback: 'confirmed'),
      notes: MapParsers.readString(map, ['notes']),
      createdAt: MapParsers.readDate(map, ['created_at', 'createdAt']),
    );
  }

  CourtBooking copyWith({
    String? id,
    String? userId,
    String? userName,
    String? courtId,
    String? courtName,
    String? city,
    DateTime? startDateTime,
    DateTime? endDateTime,
    int? durationMinutes,
    double? totalFee,
    String? status,
    String? notes,
    DateTime? createdAt,
  }) {
    return CourtBooking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      courtId: courtId ?? this.courtId,
      courtName: courtName ?? this.courtName,
      city: city ?? this.city,
      startDateTime: startDateTime ?? this.startDateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      totalFee: totalFee ?? this.totalFee,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
