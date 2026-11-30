/// One Near Earth Object (asteroid), as a domain entity.
/// Pure data — no JSON or network knowledge lives here.
///
/// The close-approach values come from the first entry of the object's
/// `close_approach_data` list, which is the approach for the feed date
/// the object was returned under.
class NearEarthObject {
  const NearEarthObject({
    required this.id,
    required this.name,
    required this.absoluteMagnitudeH,
    required this.diameterMinKm,
    required this.diameterMaxKm,
    required this.isPotentiallyHazardous,
    required this.closeApproachDate,
    this.closeApproachDateFull,
    this.closeApproachEpochMs,
    required this.missDistanceKm,
    this.missDistanceLunar,
    required this.relativeVelocityKmh,
    this.relativeVelocityKms,
    required this.orbitingBody,
    this.nasaJplUrl,
  });

  /// NASA's id for the object, e.g. `3063823`.
  final String id;

  /// Display name, e.g. `(2000 WP19)` or `217628 Lugh (1990 HA)`.
  final String name;

  /// Absolute magnitude H — a brightness measure (lower = brighter).
  final double absoluteMagnitudeH;

  /// Estimated diameter range, in kilometres.
  final double diameterMinKm;
  final double diameterMaxKm;

  /// True when NASA flags the object as potentially hazardous.
  final bool isPotentiallyHazardous;

  /// Date of the close approach (date part only).
  final DateTime closeApproachDate;

  /// Full close-approach timestamp as NASA reports it,
  /// e.g. `2026-Nov-26 22:10`. May be absent.
  final String? closeApproachDateFull;

  /// Epoch milliseconds of the close approach, for sorting.
  /// 0 when NASA did not report it.
  final int? closeApproachEpochMs;

  /// Miss distance in kilometres.
  final double missDistanceKm;

  /// Miss distance in lunar distances. May be absent.
  final double? missDistanceLunar;

  /// Relative velocity in kilometres per hour.
  final double relativeVelocityKmh;

  /// Relative velocity in kilometres per second. May be absent.
  final double? relativeVelocityKms;

  /// Body the object is approaching — normally `Earth`.
  final String orbitingBody;

  /// Link to the object's JPL Small-Body Database page. May be absent.
  final String? nasaJplUrl;

  /// Human-readable diameter, in metres when the object is under a
  /// kilometre across (most are), otherwise in kilometres.
  String get diameterLabel {
    if (diameterMaxKm < 1) {
      final minM = (diameterMinKm * 1000).round();
      final maxM = (diameterMaxKm * 1000).round();
      return '$minM–$maxM m';
    }
    return '${diameterMinKm.toStringAsFixed(2)}–'
        '${diameterMaxKm.toStringAsFixed(2)} km';
  }
}
