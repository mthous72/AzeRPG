import 'dart:convert';
import 'dart:typed_data';

import '../campaigns/campaign_cards.dart';
import '../campaigns/campaign_row_repository.dart';
import '../card_import/local_card_parser.dart';
import '../engine_campaign.dart' show additionalNpcIds;
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../settings/favorite_characters_store.dart';
import 'card_characters.dart';
import 'character_card.dart';
import 'character_copies.dart';

/// A character cannot be deleted because campaigns still use it. [message]
/// is shown to the player.
class CharacterInUse implements Exception {
  const CharacterInUse(this.titles);

  /// The titles of the campaigns that use the character.
  final List<String> titles;

  String get message => characterInUseMessage(titles);

  @override
  String toString() => message;
}

/// The sentence that says which campaigns use a character.
String characterInUseMessage(List<String> titles) =>
    'In use by ${titles.join(', ')}. Remove it from '
    '${titles.length == 1 ? 'that campaign' : 'those campaigns'} first.';

/// A saved character and the campaigns that use it.
class LibraryCharacter {
  const LibraryCharacter(this.character, this.usedBy, {this.sourceName});

  final SavedCharacter character;

  /// Titles of the campaigns that reference the character, sorted.
  final List<String> usedBy;

  /// The name of the card the character was pulled out of (#785): the
  /// card's row's current name, else the name its link stored when the card
  /// was deleted. Null for a character with no card link.
  final String? sourceName;

  /// The character's link to the card it was pulled out of (#785), or null.
  SourceCardLink? get sourceCard => SourceCardLink.of(character.json);

  String get id => character.id;

  /// The name, or "Unnamed character" for a row with none.
  String get name {
    final name = jsonText(character.json['name']).trim();
    return name.isEmpty ? unnamedCharacter : name;
  }

  bool get inUse => usedBy.isNotEmpty;
}

/// Lists, edits, deletes and exports the characters saved on this device
/// (#561, #1311).
class CharacterLibraryService {
  const CharacterLibraryService(this._database, {this.favorites});

  final LocalDatabaseApi _database;

  /// The characters the player starred (#787), which the pickers list first.
  /// A deleted character leaves it. Null keeps no favorites.
  final FavoriteCharactersStore? favorites;

  /// Every saved character, by lower-case name then ID.
  Future<List<LibraryCharacter>> list() async {
    final used = await _usedBy();
    final rows = await _database.list('characters');
    final names = {
      for (final row in rows)
        if (row['id'] case final String id when id.isNotEmpty)
          id: jsonText(row['name']),
    };
    final characters =
        [
          for (final row in rows)
            if (row['id'] case final String id when id.isNotEmpty)
              LibraryCharacter(
                SavedCharacter(row),
                (used[id] ?? const <String>{}).toList()
                  ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
                sourceName: sourceName(SourceCardLink.of(row), names),
              ),
        ]..sort((a, b) {
          final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return byName != 0 ? byName : a.id.compareTo(b.id);
        });
    return characters;
  }

  /// The name of the card [link] points to (#785): the current name of its
  /// row in [names] (names by ID) when it has one, else the name the link
  /// stored. Null without a link.
  static String? sourceName(SourceCardLink? link, Map<String, String> names) {
    if (link == null) return null;
    final current = names[link.id];
    if (current != null && current.isNotEmpty) return current;
    return link.name.isEmpty ? unnamedCharacter : link.name;
  }

  /// Saves [character] over the saved one [id] (#1311) without changing any
  /// campaign: first, every campaign that reads that row gets it, as it is,
  /// as its own copy (ADR-016). Returns the saved row.
  Future<Map<String, dynamic>> update(
    String id,
    Map<String, dynamic> character,
  ) async {
    final saved = {...character, 'id': id};
    final current = await _database.get('characters', id);
    if (current != null) {
      if (jsonEncode(current) == jsonEncode(saved)) return saved;
      await _keepForCampaigns(id, current);
    }
    await _database.put('characters', id, saved);
    return saved;
  }

  /// Gives each campaign with [id] and no copy of it [card] as its copy.
  Future<void> _keepForCampaigns(String id, Map<String, dynamic> card) async {
    final rows = CampaignRowRepository(_database);
    for (final campaign in await _database.list('campaigns')) {
      final campaignId = campaign['id'];
      if (campaignId is! String) continue;
      await rows.update(campaignId, (row) {
        final members = [
          row['user_character_id'],
          row['primary_npc_id'],
          ...additionalNpcIds(row),
        ];
        if (!members.contains(id) || campaignCardCopy(row, id) != null) {
          return null;
        }
        final copies = row[characterCopiesKey];
        return {
          ...row,
          characterCopiesKey: {
            if (copies is Map) ...Map<String, dynamic>.from(copies),
            id: {...card, 'id': id},
          },
        };
      }, notFound: () => StateError('the campaign was deleted'));
    }
  }

  /// Deletes the character [id] from this device. Throws a [CharacterInUse]
  /// when a campaign uses it. A missing row is not an error.
  Future<void> delete(String id) async {
    final titles = ((await _usedBy())[id] ?? const <String>{}).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (titles.isNotEmpty) throw CharacterInUse(titles);
    await _database.applyChanges(
      LocalChanges(deletedRows: [(table: 'characters', id: id)]),
    );
    await favorites?.remove(id);
  }

