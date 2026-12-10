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
  /// What the player is told when a turn finished [finished] and play
  /// moved to [next], or to the end of the outline when [next] is null.
  static String beatSummary(Beat finished, OutlinePosition? next) {
    final what = switch (finished.status) {
      BeatStatus.completed => 'Beat completed',
      BeatStatus.skipped => 'Beat skipped',
      _ => 'Beat no longer possible',
    };
    final then =
        next == null ? 'The outline is finished.' : 'Next: ${next.beat.title}';
    return '$what: ${finished.title}. $then';
  }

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
  /// with no approved outline has none. When a beat is active the prompt
  /// also asks the model to say when the beat is finished, and the result
  /// names that beat: pass it to [save].
  ///
  /// A model setting the campaign leaves unset uses [defaults]. Throws a
  /// [TurnStreamException]: `context_character_missing` when a character is
  /// gone, [campaignInvalid] when stored data cannot be read.
  Future<DeviceTurnPrompt> prompt({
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
            beatProgress: true,
            env: env,
          );
        } on TurnContextError catch (error) {
          throw TurnStreamException(error.message,
              requestId: trace.requestId, code: error.code);
        }
        final prompt = context.turnPrompt(
          playerInput,
          model: effectiveModelSettings(campaign, defaults: defaults),
          history: TurnHistory.fromTurns(campaign, _history(campaign, existing),
              env: env),
        );
        final beat = position?.beat;
        return DeviceTurnPrompt(prompt.messages, prompt.model,
            beatId: beat?.status == BeatStatus.active ? beat?.id : null);
      });

  /// Saves the turn [id] of [campaign] from the model's whole reply, [raw],
  /// of which the player saw [shown]. The reply's NPC state proposals are
  /// validated and applied, and the new state is saved in the turn's own
  /// transaction.
  ///
  /// [beatId] is the active beat the turn's prompt named
  /// ([DeviceTurnPrompt.beatId]). A proposal to finish it moves the
  /// approved outline on (see `advanceOutline`), saved in the same
  /// transaction. A beat proposal that may not be applied is left out and
  /// the turn is still saved: the story the player read stands either way.
  ///
  /// Throws a [TurnStreamException] and saves nothing when the reply cannot
  /// be read (`model_invalid_output`), an NPC proposal may not be applied
  /// (`model_invalid_update`) or the turn is not acceptable ([turnInvalid]).
  Future<SavedTurn> save({
    required Campaign campaign,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String raw,
    required String shown,
    required TurnTrace trace,
    String? beatId,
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
    final npcIds = turn.appliedUpdateIds;
    final advance = await _advance(turn, beatId);
    final appliedIds = [
      ...npcIds,
      if (advance?.appliedId case final id?) id,
    ];
    final engineRows = <LocalRow>[
      if (npcIds.isNotEmpty)
        EngineStateStore.npcStateRow(
            campaign.id, applied.campaign.primaryNpcState!),
      if (advance != null && advance.changed)
        EngineStateStore.outlineRow(advance.outline),
      if (await _journalRow(turn, advance) case final entry?) entry,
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
    trace.beatAdvanced = advance?.changed ?? false;
    trace.beatProposalsRejected = advance?.rejected.length ?? 0;
    return SavedTurn(
      stateUpdates: npcIds.length,
      finishedBeat: advance?.finished,
      next: advance?.next,
      rejectedBeatProposals: [
        for (final rejected in advance?.rejected ?? const []) rejected.problem,
      ],
    );
  }

  /// The row of [turn]'s journal entry, which names the act, scene and
  /// beat the campaign was at when the turn was played. The outline is not
  /// saved until the turn is, so the stored one is still that place.
  ///
  /// The journal is extra: an outline that cannot be read gives an entry
  /// with no place, and an entry that cannot be made gives no row, so the
  /// turn is saved either way.
  Future<LocalRow?> _journalRow(Turn turn, OutlineAdvance? advance) async {
    OutlinePosition? position;
    try {
      position = outlinePosition(
          await _store.engineState.approvedOutline(turn.campaignId));
    } on EngineValueError {
      position = null;
    } on TypeError {
      position = null;
    }
    try {
      return EngineStateStore.journalEntryRow(turnJournalEntry(turn,
          position: position,
          beatFinished: advance?.changed ?? false,
          env: env));
    } on EngineValueError {
      return null;
    }
  }

  /// What [turn]'s beat proposals do to the approved outline, or null when
  /// it has none or there is no outline to move.
  Future<OutlineAdvance?> _advance(Turn turn, String? beatId) async {
    if (!turn.proposedUpdates
        .any((proposal) => proposal.type == beatTransitionProposal)) {
      return null;
    }
    final OutlineDraft? outline;
    try {
      outline = await _store.engineState.approvedOutline(turn.campaignId);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
    if (outline == null) return null;
    return advanceOutline(outline, turn, offeredBeatId: beatId, env: env);
  }

  /// Where [campaignId] is in its approved outline, as the player is shown
  /// it, or null when it has no approved outline, every beat is finished,
  /// or the stored outline cannot be read. It carries a pacing suggestion
  /// when the scene has stalled (see `stalledSuggestion`).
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
      pacing: await _pacing(campaignId, position),
    );
  }

  /// The suggestion for a stalled scene, or null. Like the scene itself
  /// it is extra: when it cannot be worked out there is none.
  Future<PacingPrompt?> _pacing(
      String campaignId, OutlinePosition position) async {
    try {
      final suggestion = stalledSuggestion(
        position,
        [
          for (final turn in await _store.listTurns(campaignId))
            turn['created_at'],
        ],
        env: env,
      );
      if (suggestion == null) return null;
      return PacingPrompt(
          beatId: position.beat.id, message: suggestion.message);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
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

/// A turn's prompt, and the active beat it asked the model about.
class DeviceTurnPrompt extends TurnPrompt {
  const DeviceTurnPrompt(super.messages, super.model, {this.beatId});

  /// The beat the prompt named as active and asked the model to say is
  /// finished, or null when the campaign has no active beat.
  final String? beatId;
}

/// What saving a turn changed.
class SavedTurn {
  const SavedTurn({
    this.stateUpdates = 0,
    this.finishedBeat,
    this.next,
    this.rejectedBeatProposals = const [],
  });

  /// How many proposals changed the NPC's state.
  final int stateUpdates;

  /// The beat the turn finished, in its new status, or null.
  final Beat? finishedBeat;

  /// Where play goes after [finishedBeat], or null at the outline's end.
  final OutlinePosition? next;

  /// Why each beat proposal that was left out was refused.
  final List<String> rejectedBeatProposals;

  /// What the player is told the turn changed.
  List<String> get summaries => [
        if (DeviceTurnEngine.outcomeSummary(stateUpdates) case final summary?)
          summary,
        if (finishedBeat case final beat?)
          DeviceTurnEngine.beatSummary(beat, next),
      ];
}
