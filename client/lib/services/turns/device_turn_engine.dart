import 'dart:convert';

import '../../engine/engine.dart';
import '../campaign_prompt_settings.dart' as device;
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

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
    final row = await _store.campaign(campaignId);
    if (row == null) {
      throw TurnStreamException('This campaign is not on this device.',
          requestId: trace.requestId, code: campaignNotFound);
    }
    return _readable(trace, () async {
      final npcId = row['primary_npc_id'];
      final state = npcId is String && npcId.isNotEmpty
          ? await _store.engineState.npcState(campaignId, npcId)
          : null;
      return Campaign.validate({
        'id': campaignId,
        'title': _title(row['title'], 'Untitled campaign'),
        'premise': _text(row['premise']),
        'user_character_id': row['user_character_id'],
        'primary_npc_id': npcId,
        if (state != null) 'primary_npc_state': state.json,
        'prompt_settings': enginePromptSettings(row['prompt_settings']),
      }, env);
    });
  }

  /// The prompt for the next turn of [campaign], after the turns
  /// [existing]: the engine's protected layers with [sx5Instructions], the
  /// campaign and its two characters, the active scene and beat, the
  /// earlier turns and [playerInput].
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
        final (scene, beat) = activeSceneAndBeat(
            await _store.engineState.latestOutline(campaign.id));
        final LoadedCampaignContext context;
        try {
          context = loadCampaignContext(
            campaign: campaign,
            user: await _character(campaign.userCharacterId),
            npc: await _character(campaign.primaryNpcId),
            sx5Instructions: sx5Instructions,
            scene: scene,
            beat: beat,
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

  /// What the player is told when [applied] proposals changed the NPC's
  /// state, as the backend words it, or null when none did.
  static String? outcomeSummary(int applied) =>
      applied > 0 ? 'Applied state updates: $applied' : null;

  Future<Character?> _character(String id) async {
    final row = await _store.character(id);
    if (row == null) return null;
    return Character.validate({
      'id': id,
      'name': _title(row['name'], 'Unnamed'),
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

/// [value] as a name the engine accepts: trimmed, at most 200 characters,
/// and [fallback] when it is empty.
String _title(Object? value, String fallback) {
  final text = jsonText(value);
  if (text.isEmpty) return fallback;
  return text.length <= 200 ? text : text.substring(0, 200);
}

/// A campaign's stored prompt settings as the engine's
/// `CampaignPromptSettings` JSON.
///
/// The player's text, content boundaries included, is passed on unchanged.
/// A model setting outside the engine's limits is left unset, so the turn
/// uses the default instead of failing.
Map<String, dynamic> enginePromptSettings(Object? stored) {
  final settings = device.CampaignPromptSettings.fromJson(jsonMap(stored));
  final model = settings.modelSettings;
  final name = model.model?.trim();
  final temperature = model.temperature;
  final tokens = model.maxOutputTokens;
  return {
    ...settings.toJson(),
    'model_settings': {
      'model': name == null || name.isEmpty || name.length > 200 ? null : name,
      'temperature': temperature != null &&
              temperature >= device.minTemperature &&
              temperature <= device.maxTemperature
          ? temperature
          : null,
      'max_output_tokens': tokens != null &&
              tokens >= device.minOutputTokens &&
              tokens <= device.maxOutputTokensLimit
          ? tokens
          : null,
    },
    'prompt_version': settings.promptVersion < 1 ? 1 : settings.promptVersion,
  };
}

/// The scene and beat a turn is played in: the first active beat of
/// [outline] in story order (acts, then their scenes, then their beats),
/// or else the first planned one, with the scene that holds it.
///
/// Neither when there is no outline, the player rejected it, or every beat
/// is finished.
(Scene?, Beat?) activeSceneAndBeat(OutlineDraft? outline) {
  if (outline == null || outline.reviewStatus == OutlineReviewStatus.rejected) {
    return (null, null);
  }
  final scenes = {for (final scene in outline.scenes) scene.id: scene};
  final beats = {for (final beat in outline.beats) beat.id: beat};
  final ordered = [
    for (final act in outline.acts)
      for (final sceneId in act.sceneIds)
        for (final beatId in scenes[sceneId]?.beatIds ?? const <String>[])
          if (beats[beatId] case final beat?) (scenes[sceneId]!, beat),
  ];
  for (final status in [BeatStatus.active, BeatStatus.planned]) {
    for (final (scene, beat) in ordered) {
      if (beat.status == status) return (scene, beat);
    }
  }
  return (null, null);
}
