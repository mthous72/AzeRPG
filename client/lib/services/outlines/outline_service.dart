import 'dart:convert';

import '../../engine/engine.dart';
import '../crash/turn_events.dart';
import '../campaigns/campaign_cards.dart';
import '../characters/card_greetings.dart';
import '../content_guard.dart' show sexualCampaignProblem;
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import '../inference_client.dart';
import '../json_coerce.dart';
import '../model_router.dart';
import '../provider_mode.dart';
import '../reasoning_forms.dart';
import '../settings/director_mode_store.dart';
import '../turns/campaign_opening.dart';

/// An outline could not be generated. [message] is safe to show the
/// player; [code] is the category for diagnostics.
class OutlineException implements Exception {
  const OutlineException(this.message, {required this.code, this.httpStatus});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The stored campaign is not in a form the engine can read.
  static const campaignInvalid = 'campaign_invalid';

  /// Direct mode has no OpenRouter client.
  static const directNotConfigured = 'direct_not_configured';

  /// The campaign has no outline with the version asked for.
  static const outlineNotFound = 'outline_not_found';

  /// What was asked for is not acceptable, such as an empty brief.
  static const requestInvalid = 'outline_request_invalid';

  /// The beat may not be changed in the way asked, such as moving a beat
  /// that is finished.
  static const editRefused = 'outline_edit_refused';

  final String message;
  final String code;

  /// OpenRouter's status, when one arrived.
  final int? httpStatus;

  @override
  String toString() => 'OutlineException($code): $message';
}

/// A campaign's outlines, as the review screen needs them.
class CampaignOutlines {
  const CampaignOutlines({
    this.latest,
    this.approvedVersion,
    this.places = const [],
  });

  /// The newest outline version, or null when the campaign has none.
  final OutlineDraft? latest;

  /// The version the campaign is played by, or null when the player has
  /// accepted none.
  final int? approvedVersion;

  /// Every place of the campaign that can be read, hidden ones included,
  /// so the screen can name each scene's place (#352). The screen decides
  /// which to show by director mode.
  final List<Location> places;
}

/// Generates a campaign's outlines on this device and keeps them in the
/// local database (ADR-009).
///
/// In direct mode a model writes the outline from the campaign and the
/// player's brief. In offline mode the engine's template outline is used:
/// it needs no network, and its text does not reflect the brief. A
/// relationship campaign (see [CampaignType]) is planned as the arc of a
/// relationship in both modes.
class OutlineService {
  OutlineService({
    required LocalDatabaseApi database,
    required this.mode,
    ChatClient? openRouter,
    TaskModels? models,
    this._logger = const DiagnosticLogger(),
    this.env = const EngineEnv(),
    this.explicitModeAllowed = explicitModeBuild,
  }) : _database = database,
       _models =
           models ??
           (openRouter == null ? null : SingleClientModels(openRouter)),
       _state = EngineStateStore(database),
       directorMode = DirectorModeStore(database);

  /// Each campaign's director mode: whether the review screen also shows
  /// the outline's director notes.
  final DirectorModeStore directorMode;

  /// Whether this build offers Explicit mode (#676); without it, a
  /// campaign with it on is outlined with the default limits.
  final bool explicitModeAllowed;

  /// Recorded as the reason a generated outline exists.
  static const generatedReason = 'Generated from campaign setup.';

  /// Recorded as the reason for an edit to a beat.
  static const beatEditedReason = 'Beat edited by the player.';

  /// Recorded as the reason for a change to a scene's place.
  static const scenePlaceChangedReason = 'Scene place changed by the player.';

  /// Recorded as the reasons for the changes to an outline's shape.
  static const beatSplitReason = 'Beat split by the player.';
  static const beatReplacedReason = 'Beat replaced by the player.';
  static const beatMovedReason = 'Beat moved by the player.';

  /// Recorded as the source of a review and of the beat it starts.
  static const reviewSource = 'review';

  final LocalDatabaseApi _database;

  /// Picks the outline's provider and model (#446).
  final TaskModels? _models;
  final DiagnosticLogger _logger;
  final EngineStateStore _state;

  /// Direct mode asks a model; offline mode uses the template.
  final ProviderMode mode;
  final EngineEnv env;

  /// The name of the provider that writes [campaignId]'s outline (#446),
  /// for the review page to name it (#541). Null in offline mode, and when
  /// the provider cannot be resolved: generating then says why.
  Future<String?> providerName(String campaignId) async {
    final models = _models;
    if (mode != ProviderMode.direct || models == null) return null;
    try {
      final task = await models.forCampaign(campaignId, ModelTask.outline);
      return task.client.provider.name;
    } catch (_) {
      return null;
    }
  }

