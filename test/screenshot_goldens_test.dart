@Tags(['screenshot'])
// Screenshot goldens — real renders of the real app with REAL live NASA
// data. These are not unit tests with fakes: the pages use their real
// repositories, so APOD comes from science.nasa.gov, NEO from
// api.nasa.gov, and Mars shows the real (currently down) service error.
//
// Why goldens instead of a headless browser: the Chromium in this VM
// refuses to load local-network pages
// (ERR_BLOCKED_BY_LOCAL_NETWORK_ACCESS_CHECKS), even with
// --disable-features=LocalNetworkAccessChecks and even when launched
// directly on the app URL — so no headless-browser screenshot of the
// web build is possible here. The goldens are rendered by Flutter
// itself at 1280x900 with the same widgets, theme and live data the
// user sees in the running app. The method is documented here and in
// the README so nobody mistakes them for browser screenshots.
//
// Network notes: flutter_test replaces HttpClient with a mock that
// fails every request, so this file restores a real client (otherwise
// the APOD picture could never download), and mocks the path_provider
// channel that cached_network_image needs for its disk cache.
// SharedPreferences is mock-initialised; the Saved golden saves a
// real APOD entry fetched live, then renders the Saved tab.
//
// These tests hit live APIs and take ~40s, so they are tagged
// `screenshot` and excluded from the default suite:
//   flutter test --exclude-tags screenshot   # fast hermetic suite
//   flutter test --tags screenshot --update-goldens test/screenshot_goldens_test.dart
//   flutter test --tags screenshot            # verify goldens
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nasa_explorer/core/theme/app_theme.dart';
import 'package:nasa_explorer/features/apod/data/repositories/apod_repository.dart';
import 'package:nasa_explorer/features/apod/presentation/pages/apod_page.dart';
import 'package:nasa_explorer/features/mars/presentation/pages/mars_page.dart';
import 'package:nasa_explorer/features/neo/presentation/pages/neo_page.dart';
import 'package:nasa_explorer/features/saved/data/saved_repository.dart';
import 'package:nasa_explorer/features/saved/domain/entities/saved_item.dart';
import 'package:nasa_explorer/features/saved/presentation/pages/saved_page.dart';

/// Hands back a real HttpClient instead of flutter_test's mock, so
/// CachedNetworkImage can download the real APOD picture.
class _RealHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    // Constructing the client here (instead of calling super) is the
    // whole point of this override: installing this class replaces
    // flutter_test's mock HttpClient with a real one, so
    // CachedNetworkImage can download the real APOD picture.
    return HttpClient(context: context);
  }
}

void main() {
  HttpOverrides? previousOverrides;

  setUpAll(() {
    previousOverrides = HttpOverrides.current;
    HttpOverrides.global = _RealHttpOverrides();
    SharedPreferences.setMockInitialValues({});
    // cached_network_image needs cache dirs via path_provider
    // (flutter_cache_manager uses getApplicationSupportDirectory for
    // its index and getTemporaryDirectory for the file store).
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'getTemporaryDirectory' ||
                methodCall.method == 'getApplicationSupportDirectory' ||
                methodCall.method == 'getApplicationDocumentsDirectory') {
              const dir = '/tmp/nasa-explorer-golden-cache';
              await Directory(dir).create(recursive: true);
              return dir;
            }
            return null;
          },
        );
  });

  tearDownAll(() {
    HttpOverrides.global = previousOverrides;
  });

  /// 1280x900 desktop viewport for every golden.
  void setSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  /// Lets real network I/O complete, then pumps the loaded UI.
  Future<void> waitForLiveData(
    WidgetTester tester, {
    Duration load = const Duration(seconds: 10),
    Duration images = const Duration(seconds: 8),
  }) async {
    await tester.runAsync(() => Future.delayed(load));
    await tester.pump();
    await tester.runAsync(() => Future.delayed(images));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  group('screenshots (live data)', () {
    testWidgets('APOD tab — today\'s real picture', (tester) async {
      setSurface(tester);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark, home: const ApodPage()),
      );
      await tester.pump();
      await waitForLiveData(tester);
      // The real entry loaded (not an error view, not still loading).
      expect(find.text('Something went wrong'), findsNothing);
      expect(find.text('NASA Explorer'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/apod.png'),
      );
    });

    testWidgets('Mars tab — honest service-unavailable error', (tester) async {
      setSurface(tester);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark, home: const MarsPage()),
      );
      await tester.pump();
      await waitForLiveData(
        tester,
        load: const Duration(seconds: 6),
        images: Duration.zero,
      );
      expect(find.text('Mars Rover'), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/mars.png'),
      );
    });

    testWidgets('Asteroids tab — real NEO feed', (tester) async {
      setSurface(tester);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark, home: const NeoPage()),
      );
      await tester.pump();
      await waitForLiveData(tester);
      expect(find.text('Asteroids'), findsOneWidget);
      expect(find.text('Something went wrong'), findsNothing);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/neo.png'),
      );
    });

    testWidgets('Saved tab — one real APOD entry saved', (tester) async {
      setSurface(tester);
      final prefs = await SharedPreferences.getInstance();
      final savedRepository = SavedRepository(preferences: prefs);
      final apod = (await tester.runAsync(
        () => ApodRepository().fetchApod(date: DateTime.now()),
      ))!;
      await savedRepository.add(SavedItem.fromApod(apod));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: SavedPage(repository: savedRepository),
        ),
      );
      await tester.pump();
      await waitForLiveData(
        tester,
        load: const Duration(seconds: 2),
        images: const Duration(seconds: 6),
      );
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text(apod.title), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/saved.png'),
      );
    });
  });
}
