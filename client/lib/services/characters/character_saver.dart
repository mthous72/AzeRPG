/// Saving a campaign's player character to the library (#1462), as a new
/// character or over the one they came from.
library;

import '../../engine/engine.dart';
import '../ids.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../starter_characters/starter_character_ids.dart';
import 'character_library_service.dart';
import 'character_snapshot.dart';
import 'hidden_characters.dart';
import 'saved_from.dart';

/// A character ready to save.
class PendingSave {
  const PendingSave(this.character, {this.originalId, this.originalName});

  /// The snapshot, with no ID.
  final Map<String, dynamic> character;

  /// The saved character that can be replaced; null when there is none.
  final String? originalId;
  final String? originalName;

  String get name => jsonText(character['name']);
}

class CharacterSaver {
  CharacterSaver(
    this._database,
    this._library, {
    Future<SrdRules> Function()? rules,
    String Function()? newId,
  }) : _snapshots = CharacterSnapshots(_database, rules: rules),
       _newId = newId ?? newLocalId;

  final LocalDatabaseApi _database;
  final CharacterLibraryService _library;
  final CharacterSnapshots _snapshots;
  final String Function() _newId;

  /// The player's character of [campaignId] as they stand. Nothing is
  /// written. Throws a [CharacterSnapshotException] as
  /// [CharacterSnapshots.player] does.
  Future<PendingSave> prepare(String campaignId) async {
    final snapshot = await _snapshots.player(campaignId);
    final campaign = await _database.get('campaigns', campaignId);
    final title = jsonText(campaign?['title']).trim();
    final id = campaign?['user_character_id'] as String;
    final level =
        characterSheetOf(snapshot)?.level ??
        jsonMap(snapshot['mechanical'])['level'];
    final character = <String, dynamic>{
      ...snapshot,
      'role': 'user',
      'extensions': {
        ...jsonMap(snapshot['extensions']),
        savedFromKey: SavedFrom(
          title.isEmpty ? 'Untitled' : title,
          level: level is int ? level : null,
        ).toJson(),
      },
    }..remove('id');
    // A starter is the app's own, and a deleted one is not offered back.
    final original =
        isStarterCharacterId(id) ||
            (await HiddenCharacters(_database).ids()).contains(id)
        ? null
        : await _database.get('characters', id);
    return PendingSave(
      character,
      originalId: original == null ? null : id,
      originalName: original == null ? null : jsonText(original['name']),
    );
  }

  /// Saves [pending] as a new character, or with [replace] over the one it
  /// came from. Other campaigns that use that one keep it as it is (see
  /// [CharacterLibraryService.update]).
  Future<void> save(PendingSave pending, {bool replace = false}) async {
    final id = replace ? pending.originalId : _newId();
    if (id == null) {
      throw const CharacterSnapshotException(
        'There is no saved character to replace.',
      );
    }
    await _library.update(id, pending.character);
  }
}
