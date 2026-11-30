import '../../domain/entities/mars_photo.dart';

/// JSON DTO for one Mars rover photo.
///
/// The API returns e.g.:
/// ```json
/// {
///   "id": 102693, "sol": 1000,
///   "earth_date": "2015-05-30",
///   "img_src": "http://mars.nasa.gov/.../image.jpg",
///   "camera": {"name": "NAVCAM", "full_name": "Navigation Camera"},
///   "rover": {"name": "Curiosity", "status": "active"}
/// }
/// ```
class MarsPhotoModel extends MarsPhoto {
  const MarsPhotoModel({
    required super.id,
    required super.sol,
    required super.earthDate,
    required super.imgSrc,
    required super.cameraName,
    required super.cameraFullName,
    required super.roverName,
    required super.roverStatus,
  });

  factory MarsPhotoModel.fromJson(Map<String, dynamic> json) {
    final rawEarthDate = json['earth_date'] as String? ?? '';
    final parsedEarthDate =
        DateTime.tryParse(rawEarthDate) ?? DateTime(2012, 8, 6);
    final camera = json['camera'] as Map<String, dynamic>? ?? {};
    final rover = json['rover'] as Map<String, dynamic>? ?? {};
    return MarsPhotoModel(
      id: json['id'] as int? ?? 0,
      sol: json['sol'] as int? ?? 0,
      earthDate: DateTime(
        parsedEarthDate.year,
        parsedEarthDate.month,
        parsedEarthDate.day,
      ),
      imgSrc: json['img_src'] as String? ?? '',
      cameraName: camera['name'] as String? ?? '',
      cameraFullName: camera['full_name'] as String? ?? '',
      roverName: rover['name'] as String? ?? '',
      roverStatus: rover['status'] as String? ?? '',
    );
  }
}
