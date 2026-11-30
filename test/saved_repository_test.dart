import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_explorer/features/apod/domain/entities/apod.dart';
import 'package:nasa_explorer/features/mars/domain/entities/mars_photo.dart';
import 'package:nasa_explorer/features/saved/data/saved_repository.dart';
import 'package:nasa_explorer/features/saved/domain/entities/saved_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

Apod _apod() => Apod(
  date: DateTime(2026, 11, 26),
  title: 'Eye in the Sky: The Milky Way over Lençóis',
  explanation: 'Beauty is in the eye of the beholder.',
  url: 'https://example.com/apod.jpg',
  mediaType: 'image',
  hdUrl: 'https://example.com/apod-hd.jpg',
  copyright: 'Photographer',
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

Future<SavedRepository> _freshRepository() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return SavedRepository(preferences: prefs);
}

void main() {
  group('SavedRepository', () {
    test('starts empty', () async {
      final repository = await _freshRepository();
      expect(await repository.load(), isEmpty);
      expect(await repository.contains('apod:2026-11-26'), isFalse);
    });

    test('saves an APOD and loads it back with its payload', () async {
      final repository = await _freshRepository();
      await repository.add(SavedItem.fromApod(_apod()));

      final items = await repository.load();
      expect(items, hasLength(1));
      expect(items.first.kind, SavedItemKind.apod);
      expect(items.first.id, 'apod:2026-11-26');
      expect(items.first.title, contains('Milky Way'));
      expect(items.first.imageUrl, 'https://example.com/apod-hd.jpg');
      expect(await repository.contains('apod:2026-11-26'), isTrue);

      // The saved payload rebuilds the original APOD entry.
      final rebuilt = items.first.apod;
      expect(rebuilt, isNotNull);
      expect(rebuilt!.title, _apod().title);
      expect(rebuilt.explanation, _apod().explanation);
      expect(rebuilt.date, DateTime(2026, 11, 26));
    });

    test('saves a Mars photo and rebuilds it', () async {
      final repository = await _freshRepository();
      await repository.add(SavedItem.fromMarsPhoto(_marsPhoto()));

      final items = await repository.load();
      expect(items, hasLength(1));
      expect(items.first.kind, SavedItemKind.mars);
      expect(items.first.id, 'mars:102693');
      expect(items.first.title, 'Mars photo — Sol 1000');

      final rebuilt = items.first.marsPhoto;
      expect(rebuilt, isNotNull);
      expect(rebuilt!.sol, 1000);
      expect(rebuilt.cameraName, 'NAVCAM');
      expect(rebuilt.roverName, 'Curiosity');
    });

    test('adding the same item twice does not duplicate it', () async {
      final repository = await _freshRepository();
      await repository.add(SavedItem.fromApod(_apod()));
      await repository.add(SavedItem.fromApod(_apod()));

      expect(await repository.load(), hasLength(1));
    });

    test('keeps APOD and Mars items together, newest first', () async {
      final repository = await _freshRepository();
      await repository.add(SavedItem.fromApod(_apod()));
      await repository.add(SavedItem.fromMarsPhoto(_marsPhoto()));

      final items = await repository.load();
      expect(items, hasLength(2));
      expect(items.first.kind, SavedItemKind.mars);
      expect(items.last.kind, SavedItemKind.apod);
    });

    test('removes an item and leaves the rest', () async {
      final repository = await _freshRepository();
      await repository.add(SavedItem.fromApod(_apod()));
      await repository.add(SavedItem.fromMarsPhoto(_marsPhoto()));
      await repository.remove('apod:2026-11-26');

      final items = await repository.load();
      expect(items, hasLength(1));
      expect(items.first.id, 'mars:102693');
      expect(await repository.contains('apod:2026-11-26'), isFalse);
    });

    test('items persist across repository instances', () async {
      // Like an app restart: a new repository over the same storage.
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = SavedRepository(preferences: prefs);
      await first.add(SavedItem.fromApod(_apod()));

      final second = SavedRepository(preferences: prefs);
      final items = await second.load();
      expect(items, hasLength(1));
      expect(items.first.id, 'apod:2026-11-26');
    });

    test('a corrupt stored entry does not break loading', () async {
      SharedPreferences.setMockInitialValues({
        SavedRepository.storageKey:
            '[{"kind":"apod","id":"apod:2026-11-26","title":"Good",'
            '"subtitle":"","saved_at":"2026-11-26T00:00:00.000","data":{}}'
            ', not json at all]',
      });
      final prefs = await SharedPreferences.getInstance();
      final repository = SavedRepository(preferences: prefs);

      // The whole list is unparseable, so it loads empty — never throws.
      expect(await repository.load(), isEmpty);
    });
  });
}
