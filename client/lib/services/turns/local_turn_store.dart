import '../diagnostic_logger.dart';
import '../local_database.dart';
import '../local_recap.dart';

/// Turns, snapshots and recaps kept in the local database, shared by the
/// offline and direct providers.
class LocalTurnStore {
  LocalTurnStore(
    LocalDatabase database, {
    required this.recapLabel,
    this.recapSeed = 0,
    DiagnosticLogger? logger,
  })  : _turns = LocalTurnRepository(database),
        _snapshots = LocalSnapshotRepository(database),
        _recaps = LocalRecapRepository(database),
        _campaigns = LocalCampaignRepository(database),
        _characters = LocalCharacterRepository(database),
        _logger = logger ?? const DiagnosticLogger();

  /// Starts each recap, such as "Offline recap".
  final String recapLabel;
  final int recapSeed;

  final TurnRepository _turns;
  final SnapshotRepository _snapshots;
  final RecapRepository _recaps;
  final CampaignRepository _campaigns;
  final CharacterRepository _characters;
  final DiagnosticLogger _logger;

  Future<List<Map<String, dynamic>>> listTurns(String campaignId) =>
      _turns.listForCampaign(campaignId);

  Future<Map<String, dynamic>?> campaign(String campaignId) async =>
      findById(await _campaigns.list(), campaignId);

  Future<List<Map<String, dynamic>>> characters() => _characters.list();

  /// Saves a played turn after [existing], its snapshot, and the campaign's
  /// updated recap.
  Future<void> saveTurn({
    required String campaignId,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String narration,
  }) async {
    final sequence = existing.length + 1;
    final turn = <String, dynamic>{
      'id': id,
      'campaign_id': campaignId,
      'sequence': sequence,
      'player_input': playerInput,
      'narration': narration,
    };
    final recap = await _storeRecap(campaignId, [...existing, turn]);
    await _turns.save({...turn, 'recap': recap});
    await _snapshots.save({
      'id': 'snapshot-$id',
      'campaign_id': campaignId,
      'sequence': sequence,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// The stored recap when it covers the latest turn; otherwise one built
  /// from the turns, which is then stored.
  Future<String> loadRecap(String campaignId) async {
    final turns = await listTurns(campaignId);
    if (turns.isEmpty) return LocalRecap.empty;
    final latest = turns.last['sequence'];
    final stored = await _recaps.read(campaignId);
    if (stored != null && stored.throughSequence == latest) {
      return stored.summary;
    }
    return _storeRecap(campaignId, turns);
  }

  /// Builds the recap of [turns] and stores it. A recap that cannot be stored
  /// is still returned: it is rebuilt next time.
  Future<String> _storeRecap(
      String campaignId, List<Map<String, dynamic>> turns) async {
    final summary = LocalRecap.build(turns, label: recapLabel, seed: recapSeed);
    final latest = turns.last['sequence'];
    if (latest is int) {
      try {
        await _recaps.save(
            campaignId, StoredRecap(summary: summary, throughSequence: latest));
      } catch (error) {
        _logger.error('recap could not be stored: $error');
      }
    }
    return summary;
  }

  static Map<String, dynamic>? findById(
      List<Map<String, dynamic>> rows, Object? id) {
    for (final row in rows) {
      if (row['id'] == id) return row;
    }
    return null;
  }
}
