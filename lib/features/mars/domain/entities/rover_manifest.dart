/// A rover's mission manifest, as reported by the Mars Photos API.
/// Pure data — no JSON or network knowledge lives here.
class RoverManifest {
  const RoverManifest({
    required this.name,
    required this.landingDate,
    required this.launchDate,
    required this.status,
    required this.maxSol,
    required this.maxDate,
    required this.totalPhotos,
    required this.cameras,
  });

  final String name;
  final DateTime landingDate;
  final DateTime launchDate;

  /// e.g. `active` / `complete`.
  final String status;

  /// Highest Sol with photos — the newest photos live here.
  final int maxSol;

  /// Earth date of the newest photos — the default date in the UI.
  final DateTime maxDate;

  final int totalPhotos;

  /// Camera names that have photos, e.g. `NAVCAM`.
  final List<String> cameras;
}
