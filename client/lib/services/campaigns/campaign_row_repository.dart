import 'dart:async';

import '../local_database_api.dart';

/// The table that holds a campaign's row.
const campaignsTable = 'campaigns';

/// A campaign's stored row: its id, title, characters and settings.
typedef CampaignRow = Map<String, dynamic>;

/// Reads a campaign's row and changes it safely (#584).
///
/// Many services keep a setting on the row: the cast, model settings, play
/// style, content limits, house rules and engine rules, the campaign's
/// character copies and its title. Each used to read the row, copy it with
/// one field changed and put it back, so two changes at once could undo one
/// another. [update] is the one place that does so: changes to one campaign
/// run one after the other, and the new row is written in one transaction
/// with any rows that go with it.
class CampaignRowRepository {
  CampaignRowRepository(this._database);

  final LocalDatabaseApi _database;

  /// The tail of each campaign's queue of changes, shared by every
  /// repository on the same database.
  static final _queues = Expando<Map<String, Future<void>>>('campaign rows');

  /// [id]'s row, or null when the campaign is not stored.
  Future<CampaignRow?> get(String id) => _database.get(campaignsTable, id);

  /// Changes [id]'s row: [change] is given the stored row and returns the
  /// row to store, or null to store nothing. Returns the stored row, or
  /// null when [change] returned null.
  ///
  /// Throws what [notFound] makes when the campaign is not stored. When
  /// [change] throws, nothing is written. [alsoWrite], given the new row,
  /// returns rows to save in the same transaction.
  Future<CampaignRow?> update(
    String id,
    FutureOr<CampaignRow?> Function(CampaignRow row) change, {
    required Object Function() notFound,
    FutureOr<List<LocalRow>> Function(CampaignRow updated)? alsoWrite,
  }) =>
      _queued(id, () async {
        final row = await get(id);
        if (row == null) throw notFound();
        final updated = await change(row);
        if (updated == null) return null;
        await _database.applyChanges(
          LocalChanges(
            rows: [
              (table: campaignsTable, id: id, payload: updated),
              ...await (alsoWrite?.call(updated) ?? const <LocalRow>[]),
            ],
          ),
        );
        return updated;
      });

  Future<T> _queued<T>(String id, Future<T> Function() task) {
    final queues = _queues[_database] ??= {};
    final previous = queues[id] ?? Future<void>.value();
    final result = previous.then((_) => task());
    final tail = result.then<void>((_) {}, onError: (Object _) {});
    queues[id] = tail;
    tail.then((_) {
      if (identical(queues[id], tail)) queues.remove(id);
    });
    return result;
  }
}
