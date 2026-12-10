import 'dart:convert';

import '../../engine/engine.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

export '../engine_campaign.dart' show enginePromptSettings;

/// The engine's part of a turn played on this device (ADR-009): the prompt
/// a direct turn sends, and what both direct and offline turns do with the
/// reply. It is what `TurnGenerator` and `TurnApplicationService` are to the
/// backend.
///
/// A turn is played in three steps: [loadCampaign], then for a turn that
/// calls a model [prompt], then [save] with the whole reply.
class DeviceTurnEngine {
  DeviceTurnEngine(this._store, {this.env = const EngineEnv()});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign, a character or its engine state is stored in a form the
  /// engine cannot read.
  static const campaignInvalid = 'campaign_invalid';

  /// The turn itself is not acceptable, such as an empty action.
  static const turnInvalid = 'turn_invalid';

  static const _campaignInvalidMessage =
      "This campaign's saved data could not be read.";

  final LocalTurnStore _store;
  final EngineEnv env;

  /// The campaign as the engine reads it, with its primary NPC's state.
  ///
  /// The stored row is the device's own shape, so only the fields the
  /// engine knows are passed on. Throws a [TurnStreamException] with the
  /// code [campaignNotFound] or [campaignInvalid].
  Future<Campaign> loadCampaign(String campaignId, TurnTrace trace) async {
    final campaign = await _readable(
        trace, () => _store.engineCampaign(campaignId, env: env));
    if (campaign == null) {
      throw TurnStreamException('This campaign is not on this device.',
          requestId: trace.requestId, code: campaignNotFound);
    }
    return campaign;
  }

  /// The prompt for the next turn of [campaign], after the turns
  /// [existing]: the engine's protected layers with [sx5Instructions], the
  /// campaign and its two characters, the active scene and beat, the
  /// earlier turns and [playerInput]. The scene and beat are where the
  /// campaign's approved outline is (see `outlinePosition`); a campaign
  /// with no approved outline has none.
  ///
  /// A model setting the campaign leaves unset uses [defaults]. Throws a
  /// [TurnStreamException]: `context_character_missing` when a character is
  /// gone, [campaignInvalid] when stored data cannot be read.
  Future<TurnPrompt> prompt({
    required Campaign campaign,
    required List<Map<String, dynamic>> existing,
    required String playerInput,
    required String sx5Instructions,
    required ModelOverrides defaults,
    required TurnTrace trace,
  }) =>
      _readable(trace, () async {
        final position = outlinePosition(
            await _store.engineState.approvedOutline(campaign.id));
        final LoadedCampaignContext context;
        try {
          context = loadCampaignContext(
            campaign: campaign,
            user: await _character(campaign.userCharacterId),
            npc: await _character(campaign.primaryNpcId),
            sx5Instructions: sx5Instructions,
            scene: position?.scene,
            beat: position?.beat,
            env: env,
          );
        } on TurnContextError catch (error) {
          throw TurnStreamException(error.message,
              requestId: trace.requestId, code: error.code);
        }
        return context.turnPrompt(
          playerInput,
          model: effectiveModelSettings(campaign, defaults: defaults),
          history: TurnHistory.fromTurns(campaign, _history(campaign, existing),
              env: env),
        );
      });

