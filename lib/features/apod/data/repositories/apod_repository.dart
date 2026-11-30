import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/apod.dart';
import '../models/apod_model.dart';

/// Fetches APOD entries from NASA's apod-basic endpoint
/// (`science.nasa.gov/wp-json/wp/v2/apod-basic`, no API key needed).
/// The repository owns the endpoint and the JSON mapping; widgets
/// only ever see the [Apod] entity or an [ApiException].
class ApodRepository {
  ApodRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Fetches the picture for [date], or today's picture when omitted.
  /// The endpoint returns a JSON list; an empty list means there is no
  /// picture for that date (future date, or before 16 June 1995).
  Future<Apod> fetchApod({DateTime? date}) async {
    final list = await _apiClient.getJsonList(
      AppConfig.apodBasicUri(date: date),
    );
    if (list.isEmpty) {
      throw ApiException('No picture for this date. Try another date.');
    }
    final first = list.first;
    if (first is! Map<String, dynamic>) {
      throw ApiException('Unexpected response from NASA API.');
    }
    return ApodModel.fromBasicJson(first);
  }

  void close() => _apiClient.close();
}