  /// Deletes the characters [ids] in one transaction (#786): all of them,
  /// or none. The use is checked again here, so a character that a campaign
  /// came to use since the list was shown refuses the whole delete with a
  /// [CharacterInUse] naming every campaign involved. Missing rows are not
  /// an error.
  Future<void> deleteAll(Iterable<String> ids) async {
    final wanted = ids.toSet();
    if (wanted.isEmpty) return;
    final used = await _usedBy();
    final titles = {for (final id in wanted) ...?used[id]}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (titles.isNotEmpty) throw CharacterInUse(titles);
    await _database.applyChanges(
      LocalChanges(
        deletedRows: [for (final id in wanted) (table: 'characters', id: id)],
      ),
    );
    await favorites?.removeAll(wanted);
  }

  /// The setting that says [removeDuplicatesOnce] has run (#974).
  static const duplicatesRemovedKey = 'duplicate_characters_removed';

  /// [removeDuplicates], once per device (#974): it clears the copies made
  /// before the player was asked about a saved name, and later leaves a
  /// duplicate the player chose to save. Returns how many rows it removed.
  Future<int> removeDuplicatesOnce() async {
    if (await _database.getSetting<bool>(duplicatesRemovedKey) == true) {
      return 0;
    }
    final removed = await removeDuplicates();
    await _database.putSetting(duplicatesRemovedKey, true);
    return removed;
  }

  /// Removes the copies of each saved character (#974), such as the same
  /// card imported twice: of the rows with one [characterCopyKey], the one
  /// [compareCopies] keeps stays. A copy a campaign uses stays too, as the
  /// campaign refers to it by ID. Card links to a removed copy, and its
  /// star, move to the kept one. Returns how many rows were removed.
  Future<int> removeDuplicates() async {
    final rows = [
      for (final row in await _database.list('characters'))
        if (row['id'] case final String id when id.isNotEmpty) row,
    ];
    final byKey = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      (byKey[characterCopyKey(row)] ??= []).add(row);
    }
    final used = await _usedBy();
    final moved = <String, String>{};
    for (final copies in byKey.values) {
      if (copies.length < 2) continue;
      copies.sort(compareCopies);
      final kept = copies.first['id'] as String;
      for (final copy in copies.skip(1)) {
        final id = copy['id'] as String;
        if (!used.containsKey(id)) moved[id] = kept;
      }
    }
    if (moved.isEmpty) return 0;
    final relinked = <LocalRow>[
      for (final row in rows)
        if (!moved.containsKey(row['id']))
          if (SourceCardLink.of(row) case final link?
              when moved.containsKey(link.id))
            (
              table: 'characters',
              id: row['id'] as String,
              payload: {
                ...row,
                'extensions': {
                  ...jsonMap(row['extensions']),
                  sourceCardKey: SourceCardLink(
                    id: moved[link.id]!,
                    name: link.name,
                    fingerprint: link.fingerprint,
                  ).toJson(),
                },
              },
            ),
    ];
    await _database.applyChanges(
      LocalChanges(
        deletedRows: [
          for (final id in moved.keys) (table: 'characters', id: id),
        ],
        rows: relinked,
      ),
    );
    await favorites?.move(moved);
    return moved.length;
  }

  /// Campaign titles by the ID of each character they reference as the
  /// player, the primary NPC or another NPC.
  Future<Map<String, Set<String>>> _usedBy() async {
    final used = <String, Set<String>>{};
    for (final campaign in await _database.list('campaigns')) {
      final title = jsonText(campaign['title']).trim();
      final label = title.isEmpty ? 'an untitled campaign' : title;
      for (final id in [
        campaign['user_character_id'],
        campaign['primary_npc_id'],
        ...additionalNpcIds(campaign),
      ]) {
        if (id is String && id.isNotEmpty) {
          (used[id] ??= <String>{}).add(label);
        }
      }
    }
    return used;
  }

  /// [character] as a flat card the importer reads back (#561): its fields
  /// with its extensions at the top level, and no ID or provenance. An
  /// extension named like a card field is left out, as it would be
  /// misread.
  static Map<String, dynamic> cardJson(Map<String, dynamic> character) {
    const fields = [
      'name',
      'role',
      'description',
      'aliases',
      'goals',
      'personality',
    ];
    final extensions = character['extensions'];
    return {
      for (final field in fields) field: character[field],
      if (character['mechanical'] != null)
        'mechanical': character['mechanical'],
      if (extensions is Map)
        for (final entry in extensions.entries)
          if (entry.key is String &&
              !LocalCardParser.knownKeys.contains(entry.key) &&
              entry.key != 'id' &&
              entry.key != 'provenance')
            entry.key as String: entry.value,
    };
  }

  /// [cardJson] as pretty-printed UTF-8.
  static Uint8List cardJsonBytes(Map<String, dynamic> character) =>
      Uint8List.fromList(
        utf8.encode(
          const JsonEncoder.withIndent('  ').convert(cardJson(character)),
        ),
      );
}
