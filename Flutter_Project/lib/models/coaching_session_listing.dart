import 'package:intl/intl.dart';
import '../core/utils/map_parsers.dart';

class CoachingSessionListing {
  final String id;
  final String title;
  final String coachId;
  final String coachName;
  final String? coachAvatarUrl;
  final String venue;
  final String city;
  final DateTime dateTime;
  final String skillLevel;
  final int totalSlots;
  final int bookedSlots;
  final double price;
  final String description;

  const CoachingSessionListing({
    required this.id,
    required this.title,
    required this.coachId,
    required this.coachName,
    this.coachAvatarUrl,
    required this.venue,
    required this.city,
    required this.dateTime,
    required this.skillLevel,
    required this.totalSlots,
    this.bookedSlots = 0,
    required this.price,
    this.description = '',
  });

  int get slotsLeft => (totalSlots - bookedSlots).clamp(0, totalSlots);
  bool get isFull => slotsLeft <= 0;

  factory CoachingSessionListing.fromMap(Map<String, dynamic> map, {String? id}) {
    return CoachingSessionListing(
      id: id ?? MapParsers.readString(map, ['id']),
      title: MapParsers.readString(map, ['title']),
      coachId: MapParsers.readString(map, ['coach_id', 'coachId']),
      coachName: MapParsers.readString(map, ['coach_name', 'coachName']),
      coachAvatarUrl: MapParsers.readNullableString(
        map,
        ['coach_avatar_url', 'coachAvatarUrl'],
      ),
      venue: MapParsers.readString(map, ['venue', 'court_name', 'courtName']),
      city: MapParsers.readString(map, ['city'], fallback: 'Manila'),
      dateTime: MapParsers.readDate(map, ['date_time', 'dateTime']),
      skillLevel: MapParsers.readString(
        map,
        ['skill_level', 'skillLevel'],
        fallback: 'All Levels',
      ),
      totalSlots: MapParsers.readInt(
        map,
        ['total_slots', 'slots_total', 'totalSlots'],
        fallback: 8,
      ),
      bookedSlots: MapParsers.readInt(
        map,
        ['booked_slots', 'slots_taken', 'bookedSlots'],
      ),
      price: MapParsers.readDouble(map, ['price']),
      description: MapParsers.readString(map, ['description']),
    );
  }

  Map<String, dynamic> toMap() {
    final startStr = DateFormat('h:mm a').format(dateTime);
    final endStr =
        DateFormat('h:mm a').format(dateTime.add(const Duration(minutes: 90)));
    return {
      'id': id,
      'title': title,
      'coach_id': coachId,
      'coach_name': coachName,
      'coach_avatar_url': coachAvatarUrl,
      'court_name': venue,
      'venue': venue,
      'city': city,
      'date_time': dateTime.toIso8601String(),
      'date_string': DateFormat('EEE, MMM d').format(dateTime),
      'start_time': startStr,
      'end_time': endStr,
      'skill_level': skillLevel,
      'total_slots': totalSlots,
      'slots_total': totalSlots,
      'booked_slots': bookedSlots,
      'slots_taken': bookedSlots,
      'price': price,
      'description': description,
    };
  }

  CoachingSessionListing copyWith({
    String? id,
    String? title,
    String? coachId,
    String? coachName,
    String? coachAvatarUrl,
    String? venue,
    String? city,
    DateTime? dateTime,
    String? skillLevel,
    int? totalSlots,
    int? bookedSlots,
    double? price,
    String? description,
  }) {
    return CoachingSessionListing(
      id: id ?? this.id,
      title: title ?? this.title,
      coachId: coachId ?? this.coachId,
      coachName: coachName ?? this.coachName,
      coachAvatarUrl: coachAvatarUrl ?? this.coachAvatarUrl,
      venue: venue ?? this.venue,
      city: city ?? this.city,
      dateTime: dateTime ?? this.dateTime,
      skillLevel: skillLevel ?? this.skillLevel,
      totalSlots: totalSlots ?? this.totalSlots,
      bookedSlots: bookedSlots ?? this.bookedSlots,
      price: price ?? this.price,
      description: description ?? this.description,
    );
  }
}
