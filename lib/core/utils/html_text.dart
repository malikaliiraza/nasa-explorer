/// Small HTML-to-plain-text helper.
///
/// NASA's newer endpoints (e.g. the apod-basic WordPress endpoint) return
/// text fields as HTML fragments: titles and explanations carry `<a>` and
/// `<strong>` tags and entities such as `&amp;`. The app only ever shows
/// plain text, so tags are stripped and common entities decoded. No HTML
/// package is needed for this.
class HtmlText {
  HtmlText._();

  static const Map<String, String> _entities = {
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&apos;': "'",
    '&#39;': "'",
    '&#x27;': "'",
    '&nbsp;': ' ',
    '&copy;': '©',
    '&mdash;': '—',
    '&ndash;': '–',
    '&hellip;': '…',
    '&lsquo;': '‘',
    '&rsquo;': '’',
    '&ldquo;': '“',
    '&rdquo;': '”',
  };

  /// Strips HTML tags, decodes entities and collapses whitespace.
  static String plain(String? input) {
    if (input == null || input.isEmpty) return '';
    var text = input.replaceAll(RegExp(r'<[^>]*>'), ' ');
    text = _decodeEntities(text);
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _decodeEntities(String text) {
    var result = text;
    _entities.forEach((entity, value) {
      result = result.replaceAll(entity, value);
    });
    // Numeric character references: &#233; and &#xE9;.
    result = result.replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
      final code = int.tryParse(match.group(1)!);
      return code == null ? match.group(0)! : String.fromCharCode(code);
    });
    result = result.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (match) {
      final code = int.tryParse(match.group(1)!, radix: 16);
      return code == null ? match.group(0)! : String.fromCharCode(code);
    });
    return result;
  }
}