  /// Generates an outline for [campaignId] from [parameters] (the fields
  /// of the engine's `OutlineParameters`: `mode`, `brief`, the three
  /// counts and `constraints`) and saves it as the campaign's next outline
  /// version, a draft for the player to review.
  ///
  /// Each scene is set at the place its provider names (#352): a stored
  /// place with that name or alias, or else a new place from play, hidden
  /// from the player until play reveals it. The new places are saved with
  /// the outline, in one transaction. A scene whose place cannot be used
  /// has none. In direct mode the model is told the campaign's places, so
  /// it can reuse them, and the campaign's characters, from their cards
  /// (#411).
  ///
  /// Throws an [OutlineException] and saves nothing when the campaign
  /// cannot be read, the parameters are not acceptable, the model cannot
  /// be reached, or its reply is not a usable outline
  /// (`outline_invalid_reply`): asking again can succeed.
  ///
  /// In direct mode the model writes the outline one act at a time
  /// (#412), each act with up to `outlineActOutputTokens` output tokens and
  /// the acts already written; [onProgress] is called before each act. A
  /// failure in any act saves nothing.
  ///
  /// Logs one `outline_generated` event (#408).
  Future<OutlineDraft> generate(
    String campaignId,
    Map<String, dynamic> parameters, {
    OutlineActProgress? onProgress,
  }) async {
    final watch = Stopwatch()..start();
    final fields = <String, Object?>{};
    try {
      final draft = await _generate(
        campaignId,
        parameters,
        fields,
        onProgress: onProgress,
      );
      _logGenerated(fields, watch, outcome: 'ok');
      return draft;
    } on OutlineException catch (error) {
      _logGenerated(
        fields,
        watch,
        outcome: 'error',
        category: error.code,
        httpStatus: error.httpStatus,
      );
      rethrow;
    } catch (_) {
      _logGenerated(
        fields,
        watch,
        outcome: 'error',
        category: 'client_unexpected',
      );
      rethrow;
    }
  }

