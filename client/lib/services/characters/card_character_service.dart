import 'card_sheet_hints.dart';
import '../campaigns/campaign_store.dart' show CampaignApiException;
import '../ids.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';
import 'card_character_suggester.dart';
import 'card_characters.dart';
import 'character_card.dart';
import 'character_copies.dart';
import 'hidden_characters.dart';

/// What [CardCharacterService.saveAll] did.
class CardCharactersSaved {
  const CardCharactersSaved({
    required this.added,
    required this.skipped,
    required this.cardId,
  });

  /// The characters written to the library.
  final List<SavedCharacter> added;

  /// Kept characters not written, because the library already had them or
  /// another kept one had the same name.
  final int skipped;

  /// The library ID of the card the added characters link to.
  final String cardId;
}

/// Saves the characters one card describes to the library (#785), each
/// linked to the card, without duplicates when the card is imported again.
class CardCharacterService {
  CardCharacterService(
    this._database, {
    this.suggester,
    this.sheetSuggester,
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? newLocalId;

  final LocalDatabaseApi _database;

  /// Finds the characters with a language model; null, as without a key,
  /// leaves the player to add them by hand.
  final CardCharacterSuggester? suggester;

  /// Suggests a card's class split, species and background for the sheet
  /// builder; null, as without a key, leaves only what the card's
  /// fields state.
  final CardSheetSuggester? sheetSuggester;

  final DateTime Function() _clock;
  final String Function() _newId;

  /// Whether [row] holds a character pulled out of [card] (by its ID or its
  /// [fingerprint]) with [nameKey].
  static bool _holds(
    Map<String, dynamic> row, {
    required String? cardId,
    required String fingerprint,
    required String nameKey,
  }) {
    final link = SourceCardLink.of(row);
    if (link == null) return false;
    final sameCard =
        (link.fingerprint.isNotEmpty && link.fingerprint == fingerprint) ||
        (cardId != null && link.id == cardId);
    return sameCard && characterNameKey(jsonText(row['name'])) == nameKey;
  }

  static String? _idOf(Map<String, dynamic> card) =>
      card['id'] is String && (card['id'] as String).isNotEmpty
      ? card['id'] as String
      : null;

  /// [candidates] with [ExtractedCharacter.alreadySaved] set on each one the
  /// library already holds from [card].
  Future<List<ExtractedCharacter>> markSaved(
    Map<String, dynamic> card,
    List<ExtractedCharacter> candidates,
  ) async {
    final rows = await HiddenCharacters(_database).visibleRows();
    return _markSaved(card, candidates, rows);
  }

  List<ExtractedCharacter> _markSaved(
    Map<String, dynamic> card,
    List<ExtractedCharacter> candidates,
    List<Map<String, dynamic>> rows,
  ) {
    final fingerprint = cardFingerprint(card);
    final cardId = _idOf(card);
    return [
      for (final candidate in candidates)
        candidate.copyWith(
          alreadySaved: rows.any(
            (row) => _holds(
              row,
              cardId: cardId,
              fingerprint: fingerprint,
              nameKey: candidate.nameKey,
            ),
          ),
        ),
    ];
  }

  /// Saves [kept], the characters the player chose from [card], in one
  /// transaction: all of them, or none. The card is saved too unless the
  /// library has it already, by its ID or as the card earlier characters
  /// with the same fingerprint link to. A character the library already
  /// holds from this card, or whose name an earlier kept one took, is
  /// skipped. Throws a [CampaignApiException] for a card with no name.
  Future<CardCharactersSaved> saveAll(
    Map<String, dynamic> card,
    List<ExtractedCharacter> kept,
  ) async {
    final cardName = jsonText(card['name']);
    if (isUnnamedCharacter(cardName)) {
      throw const CampaignApiException(
        'Give the card a name before saving its characters.',
      );
    }
    final rows = await HiddenCharacters(_database).visibleRows();
    final fingerprint = cardFingerprint(card);
    final ownId = _idOf(card);
    final rowIds = {
      for (final row in rows)
        if (row['id'] case final String id) id,
    };
    final writes = <LocalRow>[];
    String cardId;
    if (ownId != null &&
        (rowIds.contains(ownId) ||
            await _database.get('characters', ownId) != null)) {
      cardId = ownId;
    } else {
      final earlier = [
        for (final row in rows)
          if (SourceCardLink.of(row) case final link?
              when link.fingerprint == fingerprint && rowIds.contains(link.id))
            link.id,
      ];
      // The same card saved before, such as by an earlier import (#974).
      final saved = savedCopyOf(card, rows);
      if (earlier.isNotEmpty) {
        cardId = earlier.first;
      } else if (saved != null) {
        cardId = saved['id'] as String;
      } else {
        cardId = ownId ?? _newId();
        writes.add((
          table: 'characters',
          id: cardId,
          payload: {...card, 'id': cardId},
        ));
      }
    }
    final link = SourceCardLink(
      id: cardId,
      name: cardName,
      fingerprint: fingerprint,
    );
    final marked = _markSaved({...card, 'id': cardId}, kept, rows);
    final taken = <String>{};
    final added = <SavedCharacter>[];
    var skipped = 0;
    final now = _clock();
    for (final character in marked) {
      if (character.alreadySaved || !taken.add(character.nameKey)) {
        skipped++;
        continue;
      }
      final id = _newId();
      final row = extractedCharacterRow(
        character,
        card: card,
        link: link,
        id: id,
        now: now,
      );
      writes.add((table: 'characters', id: id, payload: row));
      added.add(SavedCharacter(row));
    }
    if (writes.isNotEmpty) {
      await _database.applyChanges(LocalChanges(rows: writes));
    }
    return CardCharactersSaved(added: added, skipped: skipped, cardId: cardId);
  }
}
