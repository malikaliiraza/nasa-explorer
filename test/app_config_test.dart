import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('formatDate pads month and day with zeroes', () {
      expect(AppConfig.formatDate(DateTime(2026, 1, 5)), '2026-01-05');
      expect(AppConfig.formatDate(DateTime(2026, 11, 26)), '2026-11-26');
    });

    test('formatShortDate returns yymmdd', () {
      expect(AppConfig.formatShortDate(DateTime(2026, 11, 26)), '261126');
      expect(AppConfig.formatShortDate(DateTime(2024, 1, 1)), '240101');
    });

    test('apodBasicUri uses the science.nasa.gov endpoint, no API key', () {
      final uri = AppConfig.apodBasicUri(date: DateTime(2026, 11, 26));
      expect(uri.host, 'science.nasa.gov');
      expect(uri.path, '/wp-json/wp/v2/apod-basic');
      expect(uri.queryParameters['date_from'], '261126');
      expect(uri.queryParameters['date_to'], '261126');
      expect(uri.queryParameters['per_page'], '1');
      // The new APOD endpoint needs no API key at all.
      expect(uri.queryParameters.containsKey('api_key'), isFalse);
    });

    test('apodBasicUri without a date asks for the latest entry', () {
      final uri = AppConfig.apodBasicUri();
      expect(uri.queryParameters['per_page'], '1');
      expect(uri.queryParameters.containsKey('date_from'), isFalse);
    });

    test('marsManifestUri includes the rover and the default DEMO_KEY', () {
      final uri = AppConfig.marsManifestUri('curiosity');
      expect(uri.host, 'api.nasa.gov');
      expect(uri.path, '/mars-photos/api/v1/manifests/curiosity');
      // No real key is ever hardcoded; tests run without --dart-define,
      // so the default must be DEMO_KEY.
      expect(uri.queryParameters['api_key'], 'DEMO_KEY');
    });

    test('marsPhotosUri builds Sol, Earth date and camera queries', () {
      final bySol = AppConfig.marsPhotosUri(
        rover: 'curiosity',
        sol: 1000,
        camera: 'NAVCAM',
      );
      expect(bySol.path, '/mars-photos/api/v1/rovers/curiosity/photos');
      expect(bySol.queryParameters['sol'], '1000');
      expect(bySol.queryParameters['camera'], 'NAVCAM');
      expect(bySol.queryParameters.containsKey('earth_date'), isFalse);

      final byDate = AppConfig.marsPhotosUri(
        rover: 'perseverance',
        earthDate: DateTime(2021, 3, 1),
      );
      expect(byDate.queryParameters['earth_date'], '2021-03-01');
      expect(byDate.queryParameters.containsKey('sol'), isFalse);
    });

    test('neoFeedUri builds the feed query for a date range', () {
      final uri = AppConfig.neoFeedUri(
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 12, 3),
      );
      expect(uri.host, 'api.nasa.gov');
      expect(uri.path, '/neo/rest/v1/feed');
      expect(uri.queryParameters['start_date'], '2026-11-26');
      expect(uri.queryParameters['end_date'], '2026-12-03');
      expect(uri.queryParameters['api_key'], 'DEMO_KEY');
    });

    test('isNeoRangeValid allows at most 7 days', () {
      // 26 Nov – 3 Dec is 7 days apart (8 calendar dates) and is what
      // the live API accepts.
      expect(
        AppConfig.isNeoRangeValid(
          DateTime(2026, 11, 26),
          DateTime(2026, 12, 3),
        ),
        isTrue,
      );
      expect(
        AppConfig.isNeoRangeValid(
          DateTime(2026, 11, 26),
          DateTime(2026, 11, 26),
        ),
        isTrue,
      );
      // 8 days apart is what the live API rejects with HTTP 400.
      expect(
        AppConfig.isNeoRangeValid(
          DateTime(2026, 11, 26),
          DateTime(2026, 12, 4),
        ),
        isFalse,
      );
      // End before start is never valid.
      expect(
        AppConfig.isNeoRangeValid(
          DateTime(2026, 12, 3),
          DateTime(2026, 11, 26),
        ),
        isFalse,
      );
    });
  });
}
