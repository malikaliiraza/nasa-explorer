import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/near_earth_object.dart';
import '../models/neo_model.dart';

/// Fetches Near Earth Objects from the NASA NeoWs feed
/// (`api.nasa.gov/neo/rest/v1/feed`).
///
/// The feed was verified live 2026-11-26: HTTP 200 for
/// 2026-11-26..2026-12-03 with 47 objects (6 potentially hazardous),
/// and HTTP 400 for any range longer than 7 days. The repository
/// enforces the 7-day limit itself so the API error is never hit by
/// accident, and returns the objects sorted by close-approach time.
/// No object is ever invented.
class NeoRepository {
  NeoRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Fetches the objects whose close approach falls in
  /// [startDate]..[endDate] (inclusive). The range must satisfy
  /// [AppConfig.isNeoRangeValid] — at most 7 days apart.
  Future<List<NearEarthObject>> fetchFeed({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!AppConfig.isNeoRangeValid(startDate, endDate)) {
      throw ApiException(
        'Date range can be at most ${AppConfig.neoFeedMaxDays} days. '
        'Choose a shorter range.',
      );
    }
    final json = await _apiClient.getJson(
      AppConfig.neoFeedUri(startDate: startDate, endDate: endDate),
    );
    final objects = json['near_earth_objects'];
    if (objects is! Map<String, dynamic>) {
      throw ApiException('Unexpected response from NASA API.');
    }
    final result = <NearEarthObject>[];
    for (final day in objects.values) {
      if (day is! List) continue;
      for (final entry in day) {
        if (entry is Map<String, dynamic>) {
          final neo = NeoModel.tryFromJson(entry);
          if (neo != null) result.add(neo);
        }
      }
    }
    result.sort((a, b) {
      final aEpoch = a.closeApproachEpochMs ?? 0;
      final bEpoch = b.closeApproachEpochMs ?? 0;
      if (aEpoch != bEpoch) return aEpoch.compareTo(bEpoch);
      return a.closeApproachDate.compareTo(b.closeApproachDate);
    });
    return result;
  }

  void close() => _apiClient.close();
}
