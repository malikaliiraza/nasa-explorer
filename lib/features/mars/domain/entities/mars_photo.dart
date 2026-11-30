/// One photo taken by a Mars rover, as a domain entity.
/// Pure data — no JSON or network knowledge lives here.
class MarsPhoto {
  const MarsPhoto({
    required this.id,
    required this.sol,
    required this.earthDate,
    required this.imgSrc,
    required this.cameraName,
    required this.cameraFullName,
    required this.roverName,
    required this.roverStatus,
  });

  final int id;

  /// Martian day of the mission the photo was taken on.
  final int sol;

  final DateTime earthDate;

  /// Direct image URL (NASA serves these from mars.nasa.gov).
  final String imgSrc;

  /// Short camera code, e.g. `NAVCAM`.
  final String cameraName;

  /// Full camera name, e.g. `Navigation Camera`.
  final String cameraFullName;

  final String roverName;

  /// Rover status as reported by NASA, e.g. `active` / `complete`.
  final String roverStatus;
}