  Future<OutlineDraft> _generate(
    String campaignId,
    Map<String, dynamic> parameters,
    Map<String, Object?> fields, {
    OutlineActProgress? onProgress,
  }) async {
    fields['provider_mode'] = mode.name;
    final campaign = await _campaign(campaignId);
    final OutlineRequest request;
    try {
      request = OutlineRequest.validate({
        ...parameters,
        'campaign_id': campaignId,
      }, env);
    } on EngineValueError {
      throw const OutlineException(
        'Check the outline brief and sizes, then try again.',
        code: OutlineException.requestInvalid,
      );
    }
    // The brief and what the outline is made from (#251).
    if (await sexualCampaignProblem(
              _database,
              campaignId,
              explicitModeAllowed: explicitModeAllowed,
            ) ??
            (!explicitModeAllowed &&
                    hasSexualizedContent(jsonEncode(parameters))
                ? sexualFillMessage
                : null)
        case final problem?) {
      throw OutlineException(problem, code: sexualContentCode);
    }
    fields['act_count'] = request.actCount;
    fields['scenes_per_act'] = request.scenesPerAct;
    fields['beats_per_scene'] = request.beatsPerScene;
    final models = _models;
    TaskModel? task;
    if (mode == ProviderMode.direct && models != null) {
      // Before anything is sent (#446).
      try {
        task = await models.forCampaign(campaignId, ModelTask.outline);
      } on InferenceException catch (error) {
        throw OutlineException(
          error.message,
          code: error.code,
          httpStatus: error.httpStatus,
        );
      }
      fields['model'] = _modelSettings(campaign, task).model;
    }
    final stored = await _readPlaces(campaignId);
    LocationMap? map;
    try {
      map = LocationMap(stored);
    } on LocationMapError {
      map = null;
    }
    final GeneratedOutline generated;
    // Who is being asked: the outline's model, or once it has refused, the
    // campaign's fallback for refusals.
    var asked = task;
    try {
      final row = await _database.get('campaigns', campaignId);
      final relationship = campaignTypeOf(row) == CampaignType.relationship;
      // An arc planned after a finished one starts where the two stand
      // now (#1156), not where the story began.
      final chapter =
          relationship &&
          !isGameMasterStory(row) &&
          await _arcIsFinished(campaignId);
      final start = chapter
          ? await _standing(campaign, row)
          : relationship
          ? campaignRelationshipStart(row)
          : RelationshipBand.uncertain;
      // An outline has no scene to be absent from, so any child in the
      // campaign keeps it from being Explicit.
      final ages = await CampaignCards(_database).ages(row);
      final contentLimits = limitsForAges(
        campaignContentLimits(row, explicitModeAllowed: explicitModeAllowed),
        ages,
        childInScene: ages.minors.isNotEmpty,
      );
      final limits = contentLimitsText(contentLimits);
      final cast = mode == ProviderMode.direct
          ? await _readCast(row)
          : const <OutlineCastCard>[];
      final story = mode == ProviderMode.direct
          ? await _readStory(campaign, row)
          : '';
      if (mode == ProviderMode.direct) fields['cast_cards'] = cast.length;
      void onAct(int act, int total) {
        fields['acts_written'] = act - 1;
        onProgress?.call(act, total);
      }

      final pair = relationship ? await _pairNames(row) : null;
      generated = await OutlineGenerator(
        _provider(
          campaign,
          task,
          relationship,
          start,
          limits,
          outlinePlacesText(map),
          outlineCastText(cast),
          story: story,
          pair: pair,
          chapter: chapter,
          onAct: onAct,
          // In Explicit mode a refusal in plain prose is read as one (#699).
          explicit: contentLimits?.explicitMode ?? false,
          onFallback: (other) {
            asked = other;
            fields['fallback'] = 'used';
            fields['model'] = _modelSettings(campaign, other).model;
          },
        ),
      ).generate(campaign, request);
      if (mode == ProviderMode.direct) {
        fields['acts_written'] = request.actCount;
      }
    } on OutlineReplyError catch (error) {
      fields['problem'] = error.problem;
      throw OutlineException(error.message, code: error.code);
    } on InferenceException catch (error) {
      // A free limit's message names the provider's limits (#448).
      final explained = await asked?.explain(error) ?? error;
      throw OutlineException(
        explained.message,
        code: error.code,
        httpStatus: error.httpStatus,
      );
    }
    fields['repairs'] = generated.repairs.isEmpty
        ? null
        : (generated.repairs.toList()..sort()).join(',');
    fields['places_named'] = generated.scenePlaces.length;
    final scenes = generated.draft.scenes;
    final placed = applyOutlinePlaces(
      [for (final scene in scenes) generated.scenePlaces[scene.id]],
      existing: stored,
      env: env,
    );
    final latest = await _state.latestOutline(campaignId);
    final changed = generated.draft.withChange(
      source: 'user',
      reason: generatedReason,
      changes: {
        'version': (latest?.version ?? 0) + 1,
        'previous_version': latest?.version,
        'change_history': const <Object?>[],
        'scenes': [
          for (final (i, scene) in scenes.indexed)
            {...scene.json, 'location_id': placed.placeIds[i]},
        ],
      },
      env: env,
    );
    // A copy alone does not check its changes.
    final draft = OutlineDraft.validate(changed.json, env);
    await _database.applyChanges(
      LocalChanges(
        rows: [
          EngineStateStore.outlineRow(draft),
          for (final place in placed.rows) LocationRows.of(campaignId, place),
        ],
      ),
    );
    return draft;
  }

  void _logGenerated(
    Map<String, Object?> fields,
    Stopwatch watch, {
    required String outcome,
    String? category,
    int? httpStatus,
  }) {
    _logger.event(outlineGeneratedEvent, {
      'outcome': outcome,
      'category': category,
      'http_status': httpStatus,
      'problem': fields['problem'],
      'provider_mode': fields['provider_mode'],
      'model': fields['model'],
      'fallback': fields['fallback'],
      'act_count': fields['act_count'],
      'scenes_per_act': fields['scenes_per_act'],
      'beats_per_scene': fields['beats_per_scene'],
      'acts_written': fields['acts_written'],
      'repairs': fields['repairs'],
      'places_named': fields['places_named'],
      'cast_cards': fields['cast_cards'],
      'duration_ms': watch.elapsedMilliseconds,
    }, level: outcome == 'ok' ? 'info' : 'warning');
  }

  /// The campaign's newest outline and the version it is played by.
  ///
  /// Throws an [OutlineException] with the code
  /// [OutlineException.campaignInvalid] when a stored outline cannot be
  /// read.
  Future<CampaignOutlines> load(String campaignId) async {
    final versions = await _versions(campaignId);
    int? approved;
    for (final outline in versions) {
      if (outline.reviewStatus == OutlineReviewStatus.accepted) {
        approved = outline.version;
      }
    }
    return CampaignOutlines(
      latest: versions.isEmpty ? null : versions.last,
      approvedVersion: approved,
      places: await _readPlaces(campaignId),
    );
  }

