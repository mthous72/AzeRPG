import '../../engine/engine.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import '../turns/current_place.dart';

/// A hand edit to a campaign's places could not be saved. [message] is safe
/// to show the player; [code] is the category for diagnostics.
class PlaceEditException implements Exception {
  const PlaceEditException(this.message, {required this.code});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign's places are stored in a form that cannot be read.
  static const campaignInvalid = 'campaign_invalid';

  /// A place the edit names is not among the campaign's places.
  static const placeNotFound = 'place_not_found';

  /// The edit is refused: a field is not valid, or the places would not fit
  /// together.
  static const notValid = 'not_valid';

  final String message;
  final String code;

  @override
  String toString() => 'PlaceEditException($code): $message';
}

/// Saves the player's hand edits to a campaign's places (#351).
///
/// Each edit is made by the engine (see `location_edits.dart`) and saved in
/// one transaction, with what it touches kept in step:
///
/// - Turns that ended at a merged place point at the kept place; those that
///   ended at a removed place have no place.
/// - A merge moves the scenes of the latest outline and the outline in play
///   to the kept place. Older versions are history and keep theirs.
/// - Every place the edit removes, or makes the player's when it was from
///   play, is taken out of every snapshot of the campaign. So no restore,
///   the latest included, brings back an old copy of it (ADR-011).
class PlaceEditor {
  PlaceEditor(LocalDatabaseApi database)
    : _database = database,
      _state = EngineStateStore(database);

  final LocalDatabaseApi _database;
  final EngineStateStore _state;
  final EngineEnv _env = const EngineEnv();

  /// Adds a place, and returns its ID.
  Future<String> add(
    String campaignId,
    PlaceFields fields, {
    PlaceRouteFields? route,
  }) => _save(
    campaignId,
    (places) => addLocation(places, fields, route: route, env: _env),
  );

  /// Sets the fields of the place [placeId].
  Future<void> edit(String campaignId, String placeId, PlaceFields fields) =>
      _save(
        campaignId,
        (places) => editLocation(places, placeId, fields, env: _env),
      );

  /// Puts the place [placeId] at ([x], [y]) on the map and pins it there
  /// (#353).
  Future<void> move(String campaignId, String placeId, double x, double y) =>
      _save(
        campaignId,
        (places) => moveLocation(places, placeId, x, y, env: _env),
      );

  /// Moves the place [placeId] [dx] east and [dy] south, in map units, and
  /// pins it there (#353): the move the Places pages offer without
  /// dragging.
  Future<void> nudge(String campaignId, String placeId, double dx, double dy) =>
      _save(
        campaignId,
        (places) =>
            moveLocation(places, placeId, dx, dy, relative: true, env: _env),
      );

  /// Returns the place [placeId] to the automatic layout (#353).
  Future<void> unpin(String campaignId, String placeId) =>
      _save(campaignId, (places) => unpinLocation(places, placeId, env: _env));

  /// Adds a route from [fromId] to [toId], or changes the one they have.
  Future<void> connect(
    String campaignId,
    String fromId,
    String toId, {
    String? direction,
    String? distance,
  }) => _save(
    campaignId,
    (places) => connectLocations(
      places,
      fromId,
      toId,
      direction: direction,
      distance: distance,
      env: _env,
    ),
  );

  /// Removes the route between [fromId] and [toId].
  Future<void> disconnect(String campaignId, String fromId, String toId) =>
      _save(
        campaignId,
        (places) => disconnectLocations(places, fromId, toId, env: _env),
      );

  /// Merges the place [mergeId] into the place [keepId].
  Future<void> merge(
    String campaignId, {
    required String keepId,
    required String mergeId,
  }) => _save(
    campaignId,
    (places) => mergeLocations(places, keepId, mergeId, env: _env),
  );

  /// Removes the place [placeId].
  Future<void> remove(String campaignId, String placeId) =>
      _save(campaignId, (places) => removeLocation(places, placeId, env: _env));

  /// Removes the places [placeIds] in one transaction (#811): all of them,
  /// or none. Routes to and from them go, as for [remove].
  Future<void> removeAll(String campaignId, Iterable<String> placeIds) => _save(
    campaignId,
    (places) => removeLocations(places, placeIds, env: _env),
  );

