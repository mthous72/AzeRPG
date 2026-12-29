import '../local_database_api.dart';
import '../portable/safety_copies.dart';
import 'portrait_ref.dart';
import 'portrait_store.dart';

/// Deletes the portraits nothing uses (#1365). One is used by a saved
/// character, by a campaign's own copy of one, or by a safety copy that can
/// still be brought back.
class PortraitCleaner {
  const PortraitCleaner(this._database, this._store);

  final LocalDatabaseApi _database;
  final PortraitStore _store;

  /// Deletes every unused portrait: once at startup, before anything can be
  /// adding one.
  Future<void> removeUnused() async {
    if (await _store.isEmpty) return;
    await _store.removeUnused(await _used());
  }

  /// Deletes those of [ids] that are unused, as after a character was
  /// deleted.
  Future<void> removeIfUnused(Set<String> ids) async {
    if (ids.isEmpty) return;
    await _store.removeUnused(await _used(), only: ids);
  }

  Future<Set<String>> _used() async => {
    ...portraitIdsIn(
      characters: await _database.list('characters'),
      campaigns: await _database.list('campaigns'),
    ),
    for (final copy in await SafetyCopies(_database).list()) ...copy.portraits,
  };
}
