import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/theme/app_theme.dart';
import 'package:nasa_explorer/features/apod/domain/entities/apod.dart';
import 'package:nasa_explorer/features/mars/domain/entities/mars_photo.dart';
import 'package:nasa_explorer/features/saved/data/saved_repository.dart';
import 'package:nasa_explorer/features/saved/domain/entities/saved_item.dart';
import 'package:nasa_explorer/features/saved/presentation/pages/saved_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Apod _apod() => Apod(
  date: DateTime(2026, 11, 26),
  title: 'Eye in the Sky: The Milky Way over Lençóis',
  explanation: 'Beauty is in the eye of the beholder.',
  url: 'https://example.com/apod.jpg',
  mediaType: 'image',
  hdUrl: 'https://example.com/apod-hd.jpg',
);

MarsPhoto _marsPhoto() => MarsPhoto(
  id: 102693,
  sol: 1000,
  earthDate: DateTime(2015, 5, 30),
  imgSrc: 'https://example.com/mars1.jpg',
  cameraName: 'NAVCAM',
  cameraFullName: 'Navigation Camera',
  roverName: 'Curiosity',
  roverStatus: 'active',
);

Future<SavedRepository> _repositoryWith(List<SavedItem> items) async {
  SharedPreferences.setMockInitialValues({
    SavedRepository.storageKey: SavedItem.encodeList(items),
  });
  final prefs = await SharedPreferences.getInstance();
  return SavedRepository(preferences: prefs);
}

Future<void> _pumpSavedPage(
  WidgetTester tester,
  SavedRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: SavedPage(repository: repository),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('SavedPage', () {
    testWidgets('shows the empty state when nothing is saved', (tester) async {
      final repository = await _repositoryWith([]);
      await _pumpSavedPage(tester, repository);

      expect(find.text('Abhi kuch save nahi kiya'), findsOneWidget);
      expect(
        find.text(
          'Tap the heart on a picture or a Mars photo to save it here.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('lists saved APOD and Mars items, newest first', (
      tester,
    ) async {
      final repository = await _repositoryWith([
        SavedItem.fromMarsPhoto(_marsPhoto()),
        SavedItem.fromApod(_apod()),
      ]);
      await _pumpSavedPage(tester, repository);

      expect(
        find.text('Eye in the Sky: The Milky Way over Lençóis'),
        findsOneWidget,
      );
      expect(find.text('Mars photo — Sol 1000'), findsOneWidget);
      expect(find.text('APOD • 2026-11-26'), findsOneWidget);
      expect(find.text('Mars photo • 2015-05-30 • NAVCAM'), findsOneWidget);
    });

    testWidgets('removes an item with the delete button', (tester) async {
      final repository = await _repositoryWith([
        SavedItem.fromMarsPhoto(_marsPhoto()),
        SavedItem.fromApod(_apod()),
      ]);
      await _pumpSavedPage(tester, repository);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Mars photo — Sol 1000'), findsNothing);
      expect(
        find.text('Eye in the Sky: The Milky Way over Lençóis'),
        findsOneWidget,
      );
      expect(await repository.contains('mars:102693'), isFalse);
    });

    testWidgets('opens the saved APOD detail on tap', (tester) async {
      final repository = await _repositoryWith([SavedItem.fromApod(_apod())]);
      await _pumpSavedPage(tester, repository);

      await tester.tap(find.text('Eye in the Sky: The Milky Way over Lençóis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Saved picture'), findsOneWidget);
      expect(
        find.text('Beauty is in the eye of the beholder.'),
        findsOneWidget,
      );
    });

    testWidgets('opens the saved Mars photo detail on tap', (tester) async {
      final repository = await _repositoryWith([
        SavedItem.fromMarsPhoto(_marsPhoto()),
      ]);
      await _pumpSavedPage(tester, repository);

      await tester.tap(find.text('Mars photo — Sol 1000'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Navigation Camera'), findsWidgets);
      expect(find.text('102693'), findsOneWidget);
    });
  });
}
