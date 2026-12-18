import 'package:flutter/foundation.dart';

import '../local_database_api.dart';

/// The saved characters the player has starred (#787), listed first when
/// choosing a character for a campaign. A setting of this device, kept as a
/// list of character IDs and shared by every campaign.
///
/// A star is a preference, so reading never fails: an unreadable or missing
/// value is no favorites. An ID whose character is gone is harmless (nothing
/// lists it); [remove] drops it when the character is deleted. A full backup
/// carries the list (`CampaignBundle.backupSettings`).
class FavoriteCharactersStore extends ChangeNotifier {
  FavoriteCharactersStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'favorite_characters';

  /// The most favorites kept: more is a list nobody reads.
  static const maxFavorites = 500;

  /// Whether [value] is a list this store reads: text IDs only.
  static bool isFavorites(Object? value) =>
      value is List && value.every((id) => id is String && id.isNotEmpty);

  final Set<String> _ids = {};
  bool _disposed = false;
  Future<void>? _loading;

  /// The IDs starred so far. Empty until [load] has read them.
  Set<String> get ids => Set.unmodifiable(_ids);

  bool isFavorite(String id) => _ids.contains(id);

  /// Reads the saved list once; later calls return the same future. It never
  /// fails. [toggle] and [remove] wait for it, so a change is never made on
  /// a list that has not been read.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      debugPrint('favorite characters unreadable: $error');
    }
    if (_disposed || !isFavorites(stored)) return;
    final ids = {for (final id in stored as List) id as String};
    if (ids.length != _ids.length || !ids.containsAll(_ids)) {
      _ids
        ..clear()
        ..addAll(ids);
      notifyListeners();
    }
  }

  /// Stars [id], or unstars it when it is starred, and saves the list. The
  /// change shows as soon as the list is read, even when saving fails; the
  /// returned future reports the save.
  Future<void> toggle(String id) async {
    if (id.isEmpty) return;
    await load();
    if (!_ids.remove(id)) {
      if (_ids.length >= maxFavorites) return;
      _ids.add(id);
    }
    notifyListeners();
    await _save();
  }

  /// Drops [id], as when its character is deleted. Nothing is saved when it
  /// was not starred.
  Future<void> remove(String id) async {
    await load();
    if (!_ids.remove(id)) return;
    notifyListeners();
    await _save();
  }

  /// Drops each of [ids] in one save, as when several characters are
  /// deleted (#786).
  Future<void> removeAll(Iterable<String> ids) async {
    await load();
    final removed = ids.where(_ids.remove).toList();
    if (removed.isEmpty) return;
    notifyListeners();
    await _save();
  }

  /// Moves each star in [moved] from its key to its value, as when a copy
  /// of a character is removed for the one kept (#974). Nothing is saved
  /// when none of the keys was starred.
  Future<void> move(Map<String, String> moved) async {
    await load();
    var changed = false;
    for (final MapEntry(key: from, value: to) in moved.entries) {
      if (_ids.remove(from)) {
        _ids.add(to);
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();
    await _save();
  }

  Future<void> _save() => _database.putSetting(key, _ids.toList()..sort());

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
