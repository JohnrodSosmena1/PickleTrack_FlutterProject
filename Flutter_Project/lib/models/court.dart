import '../core/utils/map_parsers.dart';

class Court {
  final String id;
  final String name;
  final String city;
  final String address;
  final List<String> imageUrls;
  final int courtCount;
  final String openingTime;
  final String closingTime;
  final List<String> facilities;
  final double hourlyRate;
  final List<String> coachIds;
  final String surfaceType;
  final String netType;
  final bool isHiringCoaches;
  final int coachOpenings;
  final String hiringRole;
  final String coachCompensation;
  final String hiringRequirements;

  const Court({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    this.imageUrls = const [],
    required this.courtCount,
    required this.openingTime,
    required this.closingTime,
    this.facilities = const [],
    required this.hourlyRate,
    this.coachIds = const [],
    this.surfaceType = 'Cushioned Acrylic',
    this.netType = 'Permanent In-Ground',
    this.isHiringCoaches = true,
    this.coachOpenings = 2,
    this.hiringRole = 'Clinic & Private Lesson Coach',
    this.coachCompensation = '₱600–₱900 / hr + Free Court Privileges',
    this.hiringRequirements = 'PPR/IPTPA Certified, min 2 yrs experience',
  });

  String get operatingHours => '$openingTime - $closingTime';

  factory Court.fromMap(Map<String, dynamic> map, {String? id}) {
    return Court(
      id: id ?? MapParsers.readString(map, ['id']),
      name: MapParsers.readString(map, ['name']),
      city: MapParsers.readString(map, ['city'], fallback: 'Manila'),
      address: MapParsers.readString(map, ['address']),
      imageUrls: MapParsers.readStringList(map, ['image_urls', 'imageUrls']),
      courtCount: MapParsers.readInt(
        map,
        ['court_count', 'courtCount'],
        fallback: 1,
      ),
      openingTime: MapParsers.readString(
        map,
        ['opening_time', 'openingTime'],
        fallback: '6:00 AM',
      ),
      closingTime: MapParsers.readString(
        map,
        ['closing_time', 'closingTime'],
        fallback: '10:00 PM',
      ),
      facilities: MapParsers.readStringList(map, ['facilities']),
      hourlyRate: MapParsers.readDouble(map, ['hourly_rate', 'hourlyRate']),
      coachIds: MapParsers.readStringList(map, ['coach_ids', 'coachIds']),
      surfaceType: MapParsers.readString(
        map,
        ['surface_type', 'surfaceType'],
        fallback: 'Cushioned Acrylic',
      ),
      netType: MapParsers.readString(
        map,
        ['net_type', 'netType'],
        fallback: 'Permanent In-Ground',
      ),
      isHiringCoaches: MapParsers.readBool(
        map,
        ['is_hiring_coaches', 'isHiringCoaches'],
        fallback: true,
      ),
      coachOpenings: MapParsers.readInt(
        map,
        ['coach_openings', 'coachOpenings'],
        fallback: 2,
      ),
      hiringRole: MapParsers.readString(
        map,
        ['hiring_role', 'hiringRole'],
        fallback: 'Clinic & Private Lesson Coach',
      ),
      coachCompensation: MapParsers.readString(
        map,
        ['coach_compensation', 'coachCompensation'],
        fallback: '₱600–₱900 / hr + Free Court Privileges',
      ),
      hiringRequirements: MapParsers.readString(
        map,
        ['hiring_requirements', 'hiringRequirements'],
        fallback: 'PPR/IPTPA Certified, min 2 yrs experience',
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'city': city,
      'address': address,
      'image_urls': imageUrls,
      'court_count': courtCount,
      'opening_time': openingTime,
      'closing_time': closingTime,
      'facilities': facilities,
      'hourly_rate': hourlyRate,
      'coach_ids': coachIds,
      'surface_type': surfaceType,
      'net_type': netType,
      'is_hiring_coaches': isHiringCoaches,
      'coach_openings': coachOpenings,
      'hiring_role': hiringRole,
      'coach_compensation': coachCompensation,
      'hiring_requirements': hiringRequirements,
    };
  }

  Court copyWith({
    String? id,
    String? name,
    String? city,
    String? address,
    List<String>? imageUrls,
    int? courtCount,
    String? openingTime,
    String? closingTime,
    List<String>? facilities,
    double? hourlyRate,
    List<String>? coachIds,
    String? surfaceType,
    String? netType,
    bool? isHiringCoaches,
    int? coachOpenings,
    String? hiringRole,
    String? coachCompensation,
    String? hiringRequirements,
  }) {
    return Court(
      id: id ?? this.id,
      name: name ?? this.name,
      city: city ?? this.city,
      address: address ?? this.address,
      imageUrls: imageUrls ?? this.imageUrls,
      courtCount: courtCount ?? this.courtCount,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      facilities: facilities ?? this.facilities,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      coachIds: coachIds ?? this.coachIds,
      surfaceType: surfaceType ?? this.surfaceType,
      netType: netType ?? this.netType,
      isHiringCoaches: isHiringCoaches ?? this.isHiringCoaches,
      coachOpenings: coachOpenings ?? this.coachOpenings,
      hiringRole: hiringRole ?? this.hiringRole,
      coachCompensation: coachCompensation ?? this.coachCompensation,
      hiringRequirements: hiringRequirements ?? this.hiringRequirements,
    );
  }
}
