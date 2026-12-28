import '../engine_campaign.dart' show additionalNpcIds;
import '../json_coerce.dart';
import '../local_database_api.dart';

/// The characters the player deleted from the library while a campaign still
/// used them (#561). Their rows stay, as the campaign and its export read
/// them, but nothing offers them any more; [purge] deletes them once no
/// campaign uses them.
///
/// A setting of this device, kept as a list of character IDs. No export or
/// backup carries it: a restored character is in the library again.
class HiddenCharacters {
  const HiddenCharacters(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'hidden_characters';

  /// The IDs hidden. An unreadable or missing value is none.
  Future<Set<String>> ids() async {
    final stored = await _database.getSetting<Object>(key);
    return {
      if (stored is List)
        for (final id in stored)
          if (id is String && id.isNotEmpty) id,
    };
  }

  /// The saved characters that are not hidden.
  Future<List<Map<String, dynamic>>> visibleRows() async {
    final hidden = await ids();
    return [
      for (final row in await _database.list('characters'))
        if (!hidden.contains(row['id'])) row,
    ];
  }

  /// Offers [shown] again, as when they are saved or restored anew.
  Future<void> show(Iterable<String> shown) async {
    final hidden = await ids();
    final left = hidden.difference(shown.toSet());
    if (left.length != hidden.length) {
      await _database.putSetting(key, left.toList()..sort());
    }
  }

  /// Deletes the characters [deleted] that no campaign uses, and hides the
  /// others, all in one transaction. Returns the titles of the campaigns
  /// that keep one, sorted.
  Future<List<String>> delete(Set<String> deleted) async {
    final used = await usedBy();
    final hidden = await ids();
    final kept = deleted.where(used.containsKey).toSet();
    final left = {...hidden.difference(deleted), ...kept};
    await _database.applyChanges(
      LocalChanges(
        deletedRows: [
          for (final id in deleted.difference(kept))
            (table: 'characters', id: id),
        ],
        settings: {
          if (left.length != hidden.length || !left.containsAll(hidden))
            key: left.toList()..sort(),
        },
      ),
    );
    return {for (final id in kept) ...used[id]!}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  /// Deletes each hidden character that no campaign uses any more.
  Future<void> purge() async {
    final hidden = await ids();
    if (hidden.isEmpty) return;
    final used = await usedBy();
    if (hidden.every(used.containsKey)) return;
    await delete(hidden);
  }

  /// Campaign titles by the ID of each character they reference as the
  /// player, the primary NPC or another NPC.
  Future<Map<String, Set<String>>> usedBy() async {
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
}
