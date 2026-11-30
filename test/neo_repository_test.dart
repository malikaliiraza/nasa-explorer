import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nasa_explorer/core/network/api_client.dart';
import 'package:nasa_explorer/core/network/api_exception.dart';
import 'package:nasa_explorer/features/neo/data/repositories/neo_repository.dart';

Map<String, dynamic> _object({
  required String id,
  required String name,
  required String date,
  required int epochMs,
  bool hazardous = false,
}) {
  return {
    'id': id,
    'name': name,
    'absolute_magnitude_h': 22.0,
    'estimated_diameter': {
      'kilometers': {
        'estimated_diameter_min': 0.1,
        'estimated_diameter_max': 0.2,
      },
    },
    'is_potentially_hazardous_asteroid': hazardous,
    'close_approach_data': [
      {
        'close_approach_date': date,
        'close_approach_date_full': '$date 12:00',
        'epoch_date_close_approach': epochMs,
        'miss_distance': {'kilometers': '1000000', 'lunar': '2.6'},
        'orbiting_body': 'Earth',
        'relative_velocity': {
          'kilometers_per_hour': '50000',
          'kilometers_per_second': '13.89',
        },
      },
    ],
    'nasa_jpl_url':
        'https://ssd.jpl.nasa.gov/tools/sbdb_lookup.html#/?sstr=$id',
  };
}

NeoRepository _repositoryWith(MockClient client) {
  return NeoRepository(apiClient: ApiClient(client: client));
}

void main() {
  group('NeoRepository.fetchFeed', () {
    test('parses and sorts objects by close-approach time', () async {
      final repository = _repositoryWith(
        MockClient((request) async {
          expect(request.url.path, '/neo/rest/v1/feed');
          expect(request.url.queryParameters['start_date'], '2026-11-26');
          expect(request.url.queryParameters['end_date'], '2026-12-03');
          return http.Response(
            jsonEncode({
              'element_count': 3,
              'near_earth_objects': {
                '2026-11-27': [
                  _object(
                    id: '2',
                    name: 'Second',
                    date: '2026-11-27',
                    epochMs: 2000,
                  ),
                ],
                '2026-11-26': [
                  _object(
                    id: '1',
                    name: 'First',
                    date: '2026-11-26',
                    epochMs: 1000,
                    hazardous: true,
                  ),
                  _object(
                    id: '3',
                    name: 'Third',
                    date: '2026-11-26',
                    epochMs: 1500,
                  ),
                ],
              },
            }),
            200,
          );
        }),
      );

      final objects = await repository.fetchFeed(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 12, 3),
      );
      expect(objects, hasLength(3));
      // Sorted by epoch, not by the order the days appear in the JSON.
      expect(objects.map((o) => o.id).toList(), ['1', '3', '2']);
      expect(objects.first.isPotentiallyHazardous, isTrue);
    });

    test('returns an empty list when the feed has no objects', () async {
      final repository = _repositoryWith(
        MockClient((request) async {
          return http.Response(
            jsonEncode({'element_count': 0, 'near_earth_objects': {}}),
            200,
          );
        }),
      );

      final objects = await repository.fetchFeed(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 11, 27),
      );
      expect(objects, isEmpty);
    });

    test(
      'rejects a range longer than 7 days without calling the API',
      () async {
        var called = false;
        final repository = _repositoryWith(
          MockClient((request) async {
            called = true;
            return http.Response('{}', 200);
          }),
        );

        expect(
          () => repository.fetchFeed(
            startDate: DateTime(2026, 11, 26),
            endDate: DateTime(2026, 12, 4),
          ),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              contains('at most 7 days'),
            ),
          ),
        );
        expect(called, isFalse);
      },
    );

    test('surfaces the NASA 400 error for an over-long range', () async {
      // What the live API returns for an 8-day range.
      final repository = _repositoryWith(
        MockClient((request) async {
          return http.Response(
            jsonEncode({
              'code': 400,
              'http_error': '400 BAD_REQUEST',
              'error_message':
                  'Date Format Exception - Expected format (yyyy-mm-dd) - '
                  'The Feed date limit is only 7 Days',
            }),
            400,
          );
        }),
      );

      // The repository validates first, so drive it through a valid
      // range and let the mocked API return the 400 itself.
      expect(
        () => repository.fetchFeed(
          startDate: DateTime(2026, 11, 26),
          endDate: DateTime(2026, 11, 27),
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });
  });
}
