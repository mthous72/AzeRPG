import 'package:azerpg_client/services/local_database.dart';

/// Saves the campaign [id] in [database] as stored rows: "Ash Coast", with
/// a player character, Ari (`user-<id>`), and a primary NPC, Edrin
/// (`npc-<id>`). [campaign] adds to or replaces the campaign's fields.
///
/// For a test that needs a campaign with an ID it chooses; a turn played
/// on the device needs its campaign to be stored.
Future<void> saveCampaignRows(
  LocalDatabaseApi database,
  String id, {
  Map<String, dynamic> campaign = const {},
}) async {
  await database.put('characters', 'user-$id', {
    'id': 'user-$id',
    'name': 'Ari',
    'role': 'user',
    'description': 'A courier.',
  });
  await database.put('characters', 'npc-$id', {
    'id': 'npc-$id',
    'name': 'Edrin',
    'role': 'npc',
    'description': 'The harbor master.',
  });
  await database.put('campaigns', id, {
    'id': id,
    'title': 'Ash Coast',
    'premise': 'A storm is coming.',
    'user_character_id': 'user-$id',
    'primary_npc_id': 'npc-$id',
    ...campaign,
  });
}
