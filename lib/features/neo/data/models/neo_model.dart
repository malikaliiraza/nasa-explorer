import '../../domain/entities/near_earth_object.dart';

/// JSON DTO for one Near Earth Object from the NeoWs feed.
///
/// The API returns e.g.:
/// ```json
/// {
///   "id": "3063823", "name": "(2000 WP19)",
///   "absolute_magnitude_h": 22.7,
///   "estimated_diameter": {"kilometers": {
///     "estimated_diameter_min": 0.0766,
///     "estimated_diameter_max": 0.1714}},
///   "is_potentially_hazardous_asteroid": false,
///   "close_approach_data": [{
///     "close_approach_date": "2026-11-26",
///     "close_approach_date_full": "2026-Nov-26 22:10",
///     "epoch_date_close_approach": 1795731000000,
///     "miss_distance": {"kilometers": "62049460.97", "lunar": "161.34"},
///     "orbiting_body": "Earth",
///     "relative_velocity": {
///       "kilometers_per_hour": "77656.31",
///       "kilometers_per_second": "21.57"}
///   }],
///   "nasa_jpl_url": "https://ssd.jpl.nasa.gov/..."
/// }
/// ```
///
/// Numbers in `miss_distance` / `relative_velocity` arrive as strings,
/// so they are parsed leniently. An object with no close-approach data
/// cannot be shown in the feed, so [tryFromJson] returns null for it
/// instead of inventing a date.
class NeoModel extends NearEarthObject {
  const NeoModel({
    required super.id,
    required super.name,
    required super.absoluteMagnitudeH,
    required super.diameterMinKm,
    required super.diameterMaxKm,
    required super.isPotentiallyHazardous,
    required super.closeApproachDate,
    super.closeApproachDateFull,
    super.closeApproachEpochMs,
    required super.missDistanceKm,
    super.missDistanceLunar,
    required super.relativeVelocityKmh,
    super.relativeVelocityKms,
    required super.orbitingBody,
    super.nasaJplUrl,
  });

  /// Parses one feed entry, or null when it has no close-approach data.
  static NeoModel? tryFromJson(Map<String, dynamic> json) {
    final approaches = json['close_approach_data'];
    if (approaches is! List || approaches.isEmpty) return null;
    final first = approaches.first;
    if (first is! Map<String, dynamic>) return null;

    final diameter = json['estimated_diameter'] as Map<String, dynamic>? ?? {};
    final km = diameter['kilometers'] as Map<String, dynamic>? ?? {};
    final miss = first['miss_distance'] as Map<String, dynamic>? ?? {};
    final velocity = first['relative_velocity'] as Map<String, dynamic>? ?? {};
    final rawDate = first['close_approach_date'] as String? ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime(1970, 1, 1);

    return NeoModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Unknown object',
      absoluteMagnitudeH: _toDouble(json['absolute_magnitude_h']),
      diameterMinKm: _toDouble(km['estimated_diameter_min']),
      diameterMaxKm: _toDouble(km['estimated_diameter_max']),
      isPotentiallyHazardous:
          json['is_potentially_hazardous_asteroid'] as bool? ?? false,
      closeApproachDate: DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
      ),
      closeApproachDateFull: first['close_approach_date_full'] as String?,
      closeApproachEpochMs: _toInt(first['epoch_date_close_approach']),
      missDistanceKm: _toDouble(miss['kilometers']),
      missDistanceLunar: miss['lunar'] == null
          ? null
          : _toDouble(miss['lunar']),
      relativeVelocityKmh: _toDouble(velocity['kilometers_per_hour']),
      relativeVelocityKms: velocity['kilometers_per_second'] == null
          ? null
          : _toDouble(velocity['kilometers_per_second']),
      orbitingBody: first['orbiting_body'] as String? ?? '',
      nasaJplUrl: json['nasa_jpl_url'] as String?,
    );
  }

  /// Parses a JSON number that may arrive as a num or as a string.
  static double _toDouble(dynamic value, [double fallback = 0]) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static int? _toInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
