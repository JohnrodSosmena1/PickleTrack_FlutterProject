/// Shared parsing helpers for Supabase `snake_case` and legacy `camelCase` maps.
class MapParsers {
  MapParsers._();

  /// Returns the first non-null value matching [keys] in [map].
  static dynamic pick(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      if (map.containsKey(key) && map[key] != null) {
        return map[key];
      }
    }
    return null;
  }

  static String readString(
    Map<String, dynamic> map,
    List<String> keys, {
    String fallback = '',
  }) {
    final val = pick(map, keys);
    if (val == null) return fallback;
    return val.toString();
  }

  static String? readNullableString(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    final val = pick(map, keys);
    if (val == null) return null;
    final s = val.toString();
    return s.isEmpty ? null : s;
  }

  static int readInt(
    Map<String, dynamic> map,
    List<String> keys, {
    int fallback = 0,
  }) {
    final val = pick(map, keys);
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? fallback;
    return fallback;
  }

  static double readDouble(
    Map<String, dynamic> map,
    List<String> keys, {
    double fallback = 0.0,
  }) {
    final val = pick(map, keys);
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? fallback;
    return fallback;
  }

  static double? readNullableDouble(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    final val = pick(map, keys);
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }

  static bool readBool(
    Map<String, dynamic> map,
    List<String> keys, {
    bool fallback = false,
  }) {
    final val = pick(map, keys);
    if (val is bool) return val;
    if (val is String) return val.toLowerCase() == 'true';
    if (val is num) return val != 0;
    return fallback;
  }

  static DateTime readDate(
    Map<String, dynamic> map,
    List<String> keys, {
    DateTime? fallback,
  }) {
    return readNullableDate(map, keys) ?? fallback ?? DateTime.now();
  }

  static DateTime? readNullableDate(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    final val = pick(map, keys);
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String && val.isNotEmpty) return DateTime.tryParse(val);
    if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
    return null;
  }

  static List<String> readStringList(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    final val = pick(map, keys);
    if (val is List) {
      return val.map((e) => e.toString()).toList();
    }
    return const [];
  }
}
