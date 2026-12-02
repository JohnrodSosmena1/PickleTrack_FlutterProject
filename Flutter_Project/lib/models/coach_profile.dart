import '../core/utils/map_parsers.dart';

class CoachProfile {
  final String userId;
  final String displayName;
  final String? photoUrl;
  final String city;
  final int yearsExperience;
  final List<String> specialties;
  final List<String> skillLevels;
  final double hourlyRate;
  final String bio;
  final String availableSchedule;
  final bool isActive;

  const CoachProfile({
    required this.userId,
    required this.displayName,
    this.photoUrl,
    required this.city,
    required this.yearsExperience,
    this.specialties = const [],
    this.skillLevels = const [],
    required this.hourlyRate,
    required this.bio,
    required this.availableSchedule,
    this.isActive = true,
  });

  factory CoachProfile.fromMap(Map<String, dynamic> map, {String? id}) {
    return CoachProfile(
      userId: id ??
          MapParsers.readString(map, ['user_id', 'userId'], fallback: ''),
      displayName: MapParsers.readString(
        map,
        ['display_name', 'displayName'],
        fallback: 'Coach',
      ),
      photoUrl: MapParsers.readNullableString(map, ['photo_url', 'photoUrl']),
      city: MapParsers.readString(map, ['city'], fallback: 'Manila'),
      yearsExperience: MapParsers.readInt(
        map,
        ['years_experience', 'yearsExperience'],
        fallback: 1,
      ),
      specialties: MapParsers.readStringList(map, ['specialties']),
      skillLevels: MapParsers.readStringList(
        map,
        ['skill_levels', 'skillLevels'],
      ),
      hourlyRate: MapParsers.readDouble(map, ['hourly_rate', 'hourlyRate']),
      bio: MapParsers.readString(map, ['bio']),
      availableSchedule: MapParsers.readString(
        map,
        ['available_schedule', 'availableSchedule'],
      ),
      isActive: MapParsers.readBool(
        map,
        ['is_active', 'isActive'],
        fallback: true,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'display_name': displayName,
      'photo_url': photoUrl,
      'city': city,
      'years_experience': yearsExperience,
      'specialties': specialties,
      'skill_levels': skillLevels,
      'hourly_rate': hourlyRate,
      'bio': bio,
      'available_schedule': availableSchedule,
      'is_active': isActive,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  CoachProfile copyWith({
    String? userId,
    String? displayName,
    String? photoUrl,
    String? city,
    int? yearsExperience,
    List<String>? specialties,
    List<String>? skillLevels,
    double? hourlyRate,
    String? bio,
    String? availableSchedule,
    bool? isActive,
  }) {
    return CoachProfile(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      city: city ?? this.city,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      specialties: specialties ?? this.specialties,
      skillLevels: skillLevels ?? this.skillLevels,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      bio: bio ?? this.bio,
      availableSchedule: availableSchedule ?? this.availableSchedule,
      isActive: isActive ?? this.isActive,
    );
  }
}
