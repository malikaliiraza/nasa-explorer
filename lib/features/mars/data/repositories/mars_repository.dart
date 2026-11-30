import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/mars_photo.dart';
import '../../domain/entities/mars_rover.dart';
import '../../domain/entities/rover_manifest.dart';
import '../models/mars_photo_model.dart';
import '../models/rover_manifest_model.dart';

/// Fetches Mars rover photos and manifests from the NASA Mars Photos API
/// (`api.nasa.gov/mars-photos/api/v1/...`).
///
/// IMPORTANT — upstream outage (verified 2026-11-26): the Mars Photos API
/// returns HTTP 404 with a Heroku "No such app" HTML page for every
/// request — all four rovers, manifests and photos, by Sol and by Earth
/// date. Independent sources confirm it has been down since at least
/// 2026-09-29, and it is not a key problem (no rate-limit headers, HTML
/// body, identical result for every call). This repository still queries
/// the real endpoint and reports the real status: a 404 is surfaced as a
/// clear "service currently unavailable" error, and an empty photo list
/// as an empty result. No photo is ever invented.
class MarsRepository {
  MarsRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Fetches the manifest for [rover]: max Sol / max date / cameras.
  /// The UI defaults its date picker to the manifest's max date.
  Future<RoverManifest> fetchManifest(MarsRover rover) async {
    try {
      final json = await _apiClient.getJson(
        AppConfig.marsManifestUri(rover.apiName),
      );
      final manifest = json['photo_manifest'];
      if (manifest is! Map<String, dynamic>) {
        throw ApiException('Unexpected response from NASA API.');
      }
      return RoverManifestModel.fromJson(manifest);
    } on ApiException catch (e) {
      throw _mapServiceDown(e);
    }
  }

  /// Fetches photos for [rover] by [sol] or by [earthDate] (exactly one),
  /// optionally filtered by [camera]. Returns an empty list when the
  /// rover took no photos for that Sol / date — the UI shows the honest
  /// empty state for that case.
  Future<List<MarsPhoto>> fetchPhotos({
    required MarsRover rover,
    int? sol,
    DateTime? earthDate,
    String? camera,
  }) async {
    try {
      final json = await _apiClient.getJson(
        AppConfig.marsPhotosUri(
          rover: rover.apiName,
          sol: sol,
          earthDate: earthDate,
          camera: camera,
        ),
      );
      final photos = json['photos'];
      if (photos is! List) {
        throw ApiException('Unexpected response from NASA API.');
      }
      return photos
          .whereType<Map<String, dynamic>>()
          .map(MarsPhotoModel.fromJson)
          .toList();
    } on ApiException catch (e) {
      throw _mapServiceDown(e);
    }
  }

  /// A 404 from the Mars Photos API means the upstream service itself is
  /// gone, not that the request was wrong — say so plainly.
  ApiException _mapServiceDown(ApiException e) {
    if (e.statusCode == 404) {
      return ApiException(
        'Mars Photos service is currently unavailable — NASA returned 404 '
        'for this request. Please try again later.',
        statusCode: 404,
      );
    }
    return e;
  }

  void close() => _apiClient.close();
}
