import '../../../../core/utils/html_text.dart';
import '../../domain/entities/apod.dart';

/// JSON DTO for APOD.
///
/// Two shapes are supported:
///
/// * **apod-basic** (`science.nasa.gov/wp-json/wp/v2/apod-basic`) — the
///   current source. Returns a list of entries with plain `title`, HTML
///   `explanation` (starting with "Explanation:" and ending with
///   "Tomorrow's picture:"), `media_type` (`image` / `video` / `iframe`),
///   `url` (the article permalink), `hdurl` (the direct image, also the
///   poster frame for videos) and HTML `copyright` / `credit`.
///   Use [ApodModel.fromBasicJson].
///
/// * **Legacy** (`api.nasa.gov/planetary/apod`) — kept only so old payloads
///   still parse in tests. NASA moved APOD to science.nasa.gov at the end
///   of September 2026; the legacy endpoint now returns a NASA-logo
///   placeholder titled "NASA Science" for every date and is retired on
///   1 December 2026. Use [ApodModel.fromJson].
///
/// Optional fields (`hdurl`, `copyright`) may be absent — parsing must
/// not throw when they are missing.
class ApodModel extends Apod {
  const ApodModel({
    required super.date,
    required super.title,
    required super.explanation,
    required super.url,
    required super.mediaType,
    super.hdUrl,
    super.thumbnailUrl,
    super.copyright,
  });

  /// Parses one entry from the apod-basic endpoint.
  factory ApodModel.fromBasicJson(Map<String, dynamic> json) {
    final rawDate = json['date'] as String? ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    final rawMediaType = json['media_type'] as String? ?? 'image';
    // The new endpoint also uses "iframe" for embedded videos.
    final isVideo = rawMediaType == 'video' || rawMediaType == 'iframe';
    final hdUrl = json['hdurl'] as String?;
    final articleUrl = json['url'] as String? ?? '';
    final copyright = HtmlText.plain(
      json['copyright'] as String? ?? json['credit'] as String?,
    );
    return ApodModel(
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      title: json['title'] as String? ?? 'Untitled',
      explanation: _cleanExplanation(json['explanation'] as String? ?? ''),
      // Images link straight to the picture; videos open the article page
      // (the video itself plays there) with hdurl as the poster frame.
      url: isVideo ? articleUrl : (hdUrl ?? articleUrl),
      mediaType: isVideo ? 'video' : 'image',
      hdUrl: hdUrl,
      thumbnailUrl: isVideo ? hdUrl : null,
      copyright: copyright.isEmpty ? null : copyright,
    );
  }

  /// Strips the "Explanation:" label and the trailing "Tomorrow's
  /// picture:" note from the apod-basic HTML explanation, then returns
  /// plain text.
  static String _cleanExplanation(String html) {
    var text = HtmlText.plain(html);
    const tomorrowMarker = "Tomorrow's picture:";
    final tomorrowIndex = text.indexOf(tomorrowMarker);
    if (tomorrowIndex >= 0) {
      text = text.substring(0, tomorrowIndex).trim();
    }
    const label = 'Explanation:';
    if (text.startsWith(label)) {
      text = text.substring(label.length).trim();
    }
    return text;
  }

  /// Parses the legacy api.nasa.gov payload. Kept for backwards
  /// compatibility in tests; the app no longer calls this endpoint.
  factory ApodModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'] as String? ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    return ApodModel(
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      title: json['title'] as String? ?? 'Untitled',
      explanation: json['explanation'] as String? ?? '',
      url: json['url'] as String? ?? '',
      mediaType: json['media_type'] as String? ?? 'image',
      hdUrl: json['hdurl'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      copyright: json['copyright'] as String?,
    );
  }
}
