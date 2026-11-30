/// App-wide configuration.
///
/// The NASA API key is supplied at build/run time with
/// `--dart-define=NASA_API_KEY=<key>` and is never hardcoded in source.
/// Without a key the public `DEMO_KEY` is used (30 requests/hour), which
/// is enough for local testing.
///
/// APOD no longer uses `api.nasa.gov/planetary/apod`: NASA moved APOD to
/// science.nasa.gov at the end of September 2026 and the legacy endpoint
/// now answers HTTP 200 with a NASA-logo placeholder titled "NASA Science"
/// for every date (it is retired on 1 December 2026). APOD now comes from
/// NASA's WordPress endpoint `science.nasa.gov/wp-json/wp/v2/apod-basic`,
/// which needs no API key and returns the real title, explanation and
/// image. Verified 2026-11-26 for 2024-01-01 and 2026-11-26.
class AppConfig {
  static const String apiKey = String.fromEnvironment(
    'NASA_API_KEY',
    defaultValue: 'DEMO_KEY',
  );

  static const String baseUrl = 'https://api.nasa.gov';

  static const String apodBasicBaseUrl =
      'https://science.nasa.gov/wp-json/wp/v2/apod-basic';

  /// Builds the APOD endpoint URI for [date] (today when omitted).
  ///
  /// The apod-basic endpoint takes a single date as a `yymmdd` range
  /// (`date_from` / `date_to`); without a date it returns the latest entry.
  /// The response is a JSON list with at most one entry for a single date.
  static Uri apodBasicUri({DateTime? date}) {
    final query = <String, String>{'per_page': '1'};
    if (date != null) {
      final short = formatShortDate(date);
      query['date_from'] = short;
      query['date_to'] = short;
    }
    return Uri.parse(apodBasicBaseUrl).replace(queryParameters: query);
  }

  /// Builds the Mars rover manifest URI for [rover] (`curiosity`, ...).
  /// The manifest gives max_sol / max_date / total_photos / cameras.
  static Uri marsManifestUri(String rover) {
    return Uri.parse('$baseUrl/mars-photos/api/v1/manifests/$rover')
        .replace(queryParameters: {'api_key': apiKey});
  }

  /// Builds the Mars rover photos URI.
  /// Exactly one of [sol] or [earthDate] should be given; [camera] is an
  /// optional camera name such as `NAVCAM` or `MAST`.
  static Uri marsPhotosUri({
    required String rover,
    int? sol,
    DateTime? earthDate,
    String? camera,
  }) {
    final query = <String, String>{'api_key': apiKey};
    if (sol != null) query['sol'] = sol.toString();
    if (earthDate != null) query['earth_date'] = formatDate(earthDate);
    if (camera != null && camera.isNotEmpty) query['camera'] = camera;
    return Uri.parse('$baseUrl/mars-photos/api/v1/rovers/$rover/photos')
        .replace(queryParameters: query);
  }

  /// Maximum span the NEO Feed accepts between start and end date.
  /// NASA answers HTTP 400 ("The Feed date limit is only 7 Days") for
  /// any longer range — verified live 2026-11-26.
  static const int neoFeedMaxDays = 7;

  /// Builds the Near Earth Object feed URI for the inclusive date range
  /// [startDate]..[endDate]. The range must satisfy [isNeoRangeValid].
  static Uri neoFeedUri({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return Uri.parse('$baseUrl/neo/rest/v1/feed').replace(
      queryParameters: {
        'start_date': formatDate(startDate),
        'end_date': formatDate(endDate),
        'api_key': apiKey,
      },
    );
  }

  /// True when the NEO date range is one the NASA API will accept:
  /// end on or after start, and at most [neoFeedMaxDays] days apart.
  /// (A 7-day difference covers 8 calendar dates, e.g. 26 Nov – 3 Dec.)
  static bool isNeoRangeValid(DateTime startDate, DateTime endDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (end.isBefore(start)) return false;
    return end.difference(start).inDays <= neoFeedMaxDays;
  }

  /// Formats a [date] as `yyyy-MM-dd` for display and API use.
  static String formatDate(DateTime date) {
    final d = date.toLocal();
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  /// Formats a [date] as `yymmdd` for the apod-basic endpoint.
  static String formatShortDate(DateTime date) {
    final d = date.toLocal();
    final year = (d.year % 100).toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$year$month$day';
  }
}