  /// Sets the place of scene [sceneId] in outline [version] of
  /// [campaignId] to [placeId], or to no place when null, and saves the
  /// same version with the change in its history (as [editBeat] does).
  ///
  /// Throws an [OutlineException]: [OutlineException.outlineNotFound] when
  /// the outline or scene is gone, or [OutlineException.requestInvalid]
  /// when [placeId] names no stored place.
  Future<OutlineDraft> setScenePlace(
    String campaignId,
    int version,
    String sceneId,
    String? placeId,
  ) async {
    final draft = await _version(campaignId, version);
    if (!draft.scenes.any((scene) => scene.id == sceneId)) {
      throw const OutlineException(
        _gone,
        code: OutlineException.outlineNotFound,
      );
    }
    if (placeId != null &&
        !(await _readPlaces(campaignId)).any((place) => place.id == placeId)) {
      throw const OutlineException(
        'That place is no longer on the map.',
        code: OutlineException.requestInvalid,
      );
    }
    final OutlineDraft changed;
    try {
      changed = OutlineDraft.validate(
        draft
            .withChange(
              source: 'user',
              reason: scenePlaceChangedReason,
              changes: {
                'scenes': [
                  for (final scene in draft.scenes)
                    scene.id == sceneId
                        ? {...scene.json, 'location_id': placeId}
                        : scene.json,
                ],
              },
              env: env,
            )
            .json,
        env,
      );
    } on EngineValueError {
      throw const OutlineException(
        'That place is no longer on the map.',
        code: OutlineException.requestInvalid,
      );
    }
    await _state.saveOutline(changed);
    return changed;
  }

