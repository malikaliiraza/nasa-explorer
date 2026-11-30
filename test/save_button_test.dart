import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/core/theme/app_theme.dart';
import 'package:nasa_explorer/features/apod/domain/entities/apod.dart';
import 'package:nasa_explorer/features/saved/data/saved_repository.dart';
import 'package:nasa_explorer/features/saved/domain/entities/saved_item.dart';
import 'package:nasa_explorer/features/saved/presentation/widgets/save_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

SavedItem _item() => SavedItem.fromApod(
  Apod(
    date: DateTime(2026, 11, 26),
    title: 'Eye in the Sky: The Milky Way over Lençóis',
    explanation: 'Beauty is in the eye of the beholder.',
    url: 'https://example.com/apod.jpg',
    mediaType: 'image',
    hdUrl: 'https://example.com/apod-hd.jpg',
  ),
);

Future<SavedRepository> _repositoryWith(List<SavedItem> items) async {
  SharedPreferences.setMockInitialValues({
    SavedRepository.storageKey: SavedItem.encodeList(items),
  });
  final prefs = await SharedPreferences.getInstance();
  return SavedRepository(preferences: prefs);
}

Future<void> _pumpSaveButton(
  WidgetTester tester,
  SavedRepository repository,
  SavedItem item,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SaveButton(item: item, repository: repository),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('SaveButton', () {
    testWidgets('saves on tap and shows the filled heart', (tester) async {
      final repository = await _repositoryWith([]);
      final item = _item();
      await _pumpSaveButton(tester, repository, item);

      expect(find.byIcon(Icons.favorite_outline), findsOneWidget);

      await tester.tap(find.byIcon(Icons.favorite_outline));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(await repository.contains(item.id), isTrue);
      expect(find.text('Saved to favourites.'), findsOneWidget);
    });

    testWidgets('starts filled when already saved, removes on tap', (
      tester,
    ) async {
      final item = _item();
      final repository = await _repositoryWith([item]);
      await _pumpSaveButton(tester, repository, item);

      expect(find.byIcon(Icons.favorite), findsOneWidget);

      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(Icons.favorite_outline), findsOneWidget);
      expect(await repository.contains(item.id), isFalse);
      expect(find.text('Removed from favourites.'), findsOneWidget);
    });
  });
}
