import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nasa_explorer/core/network/api_client.dart';
import 'package:nasa_explorer/core/network/api_exception.dart';
import 'package:nasa_explorer/features/mars/data/repositories/mars_repository.dart';
import 'package:nasa_explorer/features/mars/domain/entities/mars_rover.dart';

const _manifestJson = {
  'photo_manifest': {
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
  },
};

const _photosJson = {
  'photos': [
    {
      'id': 102693,
      'sol': 1000,
      'earth_date': '2015-05-30',
      'img_src': 'http://mars.nasa.gov/msl-raw-images/image.jpg',
      'camera': {'name': 'NAVCAM', 'full_name': 'Navigation Camera'},
      'rover': {'name': 'Curiosity', 'status': 'active'},
    },
  ],
};

MarsRepository _repositoryWith(MockClient client) {
  return MarsRepository(apiClient: ApiClient(client: client));
}

void main() {
  group('MarsRepository.fetchManifest', () {
    test('parses the manifest on HTTP 200', () async {
      final repository = _repositoryWith(
        MockClient((request) async {
          expect(request.url.path, contains('/manifests/curiosity'));
          return http.Response(jsonEncode(_manifestJson), 200);
        }),
      );

      final manifest = await repository.fetchManifest(MarsRover.curiosity);
      expect(manifest.name, 'Curiosity');
      expect(manifest.maxSol, 4000);
      expect(manifest.maxDate, DateTime(2026, 11, 20));
      expect(manifest.cameras, ['FHAZ', 'NAVCAM']);
    });

    test('maps a 404 to the service-unavailable message', () async {
      // What the real Mars Photos API returns today: HTTP 404 with a
      // Heroku "No such app" HTML page, for every rover.
      final repository = _repositoryWith(
        MockClient((request) async {
          return http.Response(
            '<!DOCTYPE html><title>No such app</title>',
            404,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }),
      );

      expect(
        () => repository.fetchManifest(MarsRover.curiosity),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.message,
                'message',
                contains('currently unavailable'),
              ),
        ),
      );
    });
  });

  group('MarsRepository.fetchPhotos', () {
    test('parses the photos list on HTTP 200', () async {
      final repository = _repositoryWith(
        MockClient((request) async {
          expect(request.url.path, contains('/rovers/curiosity/photos'));
          expect(request.url.queryParameters['sol'], '1000');
          expect(request.url.queryParameters['camera'], 'NAVCAM');
          return http.Response(jsonEncode(_photosJson), 200);
        }),
      );

      final photos = await repository.fetchPhotos(
        rover: MarsRover.curiosity,
        sol: 1000,
        camera: 'NAVCAM',
      );
      expect(photos, hasLength(1));
      expect(photos.first.sol, 1000);
      expect(photos.first.cameraName, 'NAVCAM');
    });

    test('returns an empty list when the rover took no photos', () async {
      final repository = _repositoryWith(
        MockClient((request) async {
          return http.Response(jsonEncode({'photos': []}), 200);
        }),
      );

      final photos = await repository.fetchPhotos(
        rover: MarsRover.perseverance,
        earthDate: DateTime(2021, 3, 1),
      );
      expect(photos, isEmpty);
    });

    test('maps a 404 to the service-unavailable message', () async {
      final repository = _repositoryWith(
        MockClient((request) async {
          return http.Response(
            '<!DOCTYPE html><title>No such app</title>',
            404,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }),
      );

      expect(
        () => repository.fetchPhotos(
          rover: MarsRover.curiosity,
          earthDate: DateTime(2026, 11, 20),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.message,
                'message',
                contains('currently unavailable'),
              ),
        ),
      );
    });
  });
}
