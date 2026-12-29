import '../../engine/engine.dart'
    show Campaign, EngineEnv, encounterWasRequested;
import '../campaigns/campaign_cards.dart';
import '../content_guard.dart' show sexualCampaignProblem;
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../engine_campaign.dart' as engine_campaign show engineCampaignOf;
import '../engine_state_store.dart';
import '../campaigns/player_switch.dart';
import '../local_database.dart';
import '../settings/advanced_features_store.dart';
import '../settings/encounters_store.dart';
import '../settings/narration_variety_store.dart';
import '../settings/narration_check_store.dart';
import '../settings/outline_judge_store.dart';
import '../local_recap.dart';
import '../snapshot_chain.dart';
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
  }) : _database = database,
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

  /// The saved player characters who could take over (#1330).
  Future<List<({String id, String name})>> newcomers(String campaignId) =>
      PlayerSwitches(_database).newcomers(campaignId);

  /// Carries on as [characterId] after the player's character died (#1330).
  Future<void> playAs(String campaignId, String characterId) =>
      PlayerSwitches(_database).playAs(campaignId, characterId);

  /// Whether this device shows the advanced features (#430). Without them
  /// the map is hidden, so a turn adds new places without asking (#804).
  Future<bool> advancedFeaturesOn() async {
    try {
      return await _database.getSetting<Object>(AdvancedFeaturesStore.key) ==
          true;
    } catch (_) {
      return false;
    }
  }

  /// Whether [campaignId] varies its narration: the campaign's choice.
  Future<bool> narrationVarietyOn(String campaignId) =>
      NarrationVarietyStore(_database).isOn(campaignId);

  /// Whether a finished turn of [campaignId] is judged (#1185).
  Future<bool> narrationCheckOn(String campaignId) =>
      NarrationCheckStore(_database).isOn(campaignId);

  Future<bool> outlineJudgeOn(String campaignId) =>
      OutlineJudgeStore(_database).isOn(campaignId);

  /// Whether [campaignId] has random encounters: the campaign's choice, and
  /// only while advanced features are on.
  Future<bool> encountersOn(String campaignId) async {
    if (!await advancedFeaturesOn()) return false;
    return EncountersStore(_database).isOn(campaignId);
  }

  /// Whether the player asked [campaignId] for an encounter next turn.
  Future<bool> encounterRequested(String campaignId) =>
      EncountersStore(_database).isRequested(campaignId);

  /// The encounter the player asked for has happened.
  Future<void> encounterDone(String campaignId) =>
      EncountersStore(_database).request(campaignId, on: false);

  Future<List<Map<String, dynamic>>> listTurns(String campaignId) =>
      _turns.listForCampaign(campaignId);

  Future<Map<String, dynamic>?> campaign(String campaignId) =>
      _database.get('campaigns', campaignId);

  /// The campaign as the engine reads it (see [loadEngineCampaign]), or
  /// null when it is not stored.
  Future<Campaign?> engineCampaign(
    String campaignId, {
    EngineEnv env = const EngineEnv(),
  }) => loadEngineCampaign(_database, campaignId, env: env);

  /// The campaign as the engine reads it from its [row], already read (see
  /// [engineCampaignOf]).
  Future<Campaign> engineCampaignOf(
    String campaignId,
    Map<String, dynamic> row, {
    EngineEnv env = const EngineEnv(),
  }) => engine_campaign.engineCampaignOf(_database, campaignId, row, env: env);

  /// The card [campaignId] plays the character [id] with (see
  /// [CampaignCards]): the campaign's own copy when it has one (#515), else
  /// the saved character. Null when there is none or [id] is not an ID.
  Future<Map<String, dynamic>?> character(String campaignId, Object? id) =>
      CampaignCards(_database).card(campaignId, id);

  /// As [character], with the campaign row already read (#575): null plays
  /// the saved characters.
  Future<Map<String, dynamic>?> characterIn(
    Map<String, dynamic>? campaign,
    Object? id,
  ) => CampaignCards(_database).cardIn(campaign, id);

  /// Why [campaignId], whose stored row is [row], may not be played where no sexual content is allowed,
  /// or null (see [sexualCampaignProblem]).
  Future<String?> sexualProblem(String campaignId, Map<String, dynamic> row) =>
      sexualCampaignProblem(
        _database,
        campaignId,
        row: row,
        explicitModeAllowed: false,
      );

  /// The narration of the turn in [existing] already saved as [turnId], as
  /// the event to replay, or null when there is none. A retry of a turn
  /// that finished replays it rather than playing (and saving) it again;
  /// [trace] records that.
  TurnEvent? replay(
    TurnTrace trace,
    List<Map<String, dynamic>> existing,
    String? turnId,
  ) {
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
  ///
  /// The campaign's first turn also saves the state from before it, its
  /// [CampaignStartState] (#546), which Undo of that turn restores.
  ///
  /// The new snapshot keeps the whole state; the one before it, whole until
  /// now, is rewritten to keep only its changes from the new one (#564), so
  /// a campaign's snapshots grow by one change a turn.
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
    final recap = LocalRecap.build(
      [...existing, turn],
      label: recapLabel,
      seed: recapSeed,
    );
    // Read fresh, so an edit made while the turn played is kept, and once
    // for both snapshots (#575).
    final campaign = (row: await this.campaign(campaignId));
    final state = plainState(
      (await engineState.snapshotState(
        campaignId,
        pending: engineRows,
        campaign: campaign,
      )).toJson(),
    );
    final before = sequence == 1
        ? await engineState.snapshotState(campaignId, campaign: campaign)
        : null;
    final previous = await _previousAsChanges(
      campaignId,
      sequence,
      newerId: 'snapshot-$id',
      newerState: state,
    );
    await _database.applyChanges(
      LocalChanges(
        rows: [
          ...engineRows,
          ?previous,
          (table: 'turns', id: id, payload: {...turn, 'recap': recap}),
          (
            table: 'snapshots',
            id: 'snapshot-$id',
            payload: {
              'id': 'snapshot-$id',
              'campaign_id': campaignId,
              'sequence': sequence,
              'created_at': DateTime.now().toUtc().toIso8601String(),
              'state': state,
            },
          ),
          (
            table: 'recaps',
            id: campaignId,
            payload: LocalRecapRepository.payload(
              campaignId,
              StoredRecap(summary: recap, throughSequence: sequence),
            ),
          ),
        ],
        settings: {
          if (before != null)
            CampaignStartState.key(campaignId): CampaignStartState.value(
              firstTurnId: id,
              state: before,
            ),
        },
      ),
    );
  }

  /// The campaign's latest snapshot before [sequence], rewritten to keep
  /// only its changes from [newerState], the state of the snapshot
  /// [newerId] saved after it; or null when it is not whole, or no changes
  /// give it back exactly (then it stays whole).
  Future<LocalRow?> _previousAsChanges(
    String campaignId,
    int sequence, {
    required String newerId,
    required Map<String, dynamic> newerState,
  }) async {
    final entries = [
      for (final entry in await _database.listCampaignFields(
        'snapshots',
        campaignId,
        const ['id', 'sequence'],
      ))
        if (entry['sequence'] case final int at when at < sequence) entry,
    ]..sort(compareSnapshots);
    if (entries.isEmpty) return null;
    final id = entries.last['id'] as String;
    final row = await _database.get('snapshots', id);
    final olderState = row?['state'];
    if (row == null || olderState is! Map) return null;
    final compact = snapshotAfter(
      row,
      plainState(Map<String, dynamic>.from(olderState)),
      newerId: newerId,
      newerState: newerState,
    );
    if (compact['changes'] == null) return null;
    return (table: 'snapshots', id: id, payload: compact);
  }

  /// The latest turn of [campaignId] and the sequence Undo restores to,
  /// the one before it, when there is a state to restore there (#546): its
  /// snapshot, or before the first turn the [CampaignStartState] saved
  /// with it. Otherwise null, as for the first turn of a campaign played
  /// before #546. Reads only the fields it needs (#550).
  Future<({Map<String, dynamic> turn, int before})?> _undoPoint(
    String campaignId,
  ) async {
    final turns = await _database.listCampaignFields(
      'turns',
      campaignId,
      const ['id', 'sequence', 'player_input'],
    );
    if (turns.isEmpty) return null;
    final turn = turns.last;
    final sequence = turn['sequence'];
    if (sequence is! int || sequence < 1) return null;
    if (sequence == 1) {
      final start = await _database.getSetting<Object>(
        CampaignStartState.key(campaignId),
      );
      if (CampaignStartState.matching(start, turn['id']) == null) return null;
    } else {
      final snapshots = await _database.listCampaignFields(
        'snapshots',
        campaignId,
        const ['sequence'],
      );
      if (!snapshots.any((snapshot) => snapshot['sequence'] == sequence - 1)) {
        return null;
      }
    }
    return (turn: turn, before: sequence - 1);
  }

  /// Whether the latest turn of [campaignId] can be undone (#546).
  Future<bool> canUndoLastTurn(String campaignId) async =>
      await _undoPoint(campaignId) != null;

  /// Undoes the latest turn of [campaignId] (#546): restores the campaign
  /// to the snapshot before it, which removes the turn and puts back the
  /// state from before it (see [LocalDatabaseApi.restoreCampaignTo]), then
  /// rebuilds the recap from the turns that remain. Returns the undone
  /// turn's `id`, `sequence` and `player_input` (empty for the opening),
  /// or null when there is nothing to undo.
  Future<Map<String, dynamic>?> undoLastTurn(String campaignId) async {
    final point = await _undoPoint(campaignId);
    if (point == null) return null;
    // An encounter the player asked for, on this turn or for the next one,
    // is still wanted: Regenerate plays the turn again. The restore clears it.
    final encounters = EncountersStore(_database);
    final encounter =
        encounterWasRequested(
          (await listTurns(campaignId)).lastOrNull?['outcomes'],
        ) ||
        await encounters.isRequested(campaignId);
    await _database.restoreCampaignTo(campaignId, point.before);
    if (encounter) {
      try {
        await encounters.request(campaignId, on: true);
      } catch (error) {
        _logger.error('encounter request could not be kept: $error');
      }
    }
    // The restore removed the recap; the next turn would rebuild it, but
    // the player should see a current one now.
    final remaining = await listTurns(campaignId);
    if (remaining.isNotEmpty) await _storeRecap(campaignId, remaining);
    return point.turn;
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
    String campaignId,
    List<Map<String, dynamic>> turns,
  ) async {
    final summary = LocalRecap.build(turns, label: recapLabel, seed: recapSeed);
    final latest = turns.last['sequence'];
    if (latest is int) {
      try {
        await _recaps.save(
          campaignId,
          StoredRecap(summary: summary, throughSequence: latest),
        );
      } catch (error) {
        _logger.error('recap could not be stored: $error');
      }
    }
    return summary;
  }
}
