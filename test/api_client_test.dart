import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nasa_explorer/core/network/api_client.dart';
import 'package:nasa_explorer/core/network/api_exception.dart';

void main() {
  group('ApiClient.getJson', () {
    test('returns the decoded map on HTTP 200', () async {
      final client = ApiClient(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({'title': 'Test', 'date': '2026-11-26'}),
            200,
          );
        }),
      );
      final result = await client.getJson(
        Uri.parse('https://api.nasa.gov/planetary/apod'),
      );
      expect(result['title'], 'Test');
    });

    test(
      'maps a NASA 500 error body to ApiException with its message',
      () async {
        final client = ApiClient(
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'code': 500,
                'msg': 'Internal Service Error',
                'service_version': 'v1',
              }),
              500,
            );
          }),
        );
        expect(
          () =>
              client.getJson(Uri.parse('https://api.nasa.gov/planetary/apod')),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 500)
                .having((e) => e.message, 'message', 'Internal Service Error'),
          ),
        );
      },
    );

    test('maps HTTP 429 to a rate-limit ApiException', () async {
      final client = ApiClient(
        client: MockClient((request) async {
          return http.Response('Too Many Requests', 429);
        }),
      );
      expect(
        () => client.getJson(Uri.parse('https://api.nasa.gov/planetary/apod')),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.message, 'message', contains('rate limit')),
        ),
      );
    });
  });

  group('ApiClient.getJsonList', () {
    test('returns the decoded list on HTTP 200', () async {
      final client = ApiClient(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode([
              {'date': '2026-11-26', 'title': 'First'},
              {'date': '2026-11-25', 'title': 'Second'},
            ]),
            200,
          );
        }),
      );
      final result = await client.getJsonList(
        Uri.parse('https://science.nasa.gov/wp-json/wp/v2/apod-basic'),
      );
      expect(result, hasLength(2));
      expect(result.first['title'], 'First');
    });

    test('returns an empty list when the body is []', () async {
      final client = ApiClient(
        client: MockClient((request) async {
          return http.Response('[]', 200);
        }),
      );
      final result = await client.getJsonList(
        Uri.parse('https://science.nasa.gov/wp-json/wp/v2/apod-basic'),
      );
      expect(result, isEmpty);
    });

    test('maps an HTML 404 body to ApiException with status 404', () async {
      // The dead Mars Photos API answers with a Heroku "No such app"
      // HTML page, not JSON — the client must still surface a stable
      // ApiException with the status code attached.
      final client = ApiClient(
        client: MockClient((request) async {
          return http.Response(
            '<!DOCTYPE html><title>No such app</title>',
            404,
            headers: {'content-type': 'text/html; charset=utf-8'},
          );
        }),
      );
      expect(
        () => client.getJson(
          Uri.parse(
            'https://api.nasa.gov/mars-photos/api/v1/manifests/curiosity',
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', contains('404')),
        ),
      );
    });
  });
}
