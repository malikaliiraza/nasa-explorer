/// Astronomy Picture of the Day, as a domain entity.
/// Pure data — no JSON or network knowledge lives here.
class Apod {
  const Apod({
    required this.date,
    required this.title,
    required this.explanation,
    required this.url,
    required this.mediaType,
    this.hdUrl,
    this.thumbnailUrl,
    this.copyright,
  });

  final DateTime date;
  final String title;
  final String explanation;
  final String url;
  final String mediaType;
  final String? hdUrl;
  final String? thumbnailUrl;
  final String? copyright;

  bool get isVideo => mediaType == 'video';
  bool get isImage => mediaType == 'image';

  /// True when NASA returned its generic logo instead of a real picture.
  ///
  /// Since APOD moved to science.nasa.gov (end of September 2026) the
  /// legacy api.nasa.gov endpoint answers HTTP 200 with the title
  /// "NASA Science" and the NASA logo as `url`/`hdurl` for every date.
  /// The app now reads the new apod-basic endpoint, but this check stays
  /// as a safety net: a 200 with junk inside must never be shown as if
  /// it were the real picture of the day.
  bool get isPlaceholder =>
      title == 'NASA Science' &&
      (url.contains('nasa-logo') ||
          (hdUrl != null && hdUrl!.contains('nasa-logo')));

  /// Best image to display: HD still when available, otherwise [url].
  /// For videos this is the thumbnail when NASA provides one.
  String? get displayImageUrl {
    if (isImage) return hdUrl ?? url;
    return thumbnailUrl;
  }
}