  /// The campaign's places that can be read, or none when they cannot.
  Future<List<Location>> _readPlaces(String campaignId) async {
    try {
      return await _state.locations(campaignId);
    } on EngineValueError {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  /// Changes the title and player summary of beat [beatId] in outline
  /// [version] of [campaignId], and saves the outline with the edit in
  /// its change history. Nothing else about the beat changes.
  ///
  /// Throws an [OutlineException]: [OutlineException.outlineNotFound]
  /// when the outline or the beat is gone, or
  /// [OutlineException.requestInvalid] for a title that is empty or
  /// longer than 200 characters.
  Future<OutlineDraft> editBeat(
    String campaignId,
    int version,
    String beatId, {
    required String title,
    required String playerSummary,
  }) async {
    final draft = await _version(campaignId, version);
    if (!draft.beats.any((beat) => beat.id == beatId)) {
      throw const OutlineException(
        _gone,
        code: OutlineException.outlineNotFound,
      );
    }
    final OutlineDraft edited;
    try {
      edited = draft.withChange(
        source: 'user',
        reason: beatEditedReason,
        changes: {
          'beats': [
            for (final beat in draft.beats)
              beat.id == beatId
                  // Validated: a copy alone does not check its changes.
                  ? Beat.validate({
                      ...beat.json,
                      'title': title.trim(),
                      'player_summary': playerSummary.trim(),
                    }, env).json
                  : beat.json,
          ],
        },
        env: env,
      );
    } on EngineValueError {
      throw const OutlineException(
        'Give the beat a title of at most 200 characters.',
        code: OutlineException.requestInvalid,
      );
    }
    await _state.saveOutline(edited);
    return edited;
  }

  /// Splits part of beat [beatId] of outline [version] off into a new
  /// planned beat, [title] with [objective], that follows it in its scene.
  ///
  /// Like [replaceBeat] and [moveBeat], this saves the result as the
  /// campaign's next outline version and leaves [version] as it was. The
  /// new version has the review status of the one it was made from: made
  /// from the outline in play, it is the outline in play, and play goes on
  /// from the same beat.
  ///
  /// Throws an [OutlineException]: [OutlineException.outlineNotFound]
  /// when the outline or the beat is gone, [OutlineException.editRefused]
  /// when the beat is finished, or [OutlineException.requestInvalid] for
  /// text that is not acceptable.
  Future<OutlineDraft> splitBeat(
    String campaignId,
    int version,
    String beatId, {
    required String title,
    required String objective,
    String playerSummary = '',
  }) => _reshape(
    campaignId,
    version,
    beatId,
    (draft, next) => splitOutlineBeat(
      draft,
      beatId,
      title: title.trim(),
      objective: objective.trim(),
      playerSummary: playerSummary.trim(),
      version: next,
      source: 'user',
      reason: beatSplitReason,
      env: env,
    ),
  );

  /// Replaces beat [beatId] of outline [version] with a new beat, [title]
  /// with [objective], in the same place. The old beat is kept, marked as
  /// replaced. When it was the active beat, the new one is active.
  ///
  /// Saved and refused as [splitBeat] is.
  Future<OutlineDraft> replaceBeat(
    String campaignId,
    int version,
    String beatId, {
    required String title,
    required String objective,
    String playerSummary = '',
  }) => _reshape(
    campaignId,
    version,
    beatId,
    (draft, next) => replaceOutlineBeat(
      draft,
      beatId,
      title: title.trim(),
      objective: objective.trim(),
      playerSummary: playerSummary.trim(),
      version: next,
      source: 'user',
      reason: beatReplacedReason,
      env: env,
    ),
  );

  /// Moves the planned beat [beatId] of outline [version] one place in its
  /// scene: earlier when [earlier], or else later.
  ///
  /// Saved and refused as [splitBeat] is; a beat with no planned
  /// neighbour on that side is refused.
  Future<OutlineDraft> moveBeat(
    String campaignId,
    int version,
    String beatId, {
    required bool earlier,
  }) => _reshape(
    campaignId,
    version,
    beatId,
    (draft, next) => moveOutlineBeat(
      draft,
      beatId,
      earlier: earlier,
      version: next,
      source: 'user',
      reason: beatMovedReason,
      env: env,
    ),
  );

  /// Saves what [change] makes of outline [version] as the campaign's
  /// next version.
  Future<OutlineDraft> _reshape(
    String campaignId,
    int version,
    String beatId,
    OutlineDraft Function(OutlineDraft draft, int next) change,
  ) async {
    final versions = await _versions(campaignId);
    final draft = versions
        .where((stored) => stored.version == version)
        .firstOrNull;
    if (draft == null || !draft.beats.any((beat) => beat.id == beatId)) {
      throw const OutlineException(
        _gone,
        code: OutlineException.outlineNotFound,
      );
    }
    final OutlineDraft changed;
    try {
      changed = change(draft, versions.last.version + 1);
    } on ConflictError {
      throw const OutlineException(
        'This beat can no longer be changed that way.',
        code: OutlineException.editRefused,
      );
    } on EngineValueError {
      throw const OutlineException(
        'Give the new beat a title of at most 200 characters and an '
        'objective.',
        code: OutlineException.requestInvalid,
      );
    }
    await _state.saveOutline(changed);
    return changed;
  }

  /// Every outline version of [campaignId], oldest first.
  Future<List<OutlineDraft>> _versions(String campaignId) async {
    try {
      return await _state.outlines(campaignId);
    } on EngineValueError {
      throw const OutlineException(
        _unreadable,
        code: OutlineException.campaignInvalid,
      );
    } on TypeError {
      throw const OutlineException(
        _unreadable,
        code: OutlineException.campaignInvalid,
      );
    }
  }

  /// Outline [version] of [campaignId].
  Future<OutlineDraft> _version(String campaignId, int version) async {
    for (final stored in await _versions(campaignId)) {
      if (stored.version == version) return stored;
    }
    throw const OutlineException(_gone, code: OutlineException.outlineNotFound);
  }

  static const _gone = 'This outline is no longer available.';

  /// Records the player's review of outline [version] of [campaignId]
  /// and saves it: accepted when [accept], rejected otherwise, with
  /// [reason] in its change history.
  ///
  /// The latest accepted version is the outline the campaign is played
  /// by. Accepting an outline starts it: its first planned beat becomes
  /// the active beat, unless one already is. Rejecting an outline takes
  /// it out of play and leaves its beats as they are.
  ///
  /// Throws an [OutlineException]: [OutlineException.outlineNotFound],
  /// or [OutlineException.requestInvalid] for an empty reason.
  Future<OutlineDraft> review(
    String campaignId,
    int version, {
    required bool accept,
    required String reason,
  }) async {
    final draft = await _version(campaignId, version);
    final OutlineDraft reviewed;
    try {
      final started = accept
          ? startOutline(draft, source: reviewSource, reason: reason, env: env)
          : draft;
      reviewed = started.withChange(
        source: reviewSource,
        reason: reason,
        changes: {
          'review_status': accept
              ? OutlineReviewStatus.accepted
              : OutlineReviewStatus.rejected,
        },
        env: env,
      );
    } on EngineValueError {
      throw const OutlineException(
        'Give a reason for the review.',
        code: OutlineException.requestInvalid,
      );
    }
    await _state.saveOutline(reviewed);
    return reviewed;
  }

  Future<Campaign> _campaign(String campaignId) async {
    final Campaign? campaign;
    try {
      campaign = await loadEngineCampaign(_database, campaignId, env: env);
    } on EngineValueError {
      throw const OutlineException(
        _unreadable,
        code: OutlineException.campaignInvalid,
      );
    } on TypeError {
      throw const OutlineException(
        _unreadable,
        code: OutlineException.campaignInvalid,
      );
    }
    if (campaign == null) {
      throw const OutlineException(
        'This campaign is not on this device.',
        code: OutlineException.campaignNotFound,
      );
    }
    return campaign;
  }

  /// The cards of [campaign]'s characters for its outline prompt (#411):
  /// the player character, the primary NPC, then the other NPCs it lists
  /// (at most `maxCampaignNpcs`). Like `DeviceTurnEngine._cast`, an other
  /// NPC is skipped when it is the player character or primary NPC, is
  /// missing, is not an NPC, or has the name of an earlier other NPC or of
  /// the first two (without regard to case). A row that cannot be read is
  /// left out: extra data never fails the outline.
  /// The names of the two NPCs a game master relationship story follows
  /// (#783), or null for any other campaign or when a card cannot be read.
  Future<(String, String)?> _pairNames(Map<String, dynamic>? campaign) async {
    final partner = campaignRelationshipPartner(campaign);
    final primary = campaign?['primary_npc_id'];
    if (partner == null || primary is! String) return null;
    final cards = CampaignCards(_database);
    try {
      final first = (await cards.cardIn(campaign, primary))?['name'];
      final second = (await cards.cardIn(campaign, partner))?['name'];
      return first is String &&
              second is String &&
              first.trim().isNotEmpty &&
              second.trim().isNotEmpty
          ? (first.trim(), second.trim())
          : null;
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<List<OutlineCastCard>> _readCast(
    Map<String, dynamic>? campaign,
  ) async {
    final cards = CampaignCards(_database);
    final scenarioFrom = (await _scenarioCard(campaign))?['id'];
    Future<Map<String, dynamic>?> card(
      Object? id, {
      bool npcOnly = false,
    }) async {
      if (id is! String || id.isEmpty) return null;
      try {
        final row = await cards.cardIn(campaign, id);
        if (row == null) return null;
        if (npcOnly && row['role'] != CharacterRole.npc) return null;
        // The scenario the story part gives is not given twice (#1041).
        return outlineCardJson(
          id == scenarioFrom ? _withoutScenario(row) : row,
        );
      } on EngineValueError {
        return null;
      } on TypeError {
        return null;
      }
    }

    final cast = <OutlineCastCard>[];
    final names = <String>{MechanicalTarget.player, MechanicalTarget.npc};
    final playerId = campaign?['user_character_id'];
    final primaryId = campaign?['primary_npc_id'];
    for (final (id, role) in [
      (playerId, OutlineCastRole.player),
      (primaryId, OutlineCastRole.primaryNpc),
    ]) {
      final found = await card(id);
      if (found == null) continue;
      cast.add((castRole: role, card: found));
      names.add((found['name'] as String).trim().toLowerCase());
    }
    var others = 0;
    for (final id in additionalNpcIds(campaign)) {
      if (others >= maxCampaignNpcs) break;
      if (id == playerId || id == primaryId) continue;
      final found = await card(id, npcOnly: true);
      if (found == null ||
          !names.add((found['name'] as String).trim().toLowerCase())) {
        continue;
      }
      cast.add((castRole: OutlineCastRole.otherNpc, card: found));
      others++;
    }
    return cast;
  }

  /// The card [id] as [campaign] has it, or null when there is none or it
  /// cannot be read.
  Future<Map<String, dynamic>?> _card(
    Map<String, dynamic>? campaign,
    Object? id,
  ) async {
    if (id is! String || id.isEmpty) return null;
    try {
      return await CampaignCards(_database).cardIn(campaign, id);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// The card whose scenario the outline is told: the primary NPC's, else
  /// the player character's. Null when neither has one.
  Future<Map<String, dynamic>?> _scenarioCard(
    Map<String, dynamic>? campaign,
  ) async {
    for (final key in ['primary_npc_id', 'user_character_id']) {
      final row = await _card(campaign, campaign?[key]);
      if (row != null && cardScenario(row).isNotEmpty) return row;
    }
    return null;
  }

  static Map<String, dynamic> _withoutScenario(Map<String, dynamic> row) {
    final extensions = {...jsonMap(row['extensions'])}..remove('scenario');
    if (extensions['unmapped_fields'] case final Map unmapped) {
      extensions['unmapped_fields'] = {...unmapped}..remove('scenario');
    }
    return {...row, 'extensions': extensions};
  }

  /// Whether the outline [campaignId] is played by has no beat left.
  Future<bool> _arcIsFinished(String campaignId) async {
    try {
      final outline = await _state.approvedOutline(campaignId);
      return outline != null &&
          outline.beats.isNotEmpty &&
          outlinePosition(outline) == null;
    } on EngineValueError {
      return false;
    }
  }

  /// The band the primary NPC's relationship with the player is in now.
  Future<String> _standing(Campaign campaign, Map<String, dynamic>? row) async {
    final user = await _card(row, row?['user_character_id']);
    return RelationshipBand.of(
      playerScore(
        campaign.primaryNpcState?.relationships,
        jsonText(user?['name']),
      ),
    );
  }

  /// Where the story of [campaign] (stored as [row]) starts and is now, as
  /// `outlineStoryText` (#1041): its story tone and world rules, a card's
  /// scenario, the opening (as narrated once the story has started, else the
  /// card greeting it will open with) and the play since.
  Future<String> _readStory(
    Campaign campaign,
    Map<String, dynamic>? row,
  ) async {
    final user = await _card(row, row?['user_character_id']);
    final npc = await _card(row, row?['primary_npc_id']);
    final gameMaster = campaign.isGameMaster;
    var userName = jsonText(user?['name']).trim();
    // A game master story has no player: `{{user}}` is another NPC.
    for (final id in additionalNpcIds(row)) {
      if (userName.isNotEmpty) break;
      userName = jsonText((await _card(row, id))?['name']).trim();
    }
    if (userName.isEmpty) userName = 'someone';
    final npcName = npc == null ? null : jsonText(npc['name']).trim();

    final source = await _scenarioCard(row);
    final scenario = source == null
        ? ''
        : fillGreetingMacros(
            cardScenario(source),
            fromUser: source['id'] == row?['user_character_id'],
            userName: userName,
            npcName: npcName,
          );

    int sequence(Map<String, dynamic> turn) =>
        turn['sequence'] is num ? (turn['sequence'] as num).toInt() : 0;
    final turns = [...await _database.listCampaignItems('turns', campaign.id)]
      ..sort((a, b) => sequence(a).compareTo(sequence(b)));

    var opening = '';
    // Before the story starts: a premise the game master wrote opens it, and
    // a greeting only when one was chosen (#781).
    if (turns.isEmpty &&
        (!gameMaster ||
            (campaign.premise.trim().isEmpty &&
                campaignOpeningGreeting(row) != null))) {
      final greeting = openingCardGreeting(
        user: user,
        npc: npc,
        chosen: campaignOpeningGreeting(row),
        chosenFromUser: campaignOpeningUserGreeting(row),
      );
      if (greeting != null) {
        opening = fillGreetingMacros(
          greeting.text,
          fromUser: greeting.fromUser,
          userName: userName,
          npcName: npcName,
        );
      }
    }
    final ids = <String>[];
    final played = <({String input, String narration})>[];
    for (final turn in turns) {
      final narration = stripSpeakerTags(jsonText(turn['narration']));
      final input = jsonText(turn['player_input']);
      if (input.trim().isNotEmpty) {
        ids.add(jsonText(turn['id']));
        played.add((input: input, narration: narration));
      } else if (turn[openingKey] is String) {
        opening = narration;
      }
    }

    // A summary whose last turn is gone is not used.
    final summary = await _state.storySummary(campaign.id);
    final through = summary == null ? -1 : ids.indexOf(summary.throughTurnId);
    return outlineStoryText(
      storyTone: campaign.promptSettings.storyTone,
      worldRules: campaign.promptSettings.worldRules,
      scenario: scenario,
      opening: opening,
      soFar: outlineSoFarText(
        summary: summary != null && through >= 0 ? summary.summary : '',
        // The turns the summary covers are not given again.
        turns: played.sublist(through + 1),
        gameMaster: gameMaster,
      ),
    );
  }

  static const _unreadable = "This campaign's saved data could not be read.";

  /// [contentLimits] (see `contentLimitsText`) goes in the outline
  /// prompt's safety part, [places] (see `outlinePlacesText`) before it,
  /// and [cast] (see `outlineCastText`) after the places. Only a model is
  /// told them. In direct mode [onAct] is called before each act is asked
  /// for (#412).
  /// The model settings [task] uses for [campaign]'s outline: the task's
  /// own model, or the campaign's, with the campaign's temperature.
  static ModelOverrides _modelSettings(Campaign campaign, TaskModel task) {
    final client = task.client;
    final settings = effectiveModelSettings(
      campaign,
      defaults: ModelOverrides(
        model: task.defaultModel,
        temperature: client.temperature,
        maxOutputTokens: client.maxOutputTokens,
      ),
    );
    return ModelOverrides(
      model: task.model ?? settings.model,
      temperature: settings.temperature,
      maxOutputTokens: settings.maxOutputTokens,
    );
  }

  /// The campaign's fallback for refusals (#699), which an outline uses as a
  /// turn does. [TurnBackup.none] when it cannot be read.
  Future<TurnBackup> _refusalFallback(String campaignId) async {
    try {
      return await _models?.nsfwFallbackFor(campaignId) ?? TurnBackup.none;
    } catch (_) {
      return TurnBackup.none;
    }
  }

  OutlineProvider _provider(
    Campaign campaign,
    TaskModel? task,
    bool relationship,
    String start,
    String contentLimits,
    String places,
    String cast, {
    String story = '',
    (String, String)? pair,
    bool chapter = false,
    OutlineActProgress? onAct,
    bool explicit = false,
    void Function(TaskModel fallback)? onFallback,
  }) {
    if (mode != ProviderMode.direct) {
      return relationship
          ? RelationshipOutlineProvider(
              env: env,
              start: start,
              pair: pair,
              chapter: chapter,
            )
          : DeterministicOutlineProvider(env: env);
    }
    if (task == null) {
      throw const OutlineException(
        'Direct mode is not configured',
        code: OutlineException.directNotConfigured,
      );
    }
    // Once the outline's model has refused, the rest is asked of the
    // fallback, so it is not asked again for every act.
    var route = task;
    var switched = false;
    String system([String naming = '']) => outlineSystemPrompt(
      campaign,
      relationship: relationship,
      relationshipStart: start,
      relationshipPair: pair,
      chapter: chapter,
      contentLimits: contentLimits,
      places: places,
      cast: cast,
      story: story,
      naming: naming,
    );
    // One for the whole outline, so its acts give a person the same name
    // (#1442).
    StockNameSwapper? names;
    Future<String> ask(String prompt, OutlineRequest one) async {
      final client = route.client;
      final settings = _modelSettings(campaign, route);
      // Each act of an outline gets `outlineActOutputTokens` (#412),
      // whatever the campaign's limit for a turn.
      // Streamed, so a long reply is held to the idle timeout, not to the
      // timeout of one whole request, and a cut-off reply is reported.
      final reply = StringBuffer();
      // A model left to reason can spend the whole output limit before it
      // writes the outline, so reasoning is kept light except for Claude.
      await for (final chunk in client.streamStructured(
        schema: outlineReplySchema(one, directed: relationship && pair == null),
        lightReasoning: !outlineKeepsReasoning(settings.model),
        messages: [
          {
            'role': 'system',
            'content': system(
              stockNameRule(inUse: stockNamesIn([system(), prompt])),
            ),
          },
          {'role': 'user', 'content': prompt},
        ],
        model: settings.model,
        temperature: settings.temperature,
        maxOutputTokens: outlineActOutputTokens,
      )) {
        reply.write(chunk);
      }
      return reply.toString();
    }

    return ModelOutlineProvider(
      (prompt, one) async {
        names ??= StockNameSwapper([system(), prompt]);
        while (true) {
          InferenceException refusal;
          try {
            final reply = await ask(prompt, one);
            if (!explicit || !looksLikeRefusal(reply)) return reply;
            refusal = InferenceException(
              'The model declined to write this outline.',
              code: ChatClient.refusedCode,
            );
          } on InferenceException catch (error) {
            if (error.code != ChatClient.refusedCode) rethrow;
            refusal = error;
          }
          final name = route.client.provider.name;
          OutlineException declined(String message) => OutlineException(
            message,
            code: ChatClient.refusedCode,
            httpStatus: refusal.httpStatus,
          );
          if (switched) {
            throw declined(
              '$name declined this outline too. Choose another model in the '
              "campaign's settings.",
            );
          }
          final fallback = await _refusalFallback(campaign.id);
          final next = fallback.task;
          if (fallback.state == BackupState.notReady) {
            throw declined(
              '$name declined this outline. The fallback for refusals, '
              '${fallback.providerName ?? fallback.providerId}, cannot play '
              'now (no key saved, or not on this device), so it was not '
              'tried.',
            );
          }
          // A fallback that is the model just asked is no other choice.
          if (fallback.state != BackupState.ready ||
              next == null ||
              (next.client.provider.id == route.client.provider.id &&
                  _modelSettings(campaign, next).model ==
                      _modelSettings(campaign, route).model)) {
            throw declined(
              '$name declined this outline. Choose another model, or a '
              "fallback for refusals, in the campaign's settings.",
            );
          }
          route = next;
          switched = true;
          onFallback?.call(next);
        }
      },
      env: env,
      onAct: onAct,
      clean: (reply) => names?.clean(reply) ?? reply,
    );
  }
}
