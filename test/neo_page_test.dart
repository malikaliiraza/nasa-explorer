import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/network/api_exception.dart';
import 'package:nasa_explorer/core/theme/app_theme.dart';
import 'package:nasa_explorer/features/neo/data/repositories/neo_repository.dart';
import 'package:nasa_explorer/features/neo/domain/entities/near_earth_object.dart';
import 'package:nasa_explorer/features/neo/presentation/pages/neo_page.dart';

NearEarthObject _neo({
  String id = '3063823',
  String name = '(2000 WP19)',
  bool hazardous = false,
  DateTime? date,
  int epochMs = 1795731000000,
}) => NearEarthObject(
  id: id,
  name: name,
  absoluteMagnitudeH: 22.7,
  diameterMinKm: 0.0766,
  diameterMaxKm: 0.1714,
  isPotentiallyHazardous: hazardous,
  closeApproachDate: date ?? DateTime(2026, 11, 26),
  closeApproachDateFull: '2026-Nov-26 22:10',
  closeApproachEpochMs: epochMs,
  missDistanceKm: 62049460.97,
  missDistanceLunar: 161.35,
  relativeVelocityKmh: 77656.31,
  relativeVelocityKms: 21.57,
  orbitingBody: 'Earth',
  nasaJplUrl: 'https://ssd.jpl.nasa.gov/tools/sbdb_lookup.html#/?sstr=$id',
);

/// Fake repository with controllable objects / errors.
class _FakeNeoRepository extends NeoRepository {
  _FakeNeoRepository({this.objects = const [], this.error});

  final List<NearEarthObject> objects;
  final Object? error;

  DateTime? lastStartDate;
  DateTime? lastEndDate;
  int calls = 0;

  @override
  Future<List<NearEarthObject>> fetchFeed({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    lastStartDate = startDate;
    lastEndDate = endDate;
    calls++;
    if (error != null && calls == 1) throw error!;
    return objects;
  }
}

Future<void> _pumpNeoPage(
  WidgetTester tester,
  NeoRepository repository, {
  DateTime? startDate,
  DateTime? endDate,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: NeoPage(
        repository: repository,
        initialStartDate: startDate ?? DateTime(2026, 11, 26),
        initialEndDate: endDate ?? DateTime(2026, 12, 3),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  group('NeoPage', () {
    testWidgets('shows grouped asteroids with hazard badges', (tester) async {
      final repository = _FakeNeoRepository(
        objects: [
          _neo(),
          _neo(
            id: '999',
            name: '217628 Lugh (1990 HA)',
            hazardous: true,
            date: DateTime(2026, 11, 27),
            epochMs: 1795817400000,
          ),
        ],
      );
      await _pumpNeoPage(tester, repository);

      expect(find.text('(2000 WP19)'), findsOneWidget);
      expect(find.text('217628 Lugh (1990 HA)'), findsOneWidget);
      expect(find.text('Potentially hazardous'), findsOneWidget);
      expect(find.text('Safe'), findsOneWidget);
      expect(find.text('77–171 m'), findsWidgets);
      expect(
        find.text('2 asteroids in this range • 1 potentially hazardous'),
        findsOneWidget,
      );
      // Grouped under their close-approach days.
      expect(find.textContaining('26 Nov 2026'), findsOneWidget);
      expect(find.textContaining('27 Nov 2026'), findsOneWidget);
      // The requested range is passed through unchanged.
      expect(repository.lastStartDate, DateTime(2026, 11, 26));
      expect(repository.lastEndDate, DateTime(2026, 12, 3));
    });

    testWidgets('shows the honest empty state when there are no objects', (
      tester,
    ) async {
      await _pumpNeoPage(tester, _FakeNeoRepository(objects: []));

      expect(find.text('Is range mein koi asteroid nahi mila'), findsOneWidget);
      expect(find.text('Try another date range.'), findsOneWidget);
    });

    testWidgets('shows the error and retries successfully', (tester) async {
      final repository = _FakeNeoRepository(
        objects: [_neo()],
        error: ApiException('Request timed out.'),
      );
      await _pumpNeoPage(tester, repository);

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Request timed out.'), findsOneWidget);

      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('(2000 WP19)'), findsOneWidget);
      expect(repository.calls, 2);
    });

    testWidgets('refuses a range longer than 7 days without calling the API', (
      tester,
    ) async {
      final repository = _FakeNeoRepository(objects: [_neo()]);
      await _pumpNeoPage(
        tester,
        repository,
        startDate: DateTime(2026, 11, 26),
        endDate: DateTime(2026, 12, 4),
      );

      expect(
        find.text('Date range can be at most 7 days. Choose a shorter range.'),
        findsOneWidget,
      );
      expect(repository.calls, 0);
    });

    testWidgets('opens the asteroid detail on tap', (tester) async {
      await _pumpNeoPage(tester, _FakeNeoRepository(objects: [_neo()]));

      await tester.tap(find.text('(2000 WP19)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Absolute magnitude'), findsOneWidget);
      expect(find.text('H 22.7'), findsOneWidget);
      expect(find.text('Close approach'), findsOneWidget);
      expect(find.text('2026-Nov-26 22:10'), findsOneWidget);
      expect(find.text('View on NASA JPL database'), findsOneWidget);
    });
  });
}
