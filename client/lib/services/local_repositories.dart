import 'local_database.dart';

abstract interface class CharacterRepository {
  Future<void> save(Map<String, dynamic> character);
  Future<List<Map<String, dynamic>>> list();
}

abstract interface class CampaignRepository {
  Future<void> save(Map<String, dynamic> campaign);
  Future<List<Map<String, dynamic>>> list();
}

abstract interface class SettingsRepository {
  Future<void> save(String key, Object value);
  Future<T?> read<T>(String key);
}

class LocalCharacterRepository implements CharacterRepository {
  LocalCharacterRepository(this.database);
  final LocalDatabaseApi database;

  @override
  Future<void> save(Map<String, dynamic> character) =>
      database.put('characters', character['id'] as String, character);

  @override
  Future<List<Map<String, dynamic>>> list() => database.list('characters');
}

class LocalCampaignRepository implements CampaignRepository {
  LocalCampaignRepository(this.database);
  final LocalDatabaseApi database;

  @override
  Future<void> save(Map<String, dynamic> campaign) =>
      database.put('campaigns', campaign['id'] as String, campaign);

  @override
  Future<List<Map<String, dynamic>>> list() => database.list('campaigns');
}

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this.database);
  final LocalDatabaseApi database;

  @override
  Future<void> save(String key, Object value) =>
      database.putSetting(key, value);

  @override
  Future<T?> read<T>(String key) => database.getSetting<T>(key);
}

/// The turns of each campaign.
abstract interface class TurnRepository {
  /// Saves [turn], which must carry `id`, `campaign_id` and `sequence`.
  Future<void> save(Map<String, dynamic> turn);

  /// A campaign's turns in sequence order.
  Future<List<Map<String, dynamic>>> listForCampaign(String campaignId);
}

/// The restore points of each campaign, one per turn.
abstract interface class SnapshotRepository {
  /// Saves [snapshot], which must carry `id`, `campaign_id` and `sequence`.
  Future<void> save(Map<String, dynamic> snapshot);

  /// A campaign's snapshots in sequence order.
  Future<List<Map<String, dynamic>>> listForCampaign(String campaignId);

  /// Returns a campaign to the point after turn [sequence]: removes later
  /// turns and snapshots and its stored recap, in one transaction.
  Future<void> restoreTo(String campaignId, int sequence);
}

/// A stored recap: its text and the last turn it covers.
class StoredRecap {
  const StoredRecap({required this.summary, required this.throughSequence});

  final String summary;
  final int throughSequence;
}

/// The latest recap of each campaign.
abstract interface class RecapRepository {
  Future<void> save(String campaignId, StoredRecap recap);

  /// The stored recap, or null when there is none or it cannot be read.
  Future<StoredRecap?> read(String campaignId);
}

class LocalTurnRepository implements TurnRepository {
  LocalTurnRepository(this.database);
  final LocalDatabaseApi database;

  @override
  Future<void> save(Map<String, dynamic> turn) =>
      database.put('turns', turn['id'] as String, turn);

  @override
  Future<List<Map<String, dynamic>>> listForCampaign(String campaignId) =>
      database.listCampaignItems('turns', campaignId);
}

class LocalSnapshotRepository implements SnapshotRepository {
  LocalSnapshotRepository(this.database);
  final LocalDatabaseApi database;

  @override
  Future<void> save(Map<String, dynamic> snapshot) =>
      database.put('snapshots', snapshot['id'] as String, snapshot);

  @override
  Future<List<Map<String, dynamic>>> listForCampaign(String campaignId) =>
      database.listCampaignItems('snapshots', campaignId);

  @override
  Future<void> restoreTo(String campaignId, int sequence) =>
      database.restoreCampaignTo(campaignId, sequence);
}

class LocalRecapRepository implements RecapRepository {
  LocalRecapRepository(this.database);
  final LocalDatabaseApi database;

  @override
  Future<void> save(String campaignId, StoredRecap recap) =>
      // One row per campaign, keyed by its id.
      database.put('recaps', campaignId, payload(campaignId, recap));

  /// The stored row of [recap].
  static Map<String, dynamic> payload(String campaignId, StoredRecap recap) => {
        'campaign_id': campaignId,
        'summary': recap.summary,
        'through_sequence': recap.throughSequence,
      };

  @override
  Future<StoredRecap?> read(String campaignId) async {
    final rows = await database.listCampaignItems('recaps', campaignId);
    if (rows.isEmpty) return null;
    final summary = rows.first['summary'];
    final through = rows.first['through_sequence'];
    if (summary is! String || through is! int) return null;
    return StoredRecap(summary: summary, throughSequence: through);
  }
}
