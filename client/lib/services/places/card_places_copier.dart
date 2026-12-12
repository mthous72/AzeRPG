import '../../engine/engine.dart'
    show
        EngineEnv,
        EngineValueError,
        ImportedPlace,
        Location,
        applyImportedPlaces;
import '../card_import/lorebook_reader.dart'
    show maxLorebookContentLength, maxLorebookNameLength;
import '../characters/card_greetings.dart' show fillCardMacros;
import '../characters/lorebook_review.dart';
import '../diagnostic_logger.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';

/// The event logged when card places are copied into a campaign.
const cardPlacesCopiedEvent = 'card_places_copied';

/// Copies the places kept with characters into a campaign (#356).
class CardPlacesCopier {
  CardPlacesCopier(this._database,
      {DiagnosticLogger logger = const DiagnosticLogger(),
      EngineEnv env = const EngineEnv()})
      : _logger = logger,
        _env = env;

  final LocalDatabaseApi _database;
  final DiagnosticLogger _logger;
  final EngineEnv _env;

  /// The location rows that add the places of [characterIds] (in that
  /// order) to campaign [campaignId], whose places are read from the
  /// database (none for a [newCampaign]). `{{char}}` is the owning
  /// character's name and `{{user}}` [userName]'s, as `fillCardMacros` fills
  /// them. Logs [cardPlacesCopiedEvent] with counts only. Characters with no
  /// stored review add nothing; nothing is logged when no character has
  /// places.
  Future<List<LocalRow>> rowsFor(String campaignId, List<String> characterIds,
      {required String userName, bool newCampaign = false}) async {
    final places = <ImportedPlace>[];
    var characters = 0;
    for (final id in characterIds) {
      final row = await _database.get('characters', id);
      if (row == null) continue;
      final review = StoredLorebookReview.of(row);
      if (review == null || review.places.isEmpty) continue;
      characters++;
      final owner = jsonText(row['name']);
      String fill(String text, int max) {
        final filled = fillCardMacros(text, npcName: owner, userName: userName);
        return filled.length <= max
            ? filled
            : filled.substring(0, max).trimRight();
      }

      for (final place in review.places) {
        places.add((
          name: fill(place.name, maxLorebookNameLength),
          aliases: [
            for (final alias in place.aliases)
              fill(alias, maxLorebookNameLength)
          ],
          description: fill(place.description, maxLorebookContentLength),
          visible: review.showAll,
        ));
      }
    }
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
      for (final location in changes.rows) LocationRows.of(campaignId, location)
    ];
  }
}