  /// Reads the places, makes the edit and saves it. Returns the ID of the
  /// place the edit is about.
  Future<String> _save(
    String campaignId,
    LocationEdit Function(List<Location> places) make,
  ) async {
    if (await _database.get('campaigns', campaignId) == null) {
      throw const PlaceEditException(
        'This campaign is not on this device.',
        code: PlaceEditException.campaignNotFound,
      );
    }
    final List<Location> places;
    try {
      places = await _state.locations(campaignId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    final LocationEdit edit;
    try {
      edit = make(places);
    } on LocationNotFoundError catch (error) {
      throw PlaceEditException(
        error.message,
        code: PlaceEditException.placeNotFound,
      );
    } on EngineValueError catch (error) {
      throw PlaceEditException(
        error.message,
        code: PlaceEditException.notValid,
      );
    }
    final changes = LocalChanges(
      deletedRows: [
        for (final id in edit.removedIds)
          (table: EngineTables.locations, id: _rowId(campaignId, id)),
      ],
      rows: [
        for (final place in edit.saved) LocationRows.of(campaignId, place),
        ...await _turnRows(campaignId, edit.turnPlaces),
        ...await _outlineRows(campaignId, edit.turnPlaces),
        ...await _snapshotRows(campaignId, edit.struckIds),
      ],
    );
    if (!changes.isEmpty) await _database.applyChanges(changes);
    return edit.placeId;
  }

  static const _invalid = PlaceEditException(
    "This campaign's places could not be read.",
    code: PlaceEditException.campaignInvalid,
  );

  /// The row ID of a place (see [LocationRows]).
  static String _rowId(String campaignId, String placeId) =>
      '$campaignId:$placeId';

  /// The turns that ended at a place in [moves], pointed at its new place,
  /// or with no place.
  Future<List<LocalRow>> _turnRows(
    String campaignId,
    Map<String, String?> moves,
  ) async {
    if (moves.isEmpty) return const [];
    return [
      for (final turn in await _database.listCampaignItems('turns', campaignId))
        if (turn['id'] case final String id
            when moves.containsKey(turn[placeKey]))
          (
            table: 'turns',
            id: id,
            payload: {
              for (final entry in turn.entries)
                if (entry.key != placeKey) entry.key: entry.value,
              if (moves[turn[placeKey]] case final String to) placeKey: to,
            },
          ),
    ];
  }

  /// The latest outline and the outline in play, with their scenes at a
  /// merged or removed place moved to the kept one, or to no place (#352).
  /// An outline that cannot be read is left as it is.
  Future<List<LocalRow>> _outlineRows(
    String campaignId,
    Map<String, String?> moves,
  ) async {
    if (moves.isEmpty) return const [];
    final List<OutlineDraft?> outlines;
    try {
      outlines = [
        await _state.latestOutline(campaignId),
        await _state.approvedOutline(campaignId),
      ];
    } on EngineValueError {
      return const [];
    } on TypeError {
      return const [];
    }
    final rows = <int, LocalRow>{};
    for (final outline in outlines) {
      if (outline == null || rows.containsKey(outline.version)) continue;
      var moved = outline;
      for (final MapEntry(:key, :value) in moves.entries) {
        moved = outlineWithPlaceMoved(moved, key, value);
      }
      if (!identical(moved, outline)) {
        rows[outline.version] = EngineStateStore.outlineRow(moved);
      }
    }
    return rows.values.toList();
  }

  /// Every snapshot of the campaign that keeps a place in [struckIds], with
  /// those places taken out. Nothing else in a snapshot changes.
  ///
  /// A snapshot that keeps only its changes from the next (#564) loses the
  /// places from the rows it puts back. With the places gone from every
  /// later snapshot too, its rebuilt state has them no more.
  Future<List<LocalRow>> _snapshotRows(
    String campaignId,
    Set<String> struckIds,
  ) async {
    if (struckIds.isEmpty) return const [];
    final rowIds = {for (final id in struckIds) _rowId(campaignId, id)};
    bool struck(Object? row) => row is Map && rowIds.contains(row['id']);
    final rows = <LocalRow>[];
    for (final snapshot in await _database.listCampaignItems(
      'snapshots',
      campaignId,
    )) {
      final id = snapshot['id'];
      if (id is! String) continue;
      final state = snapshot['state'];
      final changes = snapshot['changes'];
      if (state is Map) {
        final places = state['locations'];
        if (places is! List || !places.any(struck)) continue;
        rows.add((
          table: 'snapshots',
          id: id,
          payload: {
            ...snapshot,
            'state': {
              ...state.cast<String, dynamic>(),
              'locations': [
                for (final row in places)
                  if (!struck(row)) row,
              ],
            },
          },
        ));
      } else if (changes is Map) {
        // Places put back row by row, or, rarely, as a whole list.
        List<Object?>? without(Object? places) =>
            places is List && places.any(struck)
            ? [
                for (final row in places)
                  if (!struck(row)) row,
              ]
            : null;
        final byTable = changes['rows'];
        final places = byTable is Map ? byTable['locations'] : null;
        final put = without(places is Map ? places['put'] : null);
        final set = changes['set'];
        final whole = without(set is Map ? set['locations'] : null);
        if (put == null && whole == null) continue;
        rows.add((
          table: 'snapshots',
          id: id,
          payload: {
            ...snapshot,
            'changes': {
              ...changes.cast<String, dynamic>(),
              if (put != null)
                'rows': {
                  ...(byTable as Map).cast<String, dynamic>(),
                  'locations': {
                    ...(places as Map).cast<String, dynamic>(),
                    'put': put,
                  },
                },
              if (whole != null)
                'set': {
                  ...(set as Map).cast<String, dynamic>(),
                  'locations': whole,
                },
            },
          },
        ));
      }
    }
    return rows;
  }
}