  /// Saves the turn [id] of [campaign] from the model's whole reply, [raw],
  /// of which the player saw [shown]. The reply's NPC state proposals are
  /// validated and applied, and the new state is saved in the turn's own
  /// transaction. Returns how many proposals were applied.
  ///
  /// Throws a [TurnStreamException] and saves nothing when the reply cannot
  /// be read (`model_invalid_output`), a proposal may not be applied
  /// (`model_invalid_update`) or the turn is not acceptable ([turnInvalid]).
  Future<int> save({
    required Campaign campaign,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String raw,
    required String shown,
    required TurnTrace trace,
  }) async {
    final AppliedTurn applied;
    try {
      applied = applyTurn(
        buildTurn(
          campaign: campaign,
          playerInput: playerInput,
          raw: raw,
          shown: shown,
          turnId: id,
          env: env,
        ),
        campaign,
        env: env,
      );
    } on TurnGenerationError catch (error) {
      throw TurnStreamException(error.message,
          requestId: trace.requestId, code: error.code);
    } on EngineValueError {
      throw TurnStreamException('This turn could not be played.',
          requestId: trace.requestId, code: turnInvalid);
    }
    final turn = applied.turn;
    final appliedIds = turn.appliedUpdateIds;
    final engineRows = <LocalRow>[
      if (appliedIds.isNotEmpty)
        EngineStateStore.npcStateRow(
            campaign.id, applied.campaign.primaryNpcState!),
    ];
    final engineTurn = <String, dynamic>{
      'proposed_updates': [
        for (final proposal in turn.proposedUpdates) proposal.json,
      ],
      'applied_update_ids': appliedIds,
      'created_at': turn.createdAt,
    };
    try {
      // A number such as 1e999 reads as infinity, which cannot be stored.
      jsonEncode([engineTurn, for (final row in engineRows) row.payload]);
    } on JsonUnsupportedObjectError {
      final error = invalidUpdate();
      throw TurnStreamException(error.message,
          requestId: trace.requestId, code: error.code);
    }
    await _store.saveTurn(
      campaignId: campaign.id,
      existing: existing,
      id: id,
      playerInput: playerInput,
      narration: turn.narration,
      engineRows: engineRows,
      engineTurn: engineTurn,
    );
    return appliedIds.length;
  }

  /// Where [campaignId] is in its approved outline, as the player is shown
  /// it, or null when it has no approved outline, every beat is finished,
  /// or the stored outline cannot be read.
  Future<CurrentScene?> currentScene(String campaignId) async {
    final OutlinePosition? position;
    try {
      position =
          outlinePosition(await _store.engineState.approvedOutline(campaignId));
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
    if (position == null) return null;
    final objective = position.beat.objective.trim();
    return CurrentScene(
      title: position.scene.title,
      objective:
          objective.isEmpty ? position.scene.objective.trim() : objective,
    );
  }

  /// What the player is told when [applied] proposals changed the NPC's
  /// state, as the backend words it, or null when none did.
  static String? outcomeSummary(int applied) =>
      applied > 0 ? 'Applied state updates: $applied' : null;

  Future<Character?> _character(String id) async {
    final row = await _store.character(id);
    if (row == null) return null;
    return Character.validate({
      'id': id,
      'name': engineTitle(row['name'], 'Unnamed'),
      'role': row['role'],
      'description': _text(row['description']),
    }, env);
  }

  /// The stored turns the engine can read, oldest first.
  List<Turn> _history(Campaign campaign, List<Map<String, dynamic>> existing) {
    int sequence(Map<String, dynamic> row) =>
        row['sequence'] is num ? (row['sequence'] as num).toInt() : 0;
    final sorted = [...existing]
      ..sort((a, b) => sequence(a).compareTo(sequence(b)));
    return [
      for (final row in sorted)
        if (row['id'] is String && _text(row['player_input']).isNotEmpty)
          Turn.validate({
            'id': row['id'],
            'campaign_id': campaign.id,
            'player_input': row['player_input'],
            'narration': _text(row['narration']),
          }, env),
    ];
  }

  /// Runs [read]; stored data the engine refuses becomes a
  /// [TurnStreamException] with the code [campaignInvalid].
  Future<T> _readable<T>(TurnTrace trace, Future<T> Function() read) async {
    try {
      return await read();
    } on EngineValueError {
      throw TurnStreamException(_campaignInvalidMessage,
          requestId: trace.requestId, code: campaignInvalid);
    } on TypeError {
      throw TurnStreamException(_campaignInvalidMessage,
          requestId: trace.requestId, code: campaignInvalid);
    }
  }
}

/// [value] as stored text, or ''.
String _text(Object? value) => value is String ? value : '';
