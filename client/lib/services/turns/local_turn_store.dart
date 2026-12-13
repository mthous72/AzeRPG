import '../../engine/engine.dart' show Campaign, EngineEnv;
import '../campaigns/campaign_cards.dart';
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import '../local_recap.dart';
import 'campaign_opening.dart';
import 'turn_provider.dart';

/// Turns, snapshots and recaps kept in the local database, shared by the
/// offline and direct providers.
class LocalTurnStore {
  LocalTurnStore(
    LocalDatabaseApi database, {
    required this.recapLabel,
    this.recapSeed = 0,
    DiagnosticLogger? logger,
  })  : _database = database,
        _turns = LocalTurnRepository(database),
        _recaps = LocalRecapRepository(database),
        _logger = logger ?? const DiagnosticLogger();

  /// Starts each recap, such as "Offline recap".
  final String recapLabel;
  final int recapSeed;

  final LocalDatabaseApi _database;
  final TurnRepository _turns;
  final RecapRepository _recaps;
  final DiagnosticLogger _logger;

  /// The campaigns' engine state in the same database.
  EngineStateStore get engineState => EngineStateStore(_database);

  Future<List<Map<String, dynamic>>> listTurns(String campaignId) =>
      _turns.listForCampaign(campaignId);

  Future<Map<String, dynamic>?> campaign(String campaignId) =>
      _database.get('campaigns', campaignId);

  /// The campaign as the engine reads it (see [loadEngineCampaign]), or
  /// null when it is not stored.
  Future<Campaign?> engineCampaign(String campaignId,
          {EngineEnv env = const EngineEnv()}) =>
      loadEngineCampaign(_database, campaignId, env: env);

  /// The card [campaignId] plays the character [id] with (see
  /// [CampaignCards]): the campaign's own copy when it has one (#515), else
  /// the saved character. Null when there is none or [id] is not an ID.
  Future<Map<String, dynamic>?> character(String campaignId, Object? id) =>
      CampaignCards(_database).card(campaignId, id);

  /// The narration of the turn in [existing] already saved as [turnId], as
  /// the event to replay, or null when there is none. A retry of a turn
  /// that finished replays it rather than playing (and saving) it again;
  /// [trace] records that.
  TurnEvent? replay(
      TurnTrace trace, List<Map<String, dynamic>> existing, String? turnId) {
    if (turnId == null) return null;
    for (final saved in existing) {
      if (saved['id'] != turnId) continue;
      trace
        ..savedTurnId = turnId
        ..replayed = true;
      if (saved[openingKey] case final String source) trace.opening = source;
      return TurnEvent.narration(saved['narration'] as String? ?? '');
    }
    return null;
  }

  /// Saves a played turn after [existing], its snapshot, and the campaign's
  /// updated recap, in one transaction: a turn is never saved without its
  /// restore point.
  ///
  /// [engineRows] are the engine state the turn changed (rows of
  /// [EngineTables], built by [EngineStateStore]). They are saved in the
  /// same transaction, and the snapshot keeps the campaign's engine state
  /// as it is after them. [engineTurn] holds what else the engine recorded
  /// for the turn, such as its proposals; it is kept on the turn.
  Future<void> saveTurn({
    required String campaignId,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String narration,
    List<LocalRow> engineRows = const [],
    Map<String, dynamic> engineTurn = const {},
  }) async {
    final sequence = existing.length + 1;
    final turn = <String, dynamic>{
      ...engineTurn,
      'id': id,
      'campaign_id': campaignId,
      'sequence': sequence,
      'player_input': playerInput,
      'narration': narration,
    };
    final recap = LocalRecap.build([...existing, turn],
        label: recapLabel, seed: recapSeed);
    final state =
        await engineState.snapshotState(campaignId, pending: engineRows);
    await _database.applyChanges(LocalChanges(rows: [
      ...engineRows,
      (table: 'turns', id: id, payload: {...turn, 'recap': recap}),
      (
        table: 'snapshots',
        id: 'snapshot-$id',
        payload: {
          'id': 'snapshot-$id',
          'campaign_id': campaignId,
          'sequence': sequence,
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'state': state.toJson(),
        },
      ),
      (
        table: 'recaps',
        id: campaignId,
        payload: LocalRecapRepository.payload(
            campaignId, StoredRecap(summary: recap, throughSequence: sequence)),
      ),
    ]));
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
}
