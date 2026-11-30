import '../../domain/entities/rover_manifest.dart';

/// JSON DTO for a rover manifest.
///
/// The API returns `{"photo_manifest": {...}}`; this parses the inner
/// object, e.g.:
/// ```json
/// {
///   "name": "Curiosity", "landing_date": "2012-08-06",
///   "launch_date": "2011-11-26", "status": "active",
///   "max_sol": 4000, "max_date": "2026-11-20", "total_photos": 100000,
///   "cameras": [{"name": "NAVCAM", "full_name": "Navigation Camera"}]
/// }
/// ```
class RoverManifestModel extends RoverManifest {
  const RoverManifestModel({
    required super.name,
    required super.landingDate,
    required super.launchDate,
    required super.status,
    required super.maxSol,
    required super.maxDate,
    required super.totalPhotos,
    required super.cameras,
  });

  factory RoverManifestModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(String? raw, DateTime fallback) {
      final parsed = raw == null ? null : DateTime.tryParse(raw);
      if (parsed == null) return fallback;
      return DateTime(parsed.year, parsed.month, parsed.day);
    }

    final camerasJson = json['cameras'] as List<dynamic>? ?? [];
    return RoverManifestModel(
      name: json['name'] as String? ?? '',
      landingDate: parseDate(
        json['landing_date'] as String?,
        DateTime(2012, 8, 6),
      ),
      launchDate: parseDate(
        json['launch_date'] as String?,
        DateTime(2011, 11, 26),
      ),
      status: json['status'] as String? ?? '',
      maxSol: json['max_sol'] as int? ?? 0,
      maxDate: parseDate(json['max_date'] as String?, DateTime(2012, 8, 6)),
      totalPhotos: json['total_photos'] as int? ?? 0,
      cameras: camerasJson
          .whereType<Map<String, dynamic>>()
          .map((camera) => camera['name'] as String? ?? '')
          .where((name) => name.isNotEmpty)
          .toList(),
    );
  }
}
