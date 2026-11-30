import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/features/mars/data/models/mars_photo_model.dart';
import 'package:nasa_explorer/features/mars/data/models/rover_manifest_model.dart';

void main() {
  group('MarsPhotoModel.fromJson', () {
    test('parses a full Mars photo response', () {
      final model = MarsPhotoModel.fromJson(const {
        'id': 102693,
        'sol': 1000,
        'earth_date': '2015-05-30',
        'img_src': 'http://mars.nasa.gov/msl-raw-images/image.jpg',
        'camera': {'name': 'NAVCAM', 'full_name': 'Navigation Camera'},
        'rover': {'name': 'Curiosity', 'status': 'active'},
      });

      expect(model.id, 102693);
      expect(model.sol, 1000);
      expect(model.earthDate, DateTime(2015, 5, 30));
      expect(model.imgSrc, contains('mars.nasa.gov'));
      expect(model.cameraName, 'NAVCAM');
      expect(model.cameraFullName, 'Navigation Camera');
      expect(model.roverName, 'Curiosity');
      expect(model.roverStatus, 'active');
    });

    test('does not throw when nested objects are missing', () {
      final model = MarsPhotoModel.fromJson(const {
        'id': 1,
        'sol': 0,
        'earth_date': '2012-08-06',
        'img_src': 'http://example.com/1.jpg',
      });

      expect(model.cameraName, isEmpty);
      expect(model.cameraFullName, isEmpty);
      expect(model.roverName, isEmpty);
      expect(model.roverStatus, isEmpty);
    });
  });

  group('RoverManifestModel.fromJson', () {
    test('parses a full manifest response', () {
      final model = RoverManifestModel.fromJson(const {
        'name': 'Curiosity',
        'landing_date': '2012-08-06',
        'launch_date': '2011-11-26',
        'status': 'active',
        'max_sol': 4000,
        'max_date': '2026-11-20',
        'total_photos': 100000,
        'cameras': [
          {'name': 'FHAZ', 'full_name': 'Front Hazard Avoidance Camera'},
          {'name': 'NAVCAM', 'full_name': 'Navigation Camera'},
        ],
      });

      expect(model.name, 'Curiosity');
      expect(model.landingDate, DateTime(2012, 8, 6));
      expect(model.launchDate, DateTime(2011, 11, 26));
      expect(model.status, 'active');
      expect(model.maxSol, 4000);
      expect(model.maxDate, DateTime(2026, 11, 20));
      expect(model.totalPhotos, 100000);
      expect(model.cameras, ['FHAZ', 'NAVCAM']);
    });

    test('does not throw when the camera list is missing', () {
      final model = RoverManifestModel.fromJson(const {
        'name': 'Perseverance',
        'landing_date': '2021-02-18',
        'launch_date': '2020-07-30',
        'status': 'active',
        'max_sol': 1500,
        'max_date': '2026-11-20',
        'total_photos': 50000,
      });

      expect(model.cameras, isEmpty);
      expect(model.maxSol, 1500);
    });
  });
}
