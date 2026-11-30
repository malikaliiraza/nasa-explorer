import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/network/api_exception.dart';
import 'package:nasa_explorer/core/theme/app_theme.dart';
import 'package:nasa_explorer/features/mars/data/repositories/mars_repository.dart';
import 'package:nasa_explorer/features/mars/domain/entities/mars_photo.dart';
import 'package:nasa_explorer/features/mars/domain/entities/mars_rover.dart';
import 'package:nasa_explorer/features/mars/domain/entities/rover_manifest.dart';
import 'package:nasa_explorer/features/mars/presentation/pages/mars_page.dart';

RoverManifest _curiosityManifest() => RoverManifest(
  name: 'Curiosity',
  landingDate: DateTime(2012, 8, 6),
  launchDate: DateTime(2011, 11, 26),
  status: 'active',
  maxSol: 4000,
  maxDate: DateTime(2026, 11, 20),
  totalPhotos: 100000,
  cameras: ['FHAZ', 'NAVCAM'],
);

RoverManifest _perseveranceManifest() => RoverManifest(
  name: 'Perseverance',
  landingDate: DateTime(2021, 2, 18),
  launchDate: DateTime(2020, 7, 30),
  status: 'active',
  maxSol: 1500,
  maxDate: DateTime(2026, 11, 20),
  totalPhotos: 50000,
  cameras: ['NAVCAM_LEFT', 'NAVCAM_RIGHT'],
);

MarsPhoto _photo() => MarsPhoto(
  id: 102693,
  sol: 1000,
  earthDate: DateTime(2015, 5, 30),
  imgSrc: 'https://example.com/mars1.jpg',
  cameraName: 'NAVCAM',
  cameraFullName: 'Navigation Camera',
  roverName: 'Curiosity',
  roverStatus: 'active',
);

/// Fake repository with controllable manifest / photos / errors.
class _FakeMarsRepository extends MarsRepository {
  _FakeMarsRepository({
    this.photos = const [],
    this.manifestError,
    this.photosError,
    this.failPhotosCall = 1,
  });

  final List<MarsPhoto> photos;
  final Object? manifestError;
  final Object? photosError;

  /// Which photos call (1-based) throws [photosError]. Defaults to the
  /// first call; set to 2 to fail a later reload after a good first load.
  final int failPhotosCall;

  final List<MarsRover> manifestCalls = [];
  MarsRover? lastPhotosRover;
  int? lastPhotosSol;
  DateTime? lastPhotosEarthDate;
  String? lastPhotosCamera;
  int photosCalls = 0;

  @override
  Future<RoverManifest> fetchManifest(MarsRover rover) async {
    manifestCalls.add(rover);
    if (manifestError != null && manifestCalls.length == 1) {
      throw manifestError!;
    }
    return rover == MarsRover.perseverance
        ? _perseveranceManifest()
        : _curiosityManifest();
  }

  @override
  Future<List<MarsPhoto>> fetchPhotos({
    required MarsRover rover,
    int? sol,
    DateTime? earthDate,
    String? camera,
  }) async {
    lastPhotosRover = rover;
    lastPhotosSol = sol;
    lastPhotosEarthDate = earthDate;
    lastPhotosCamera = camera;
    photosCalls++;
    if (photosError != null && photosCalls == failPhotosCall) {
      throw photosError!;
    }
    return photos;
  }
}

