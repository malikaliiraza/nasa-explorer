import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Thin typed wrapper around `package:http`.
///
/// Every request has a 15-second timeout and maps transport failures to
/// [ApiException]. Widgets and repositories only ever see [ApiException].
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration timeout = Duration(seconds: 15);

  /// Performs a GET and returns the decoded JSON object.
  Future<Map<String, dynamic>> getJson(Uri uri) async {
    final response = await _get(uri);
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw ApiException('Unexpected response from NASA API.');
    } on FormatException {
      throw ApiException('Could not read the response from NASA API.');
    }
  }

  /// Performs a GET and returns the decoded JSON array.
  /// Used by endpoints such as apod-basic that return a list.
  Future<List<dynamic>> getJsonList(Uri uri) async {
    final response = await _get(uri);
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is List<dynamic>) return decoded;
      throw ApiException('Unexpected response from NASA API.');
    } on FormatException {
      throw ApiException('Could not read the response from NASA API.');
    }
  }

  /// Performs the GET with timeout and status/error mapping shared by
  /// [getJson] and [getJsonList]. Returns the raw response on HTTP 200.
  Future<http.Response> _get(Uri uri) async {
    http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw ApiException(
        'Request timed out. Check your connection and try again.',
      );
    } on SocketException {
      throw ApiException(
        'No internet connection. Check your connection and try again.',
      );
    } on HttpException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }

    if (response.statusCode == 200) return response;

    if (response.statusCode == 429) {
      throw ApiException(
        'NASA API rate limit reached. Please wait a little and try again.',
        statusCode: 429,
      );
    }

    // NASA error bodies are usually {"code": 500, "msg": "..."}.
    // Some dead endpoints answer with an HTML error page instead.
    String detail = 'NASA API returned status ${response.statusCode}.';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['msg'] is String) {
        detail = decoded['msg'] as String;
      }
    } on FormatException {
      // Keep the generic detail.
    }
    throw ApiException(detail, statusCode: response.statusCode);
  }

  void close() => _client.close();
}
