import '../../engine/engine.dart';
import '../engine_campaign.dart'
    show campaignEngineRules, campaignWithEngineRules;
import '../engine_state_store.dart';
import '../local_database.dart';
import 'place_editor.dart' show PlaceEditException;

/// A place the latest turn suggested, for the note under it (#805).
class PlaceSuggestion {
  const PlaceSuggestion(this.place, {this.alsoAdds = const []});

  final Location place;

  /// The suggested places it is inside, nearest first: adding it adds these
  /// too.
  final List<Location> alsoAdds;
}

/// The places a turn found that the player has not added to the map (#804),
/// and what the player does with them: add one (its suggested parent comes
/// with it), skip one, add or skip all, or add one skipped earlier.
///
/// A place is kept as [LocationSuggestion.suggested] or
/// [LocationSuggestion.skipped] until then, and is not in the map, the
/// lists, the prompt, a route or the layout (see
/// `EngineStateStore.locations`). Every operation is saved in one
/// transaction, so it is made whole or not at all. Failures are
/// [PlaceEditException]s.
class SuggestedPlaces {
  SuggestedPlaces(LocalDatabaseApi database)
    : _database = database,
      _state = EngineStateStore(database);

  final LocalDatabaseApi _database;
  final EngineStateStore _state;

  /// The places still suggested, oldest first.
  Future<List<Location>> suggested(String campaignId) async => [
    for (final place in await _pending(campaignId))
      if (place.suggestion == LocationSuggestion.suggested) place,
  ];

  /// The places the player skipped, oldest first.
  Future<List<Location>> skipped(String campaignId) async => [
    for (final place in await _pending(campaignId))
      if (place.suggestion == LocationSuggestion.skipped) place,
  ];

  /// What [campaignId]'s turns do with a new place: a [NewPlaces] word
  /// (#806). A campaign that stored nothing adds places automatically.
  Future<String> newPlaces(String campaignId) async =>
      campaignEngineRules(await _database.get('campaigns', campaignId))
          .newPlaces;

  /// Sets what [campaignId]'s turns do with a new place, from the next
  /// turn. The campaign's other engine rules stay as they are.
  Future<void> setNewPlaces(String campaignId, String value) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const PlaceEditException(
        'This campaign is not on this device.',
        code: PlaceEditException.campaignNotFound,
      );
    }
    final rules = campaignEngineRules(campaign).copyWith(newPlaces: value);
    await _database.put(
      'campaigns',
      campaignId,
      campaignWithEngineRules(campaign, rules),
    );
  }

  /// The places the latest turn suggested that are still undecided, in the
  /// order it found them, each with the suggested places adding it brings
  /// (#805). Empty when the latest turn suggested none, whatever earlier
  /// turns did: those wait on the Places page.
  Future<List<PlaceSuggestion>> ofLatestTurn(String campaignId) async {
    String? latestId;
    var latest = -1;
    for (final turn in await _database.listCampaignItems('turns', campaignId)) {
      final sequence = turn['sequence'];
      if (turn['id'] is String && sequence is int && sequence > latest) {
        latest = sequence;
        latestId = turn['id'] as String;
      }
    }
    if (latestId == null) return const [];
    final waiting = await suggested(campaignId);
    final byId = {for (final place in waiting) place.id: place};
    return [
      for (final place in waiting)
        if (place.sourceTurnId == latestId)
          PlaceSuggestion(
            place,
            alsoAdds: [
              for (
                var parent = byId[place.parentId];
                parent != null;
                parent = byId[parent.parentId]
              )
                parent,
            ],
          ),
    ];
  }

  /// Adds the place [placeId] to the map, with the suggested places it is
  /// inside, and returns the IDs added. It is laid out, with the routes
  /// the turn proposed to places on the map.
  Future<Set<String>> add(String campaignId, String placeId) =>
      addAll(campaignId, [placeId]);

  /// Adds the places [placeIds] (suggested, or skipped earlier) to the map.
  Future<Set<String>> addAll(
    String campaignId,
    Iterable<String> placeIds,
  ) async {
    await _checkCampaign(campaignId);
    final pending = await _pending(campaignId);
    final AddedPlaces added;
    try {
      added = addSuggested(
        await _onMap(campaignId),
        pending,
        placeIds.toSet().toList(),
      );
    } on LocationNotFoundError catch (error) {
      throw PlaceEditException(
        error.message,
        code: PlaceEditException.placeNotFound,
      );
    } on EngineValueError catch (error) {
      // LocationMapError is one.
      throw PlaceEditException(
        error.message,
        code: PlaceEditException.notValid,
      );
    }
    await _database.applyChanges(
      LocalChanges(
        rows: [
          for (final place in added.rows) LocationRows.of(campaignId, place),
        ],
      ),
    );
    return added.ids;
  }

  /// Adds every place still suggested to the map. Returns the IDs added;
  /// none when there is none.
  Future<Set<String>> addEverySuggested(String campaignId) async {
    final ids = [for (final place in await suggested(campaignId)) place.id];
    return ids.isEmpty ? const {} : addAll(campaignId, ids);
  }

  /// Adds the place [placeId], skipped earlier, to the map.
  Future<Set<String>> addSkipped(String campaignId, String placeId) async {
    final skipped = await this.skipped(campaignId);
    if (!skipped.any((place) => place.id == placeId)) {
      throw const PlaceEditException(
        'That place is not one you skipped.',
        code: PlaceEditException.placeNotFound,
      );
    }
    return add(campaignId, placeId);
  }

  /// Skips the place [placeId], with the suggested places inside it. A
  /// later turn that names it does not ask again. Returns the IDs skipped.
  Future<Set<String>> skip(String campaignId, String placeId) =>
      skipAll(campaignId, [placeId]);

  /// Skips the places [placeIds].
  Future<Set<String>> skipAll(
    String campaignId,
    Iterable<String> placeIds,
  ) async {
    await _checkCampaign(campaignId);
    final List<Location> skipped;
    try {
      skipped = skipSuggested(
        await suggested(campaignId),
        placeIds.toSet().toList(),
      );
    } on LocationNotFoundError catch (error) {
      throw PlaceEditException(
        error.message,
        code: PlaceEditException.placeNotFound,
      );
    }
    await _database.applyChanges(
      LocalChanges(
        rows: [for (final place in skipped) LocationRows.of(campaignId, place)],
      ),
    );
    return {for (final place in skipped) place.id};
  }

  /// Skips every place still suggested. Returns the IDs skipped.
  Future<Set<String>> skipEverySuggested(String campaignId) async {
    final ids = [for (final place in await suggested(campaignId)) place.id];
    return ids.isEmpty ? const {} : skipAll(campaignId, ids);
  }

  Future<List<Location>> _pending(String campaignId) async {
    try {
      return await _state.suggestedLocations(campaignId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
  }

  Future<List<Location>> _onMap(String campaignId) async {
    try {
      return await _state.locations(campaignId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
  }

  Future<void> _checkCampaign(String campaignId) async {
    if (await _database.get('campaigns', campaignId) == null) {
      throw const PlaceEditException(
        'This campaign is not on this device.',
        code: PlaceEditException.campaignNotFound,
      );
    }
  }

  static const _invalid = PlaceEditException(
    "This campaign's places could not be read.",
    code: PlaceEditException.campaignInvalid,
  );
}
