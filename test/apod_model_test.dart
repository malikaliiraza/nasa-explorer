import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/features/apod/data/models/apod_model.dart';

void main() {
  group('ApodModel.fromJson', () {
    test('parses a full image APOD response', () {
      final model = ApodModel.fromJson(const {
        'date': '2026-11-26',
        'title': 'A Galaxy Far Away',
        'explanation': 'A beautiful galaxy photographed by Hubble.',
        'url': 'https://example.com/image.jpg',
        'hdurl': 'https://example.com/image-hd.jpg',
        'media_type': 'image',
        'copyright': 'NASA / ESA',
      });

      expect(model.date, DateTime(2026, 11, 26));
      expect(model.title, 'A Galaxy Far Away');
      expect(model.explanation, contains('Hubble'));
      expect(model.url, 'https://example.com/image.jpg');
      expect(model.hdUrl, 'https://example.com/image-hd.jpg');
      expect(model.copyright, 'NASA / ESA');
      expect(model.isImage, isTrue);
      expect(model.isVideo, isFalse);
      expect(model.displayImageUrl, 'https://example.com/image-hd.jpg');
    });

    test('parses a video APOD response and exposes the thumbnail', () {
      final model = ApodModel.fromJson(const {
        'date': '2026-11-25',
        'title': 'A Trip to the Moon',
        'explanation': 'A video tour of the Moon.',
        'url': 'https://www.youtube.com/watch?v=example',
        'thumbnail_url': 'https://example.com/thumb.jpg',
        'media_type': 'video',
      });

      expect(model.isVideo, isTrue);
      expect(model.isImage, isFalse);
      expect(model.displayImageUrl, 'https://example.com/thumb.jpg');
      expect(model.hdUrl, isNull);
      expect(model.copyright, isNull);
    });

    test('does not throw when optional fields are missing', () {
      final model = ApodModel.fromJson(const {
        'date': '2026-11-24',
        'title': 'Minimal',
        'explanation': 'No optional fields here.',
        'url': 'https://example.com/minimal.jpg',
      });

      expect(model.mediaType, 'image');
      expect(model.hdUrl, isNull);
      expect(model.thumbnailUrl, isNull);
      expect(model.copyright, isNull);
      expect(model.displayImageUrl, 'https://example.com/minimal.jpg');
    });

    test('detects the legacy placeholder payload', () {
      // What api.nasa.gov/planetary/apod returns for every date since
      // APOD moved to science.nasa.gov: HTTP 200, real explanation,
      // but title "NASA Science" and the NASA logo as the image.
      final model = ApodModel.fromJson(const {
        'date': '2026-11-26',
        'title': 'NASA Science',
        'explanation': 'Beauty is in the eye of the beholder.',
        'url': 'https://science.nasa.gov/wp-content/themes/nasa-child/assets/images/nasa-logo@2x.png',
        'hdurl': 'https://science.nasa.gov/wp-content/themes/nasa-child/assets/images/nasa-logo@2x.png',
        'media_type': 'image',
      });

      expect(model.isPlaceholder, isTrue);
      expect(model.isImage, isTrue);
    });

    test('does not flag a real picture as a placeholder', () {
      final model = ApodModel.fromJson(const {
        'date': '2026-11-26',
        'title': 'A Galaxy Far Away',
        'explanation': 'A beautiful galaxy photographed by Hubble.',
        'url': 'https://example.com/image.jpg',
        'hdurl': 'https://example.com/image-hd.jpg',
        'media_type': 'image',
      });

      expect(model.isPlaceholder, isFalse);
    });
  });

  group('ApodModel.fromBasicJson', () {
    test('parses a real apod-basic image entry and cleans the HTML', () {
      final model = ApodModel.fromBasicJson(const {
        'date': '2026-11-26',
        'title': 'Eye in the Sky: The Milky Way over Lençóis',
        'explanation':
            '<strong>Explanation:</strong> <a href="https://example.com">'
            'Beauty is in the eye of the beholder.</a> The Milky Way '
            'shines bright.<br><br><strong>Tomorrow\'s picture:</strong> '
            'what\'s next?',
        'url': 'https://science.nasa.gov/image-article/apod-2026-november-26-eye-in-the-sky-the-milky-way-over-lencois/',
        'hdurl': 'https://assets.science.nasa.gov/dynamicimage/assets/science/cds/apod/apod/2026/november/Milky_Way_Lencois.jpg?w=2576&h=2276&fit=clip',
        'media_type': 'image',
        'copyright':
            '<a href="https://www.instagram.com/igneis.nightscapes/">'
            'Ignacio Fernández</a>',
      });

      expect(model.date, DateTime(2026, 11, 26));
      expect(model.title, 'Eye in the Sky: The Milky Way over Lençóis');
      // The "Explanation:" label, the links and the "Tomorrow's picture"
      // note are all gone; only the plain explanation text remains.
      expect(model.explanation, startsWith('Beauty is in the eye'));
      expect(model.explanation, contains('Milky Way shines bright.'));
      expect(model.explanation, isNot(contains('Tomorrow')));
      expect(model.explanation, isNot(contains('<')));
      expect(model.isImage, isTrue);
      expect(model.isVideo, isFalse);
      expect(model.displayImageUrl, contains('Milky_Way_Lencois.jpg'));
      expect(model.url, contains('Milky_Way_Lencois.jpg'));
      expect(model.copyright, 'Ignacio Fernández');
      expect(model.isPlaceholder, isFalse);
    });

    test('parses a video entry with the article link and poster frame', () {
      final model = ApodModel.fromBasicJson(const {
        'date': '2026-11-25',
        'title': 'SPHEREx Seeing Through Dust',
        'explanation':
            '<strong>Explanation:</strong> What is blocking the center '
            'of the Milky Way?',
        'url': 'https://science.nasa.gov/image-article/apod-2026-november-25-spherex-seeing-through-dust/',
        'hdurl': 'https://assets.science.nasa.gov/dynamicimage/assets/science/cds/apod/apod/2026/november/spherex_1.2micron.png',
        'media_type': 'video',
      });

      expect(model.isVideo, isTrue);
      // The video opens the article page; hdurl is the poster frame.
      expect(
        model.url,
        contains('apod-2026-november-25-spherex-seeing-through-dust'),
      );
      expect(model.displayImageUrl, contains('spherex_1.2micron.png'));
    });

    test('treats iframe media as video', () {
      final model = ApodModel.fromBasicJson(const {
        'date': '2026-11-20',
        'title': 'An embedded video',
        'explanation': '<strong>Explanation:</strong> Watch this.',
        'url': 'https://science.nasa.gov/image-article/example/',
        'hdurl': 'https://assets.science.nasa.gov/example.jpg',
        'media_type': 'iframe',
      });

      expect(model.isVideo, isTrue);
      expect(model.mediaType, 'video');
    });

    test('does not throw when optional fields are missing', () {
      final model = ApodModel.fromBasicJson(const {
        'date': '2024-01-01',
        'title': 'NGC 1232: A Grand Design Spiral Galaxy',
        'explanation': 'A spiral galaxy.',
        'url': 'https://science.nasa.gov/image-article/example/',
        'media_type': 'image',
      });

      expect(model.hdUrl, isNull);
      expect(model.copyright, isNull);
      expect(model.displayImageUrl, model.url);
    });
  });
}
