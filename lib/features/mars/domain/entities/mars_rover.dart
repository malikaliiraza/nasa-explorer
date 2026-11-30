/// Mars rovers the app supports.
///
/// Only Curiosity and Perseverance: Opportunity and Spirit finished their
/// missions years ago, and their manifests are unreachable right now
/// (see [MarsRepository] — the whole Mars Photos API is down), so they are
/// left out rather than listed with no photos behind them.
///
/// Camera lists come from NASA's documented Mars Photos API camera lists
/// for each rover. The manifests (which would normally confirm them) are
/// currently unreachable, so a camera that returns nothing is handled by
/// the honest empty state, never by a fake photo.
enum MarsRover {
  curiosity('Curiosity', [
    'FHAZ',
    'RHAZ',
    'MAST',
    'CHEMCAM',
    'MAHLI',
    'MARDI',
    'NAVCAM',
  ]),
  perseverance('Perseverance', [
    'EDL_RUCAM',
    'EDL_RDCAM',
    'EDL_DDCAM',
    'EDL_PUCAM1',
    'EDL_PUCAM2',
    'NAVCAM_LEFT',
    'NAVCAM_RIGHT',
    'MCZ_RIGHT',
    'MCZ_LEFT',
    'FRONT_HAZCAM_LEFT_A',
    'FRONT_HAZCAM_RIGHT_A',
    'REAR_HAZCAM_LEFT',
    'REAR_HAZCAM_RIGHT',
    'SKYCAM',
    'SHERLOC_WATSON',
  ]);

  const MarsRover(this.displayName, this.cameras);

  final String displayName;

  /// Camera names this rover carries, as documented by NASA.
  final List<String> cameras;

  /// Name used in the API path, e.g. `curiosity`.
  String get apiName => name;
}
