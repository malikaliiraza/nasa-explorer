import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/network/api_exception.dart';
import 'package:nasa_explorer/core/theme/app_theme.dart';
import 'package:nasa_explorer/features/apod/data/repositories/apod_repository.dart';
import 'package:nasa_explorer/features/apod/domain/entities/apod.dart';
import 'package:nasa_explorer/features/apod/presentation/pages/apod_page.dart';

Apod _imageApod() => Apod(
  date: DateTime(2026, 11, 26),
  title: 'A Galaxy Far Away',
  explanation: 'A beautiful galaxy photographed by Hubble.',
  url: 'https://example.com/image.jpg',
  mediaType: 'image',
  hdUrl: 'https://example.com/image-hd.jpg',
  copyright: 'NASA / ESA',
);

Apod _videoApod() => Apod(
  date: DateTime(2026, 11, 25),
  title: 'A Trip to the Moon',
  explanation: 'A video tour of the Moon.',
  url: 'https://www.youtube.com/watch?v=example',
  mediaType: 'video',
  thumbnailUrl: 'https://example.com/thumb.jpg',
);

/// Fake repository: returns [result] or throws [errorToThrow] on the
/// first call, then returns [result] on later calls (for retry tests).
class _FakeApodRepository extends ApodRepository {
  _FakeApodRepository({required this.result, this.errorToThrow});

  final Apod result;
  final Object? errorToThrow;
  int calls = 0;

  @override
  Future<Apod> fetchApod({DateTime? date}) async {
    calls++;
    if (errorToThrow != null && calls == 1) throw errorToThrow!;
    return result;
  }
}

Future<void> _pumpApodPage(
  WidgetTester tester,
  ApodRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: ApodPage(
        repository: repository,
        initialDate: DateTime(2026, 11, 26),
      ),
    ),
  );
  // Let the FutureBuilder complete. Avoid pumpAndSettle: the image
  // widget keeps a network request pending in tests.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  group('ApodPage', () {
    testWidgets('shows the title and explanation after loading', (
      tester,
    ) async {
      await _pumpApodPage(tester, _FakeApodRepository(result: _imageApod()));

      expect(find.text('A Galaxy Far Away'), findsOneWidget);
      expect(
        find.text('A beautiful galaxy photographed by Hubble.'),
        findsOneWidget,
      );
      expect(find.textContaining('2026-11-26'), findsWidgets);
    });

    testWidgets('shows a video entry with a Watch video button', (
      tester,
    ) async {
      await _pumpApodPage(tester, _FakeApodRepository(result: _videoApod()));

      expect(find.text('A Trip to the Moon'), findsOneWidget);
      expect(find.text('Watch video'), findsOneWidget);
    });

    testWidgets('shows an error view and retries successfully', (tester) async {
      final repository = _FakeApodRepository(
        result: _imageApod(),
        errorToThrow: ApiException('No internet connection.'),
      );
      await _pumpApodPage(tester, repository);

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('No internet connection.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('A Galaxy Far Away'), findsOneWidget);
      expect(repository.calls, 2);
    });

    testWidgets('shows a placeholder notice instead of the NASA logo', (
      tester,
    ) async {
      final placeholder = Apod(
        date: DateTime(2026, 11, 26),
        title: 'NASA Science',
        explanation: 'Beauty is in the eye of the beholder.',
        url: 'https://science.nasa.gov/wp-content/themes/nasa-child/assets/images/nasa-logo@2x.png',
        mediaType: 'image',
        hdUrl: 'https://science.nasa.gov/wp-content/themes/nasa-child/assets/images/nasa-logo@2x.png',
      );
      await _pumpApodPage(tester, _FakeApodRepository(result: placeholder));

      // The real explanation is still shown, but the logo is never
      // presented as the picture: the notice and the placeholder panel
      // appear instead.
      expect(
        find.textContaining('placeholder image for this date'),
        findsOneWidget,
      );
      expect(find.text('NASA placeholder image'), findsOneWidget);
      expect(
        find.text('Beauty is in the eye of the beholder.'),
        findsOneWidget,
      );
    });
  });
}
