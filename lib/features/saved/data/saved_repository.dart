import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/saved_item.dart';

/// Persists favourite APOD entries and Mars photos on the device
/// with SharedPreferences. Items are stored as one JSON list, newest
/// first, and survive app restarts. No network is involved.
///
/// [preferences] can be injected (tests use a mock-initialised
/// instance); otherwise the real SharedPreferences is used.
class SavedRepository {
  SavedRepository({SharedPreferences? preferences})
    : _preferencesOverride = preferences;

  /// Storage key — also used by tests to seed stored items.
  static const String storageKey = 'saved_items_v1';

  final SharedPreferences? _preferencesOverride;
  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    final override = _preferencesOverride;
    if (override != null) return override;
    return _preferences ??= await SharedPreferences.getInstance();
  }

  /// All saved items, newest first. Empty when nothing is saved.
  Future<List<SavedItem>> load() async {
    final prefs = await _prefs();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    return SavedItem.decodeList(raw);
  }

  /// Adds [item], or moves it to the front when it is already saved.
  /// Adding the same item twice never creates a duplicate.
  Future<void> add(SavedItem item) async {
    final items = await load();
    items.removeWhere((i) => i.id == item.id);
    items.insert(0, item);
    await _saveAll(items);
  }

  /// Removes the item with [id]. A no-op when it is not saved.
  Future<void> remove(String id) async {
    final items = await load();
    items.removeWhere((i) => i.id == id);
    await _saveAll(items);
  }

  /// True when the item with [id] is currently saved.
  Future<bool> contains(String id) async {
    final items = await load();
    return items.any((i) => i.id == id);
  }

  Future<void> _saveAll(List<SavedItem> items) async {
    final prefs = await _prefs();
    await prefs.setString(storageKey, SavedItem.encodeList(items));
  }
}
