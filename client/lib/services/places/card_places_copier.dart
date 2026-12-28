import '../../engine/engine.dart'
    show
        CampaignFact,
        EngineEnv,
        EngineValueError,
        ImportedLore,
        ImportedPlace,
        Location,
        applyImportedLore,
        applyImportedPlaces,
        cutText,
        unsafePassage;
import '../card_import/lorebook_reader.dart'
    show maxLorebookContentLength, maxLorebookNameLength;
import '../campaigns/campaign_cards.dart' show campaignCardCopy;
import '../characters/card_greetings.dart' show fillCardMacros;
import '../characters/lorebook_review.dart';
import '../diagnostic_logger.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';

/// The event logged when card places are copied into a campaign.
const cardPlacesCopiedEvent = 'card_places_copied';

/// The event logged when card lore is copied into a campaign (#474).
const cardLoreCopiedEvent = 'card_lore_copied';

/// Copies the places (#356) and lore (#474) kept with characters' lorebook
/// reviews into a campaign.
class CardPlacesCopier {
  CardPlacesCopier(
    this._database, {
    this._logger = const DiagnosticLogger(),
    this._env = const EngineEnv(),
  });

  final LocalDatabaseApi _database;
  final DiagnosticLogger _logger;
  final EngineEnv _env;

  /// The rows that add the places and lore of [characterIds] (in that
  /// order), as the campaign plays them (its own copy, #515, or the saved
  /// character), to campaign [campaignId]: location rows, then campaign fact rows
  /// for the lore ([applyImportedLore]). The campaign's places and facts are
  /// read from the database (none for a [newCampaign]); when they cannot be
  /// read, nothing is added to them. `{{char}}` is the owning character's
  /// name and `{{user}}` [userName]'s, as `fillCardMacros` fills them.
  /// Logs [cardPlacesCopiedEvent] and [cardLoreCopiedEvent] with counts
  /// only. Characters with no stored review add nothing; nothing is logged
  /// for places, or lore, that no character has. [newCampaignRow] is a new
  /// campaign's row, not written yet, whose own copies (#736) are read.
  Future<List<LocalRow>> rowsFor(
    String campaignId,
    List<String> characterIds, {
    required String userName,
    bool newCampaign = false,
    Map<String, dynamic>? newCampaignRow,
  }) async {
    final places = <ImportedPlace>[];
    final lore = <ImportedLore>[];
    var characters = 0;
    var loreCharacters = 0;
    // A campaign's own copy of a character (#515) is its card; a new
    // campaign's row is not written yet, so it is given.
    final campaign = newCampaign
        ? newCampaignRow
        : await _database.get('campaigns', campaignId);
    for (final id in characterIds) {
      final row =
          campaignCardCopy(campaign, id) ??
          await _database.get('characters', id);
      if (row == null) continue;
      final review = StoredLorebookReview.of(row);
      if (review == null || review.isEmpty) continue;
      if (review.places.isNotEmpty) characters++;
      if (review.lore?.isNotEmpty ?? false) loreCharacters++;
      final owner = jsonText(row['name']);
      String fill(String text, int max) {
        final filled = fillCardMacros(text, npcName: owner, userName: userName);
        return filled.length <= max ? filled : cutText(filled, max).trimRight();
      }

      // Cards saved before imports were checked (#1333).
      for (final place in review.places) {
        if (unsafePassage('${place.name}. ${place.description}')) continue;
        places.add((
          name: fill(place.name, maxLorebookNameLength),
          aliases: [
            for (final alias in place.aliases)
              fill(alias, maxLorebookNameLength),
          ],
          description: fill(place.description, maxLorebookContentLength),
          visible: review.showAll,
        ));
      }
      for (final entry in review.lore ?? const <CardLore>[]) {
        if (unsafePassage('${entry.name}. ${entry.content}')) continue;
        lore.add((
          entry: fill(entry.name, maxLorebookNameLength),
          keys: [
            for (final key in entry.keys) fill(key, maxLorebookNameLength),
          ],
          content: fill(entry.content, maxLorebookContentLength),
          constant: entry.constant,
          characterId: id,
        ));
      }
    }
    return [
      ...await _placeRows(campaignId, places, characters, newCampaign),
      ...await _loreRows(campaignId, lore, loreCharacters, newCampaign),
    ];
  }

  Future<List<LocalRow>> _placeRows(
    String campaignId,
    List<ImportedPlace> places,
    int characters,
    bool newCampaign,
  ) async {
    if (places.isEmpty) return const [];
    List<Location> existing = const [];
    if (!newCampaign) {
      try {
        existing = await EngineStateStore(_database).locations(campaignId);
      } on EngineValueError {
        // Nothing is added to places that cannot be read.
        return const [];
      } on TypeError {
        return const [];
      }
    }
    final changes = applyImportedPlaces(places, existing: existing, env: _env);
    _logger.event(cardPlacesCopiedEvent, {
      'characters': characters,
      'places': places.length,
      'created': changes.created.length,
      'merged': changes.merged,
      'unchanged': changes.unchanged,
      'rejected': changes.rejected,
      'aliases_dropped': changes.aliasesDropped,
    });
    return [
      for (final location in changes.rows)
        LocationRows.of(campaignId, location),
    ];
  }

  Future<List<LocalRow>> _loreRows(
    String campaignId,
    List<ImportedLore> lore,
    int characters,
    bool newCampaign,
  ) async {
    if (lore.isEmpty) return const [];
    List<CampaignFact> existing = const [];
    if (!newCampaign) {
      try {
        existing = await EngineStateStore(_database)
            .campaignFacts(campaignId, env: _env);
      } on EngineValueError {
        // No lore is added to facts that cannot be read.
        return const [];
      } on TypeError {
        return const [];
      }
    }
    final changes = applyImportedLore(
      campaignId,
      lore,
      existing: existing,
      env: _env,
    );
    _logger.event(cardLoreCopiedEvent, {
      'characters': characters,
      'entries': lore.length,
      'created': changes.created,
      'updated': changes.updated,
      'unchanged': changes.unchanged,
      'kept': changes.kept,
      'rejected': changes.rejected,
      'pinned': changes.facts.where((fact) => fact.pinned).length,
    });
    return [
      for (final fact in changes.facts) EngineStateStore.campaignFactRow(fact),
    ];
  }
}