Future<void> _pumpMarsPage(
  WidgetTester tester,
  MarsRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: MarsPage(repository: repository),
    ),
  );
  // Let the manifest future, then the photos future, complete. Avoid
  // pumpAndSettle: the image widget keeps a network request pending.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  group('MarsPage', () {
    testWidgets('shows the photo grid after loading', (tester) async {
      final repository = _FakeMarsRepository(photos: [_photo()]);
      await _pumpMarsPage(tester, repository);

      expect(find.text('Curiosity'), findsWidgets);
      expect(find.text('Sol 1000'), findsOneWidget);
      expect(find.text('NAVCAM'), findsOneWidget);
      // The manifest's max date becomes the default query date.
      expect(repository.lastPhotosEarthDate, DateTime(2026, 11, 20));
      expect(repository.lastPhotosSol, isNull);
    });

    testWidgets('shows the honest empty state when there are no photos', (
      tester,
    ) async {
      await _pumpMarsPage(tester, _FakeMarsRepository(photos: []));

      expect(find.text('Is date par koi photo nahi mili'), findsOneWidget);
      expect(find.text('Try another date, Sol, or camera.'), findsOneWidget);
    });

    testWidgets('shows the service-unavailable error and retries', (
      tester,
    ) async {
      final repository = _FakeMarsRepository(
        photos: [_photo()],
        manifestError: ApiException(
          'Mars Photos service is currently unavailable — NASA returned '
          '404 for this request. Please try again later.',
          statusCode: 404,
        ),
      );
      await _pumpMarsPage(tester, repository);

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.textContaining('currently unavailable'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Sol 1000'), findsOneWidget);
      expect(repository.manifestCalls, hasLength(2));
    });

    testWidgets('shows the photos error and retries successfully', (
      tester,
    ) async {
      final repository = _FakeMarsRepository(
        photos: [_photo()],
        photosError: ApiException('Request timed out.'),
      );
      await _pumpMarsPage(tester, repository);

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Request timed out.'), findsOneWidget);

      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Sol 1000'), findsOneWidget);
      expect(repository.photosCalls, 2);
    });

    testWidgets(
      'Day 5 regression: shows the photos error with Retry when a later '
      'load fails',
      (tester) async {
        // First load succeeds, so the grid is on screen. A later load
        // that fails must still show the error view: the error is set in
        // the photo future's catchError, and without a rebuild the page
        // keeps the stale (null) error and shows the empty state instead.
        final repository = _FakeMarsRepository(
          photos: [_photo()],
          photosError: ApiException('Request timed out.'),
          failPhotosCall: 2,
        );
        await _pumpMarsPage(tester, repository);
        expect(find.text('Sol 1000'), findsOneWidget);

        await tester.tap(find.text('Load photos'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.text('Request timed out.'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('Is date par koi photo nahi mili'), findsNothing);

        await tester.ensureVisible(find.text('Try again'));
        await tester.tap(find.text('Try again'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Sol 1000'), findsOneWidget);
        expect(repository.photosCalls, 3);
      },
    );

    testWidgets('switching rover reloads that rover manifest', (tester) async {
      final repository = _FakeMarsRepository(photos: [_photo()]);
      await _pumpMarsPage(tester, repository);

      await tester.tap(find.text('Curiosity'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Perseverance'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(repository.manifestCalls, contains(MarsRover.perseverance));
      expect(repository.lastPhotosRover, MarsRover.perseverance);
    });

    testWidgets('Sol mode queries by Sol', (tester) async {
      final repository = _FakeMarsRepository(photos: [_photo()]);
      await _pumpMarsPage(tester, repository);

      await tester.tap(find.text('Sol'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '1000');
      await tester.tap(find.text('Load photos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(repository.lastPhotosSol, 1000);
      expect(repository.lastPhotosEarthDate, isNull);
      expect(find.text('Sol 1000'), findsOneWidget);
    });

    testWidgets('opens the photo detail on tap', (tester) async {
      final repository = _FakeMarsRepository(photos: [_photo()]);
      await _pumpMarsPage(tester, repository);

      // The grid sits below the controls card; bring the card into
      // view first (the 800x600 test viewport is shorter than a phone).
      // No pumpAndSettle: the image widget keeps a network request
      // pending in tests.
      await tester.ensureVisible(find.text('Sol 1000'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Sol 1000'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Navigation Camera'), findsWidgets);
      expect(find.text('Photo ID'), findsOneWidget);
      expect(find.text('102693'), findsOneWidget);
    });
  });
}
