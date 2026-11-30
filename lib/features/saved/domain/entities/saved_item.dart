import 'dart:convert';

import '../../../apod/domain/entities/apod.dart';
import '../../../mars/domain/entities/mars_photo.dart';

/// Kind of a saved favourite.
enum SavedItemKind { apod, mars }

/// One saved favourite: an APOD entry or a Mars photo, stored as JSON
/// in SharedPreferences so it survives app restarts.
///
/// The full source payload is kept in [data], so a saved item can be
/// opened again exactly as it was — the APOD detail or the Mars photo
/// detail is rebuilt from it, never re-fetched from the network.
class SavedItem {
  const SavedItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    required this.savedAt,
    required this.data,
  });

  final SavedItemKind kind;

  /// Unique key: `apod:2026-11-26` or `mars:102693`.
  final String id;

  /// Display title — APOD title or "Mars photo — Sol 1000".
  final String title;

  /// One-line subtitle — the date, and the camera for Mars photos.
  final String subtitle;

  /// Image to show in the list. Null for APOD videos without a poster.
  final String? imageUrl;

  final DateTime savedAt;

  /// Full payload, as JSON-compatible maps.
  final Map<String, dynamic> data;

  /// Builds a saved item from an APOD entry.
  factory SavedItem.fromApod(Apod apod) {
    return SavedItem(
      kind: SavedItemKind.apod,
      id: 'apod:${apod.date.year}-${apod.date.month.toString().padLeft(2, '0')}-${apod.date.day.toString().padLeft(2, '0')}',
      title: apod.title,
      subtitle: apod.date.toIso8601String().substring(0, 10),
      imageUrl: apod.displayImageUrl,
      savedAt: DateTime.now(),
      data: {
        'date': apod.date.toIso8601String(),
        'title': apod.title,
        'explanation': apod.explanation,
        'url': apod.url,
        'media_type': apod.mediaType,
        'hdurl': apod.hdUrl,
        'thumbnail_url': apod.thumbnailUrl,
        'copyright': apod.copyright,
      },
    );
  }

  /// Builds a saved item from a Mars photo.
  factory SavedItem.fromMarsPhoto(MarsPhoto photo) {
    return SavedItem(
      kind: SavedItemKind.mars,
      id: 'mars:${photo.id}',
      title: 'Mars photo — Sol ${photo.sol}',
      subtitle:
          '${photo.earthDate.toIso8601String().substring(0, 10)} • ${photo.cameraName}',
      imageUrl: photo.imgSrc,
      savedAt: DateTime.now(),
      data: {
        'id': photo.id,
        'sol': photo.sol,
        'earth_date': photo.earthDate.toIso8601String(),
        'img_src': photo.imgSrc,
        'camera_name': photo.cameraName,
        'camera_full_name': photo.cameraFullName,
        'rover_name': photo.roverName,
        'rover_status': photo.roverStatus,
      },
    );
  }

  /// Rebuilds the APOD entry this item was saved from, or null when
  /// this item is not an APOD entry.
  Apod? get apod {
    if (kind != SavedItemKind.apod) return null;
    final rawDate = data['date'] as String? ?? '';
    final parsed = DateTime.tryParse(rawDate) ?? DateTime.now();
    return Apod(
      date: DateTime(parsed.year, parsed.month, parsed.day),
      title: data['title'] as String? ?? title,
      explanation: data['explanation'] as String? ?? '',
      url: data['url'] as String? ?? '',
      mediaType: data['media_type'] as String? ?? 'image',
      hdUrl: data['hdurl'] as String?,
      thumbnailUrl: data['thumbnail_url'] as String?,
      copyright: data['copyright'] as String?,
    );
  }

  /// Rebuilds the Mars photo this item was saved from, or null when
  /// this item is not a Mars photo.
  MarsPhoto? get marsPhoto {
    if (kind != SavedItemKind.mars) return null;
    final rawDate = data['earth_date'] as String? ?? '';
    final parsed = DateTime.tryParse(rawDate) ?? DateTime(2012, 8, 6);
    return MarsPhoto(
      id: data['id'] as int? ?? 0,
      sol: data['sol'] as int? ?? 0,
      earthDate: DateTime(parsed.year, parsed.month, parsed.day),
      imgSrc: data['img_src'] as String? ?? '',
      cameraName: data['camera_name'] as String? ?? '',
      cameraFullName: data['camera_full_name'] as String? ?? '',
      roverName: data['rover_name'] as String? ?? '',
      roverStatus: data['rover_status'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'image_url': imageUrl,
    'saved_at': savedAt.toIso8601String(),
    'data': data,
  };

  factory SavedItem.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'apod';
    final savedAtRaw = json['saved_at'] as String? ?? '';
    return SavedItem(
      kind: kindName == 'mars' ? SavedItemKind.mars : SavedItemKind.apod,
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Saved item',
      subtitle: json['subtitle'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      savedAt: DateTime.tryParse(savedAtRaw) ?? DateTime.now(),
      data: (json['data'] as Map?)?.cast<String, dynamic>() ?? {},
    );
  }

  /// Serialises a list for storage.
  static String encodeList(List<SavedItem> items) =>
      jsonEncode(items.map((i) => i.toJson()).toList());

  /// Parses a stored list, skipping entries that do not parse.
  static List<SavedItem> decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final items = <SavedItem>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          try {
            items.add(SavedItem.fromJson(entry));
          } catch (_) {
            // Skip one corrupt entry; the rest still load.
          }
        }
      }
      return items;
    } catch (_) {
      return [];
    }
  }
}
