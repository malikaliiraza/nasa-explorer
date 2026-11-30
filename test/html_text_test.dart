import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/utils/html_text.dart';

void main() {
  group('HtmlText.plain', () {
    test('strips tags and collapses whitespace', () {
      expect(
        HtmlText.plain(
          '<strong>Explanation:</strong> Beauty is <a href="https://example.com">in the eye</a> of the beholder.',
        ),
        'Explanation: Beauty is in the eye of the beholder.',
      );
    });

    test('decodes common entities', () {
      expect(
        HtmlText.plain('Fish &amp; Chips &mdash; it&rsquo;s good'),
        'Fish & Chips — it’s good',
      );
      expect(HtmlText.plain('A &#233; B &#xE9;'), 'A é B é');
    });

    test('returns empty text for null or empty input', () {
      expect(HtmlText.plain(null), isEmpty);
      expect(HtmlText.plain(''), isEmpty);
      expect(HtmlText.plain('<br><br>'), isEmpty);
    });
  });
}
