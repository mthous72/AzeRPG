import '../../engine/engine.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import '../openrouter_client.dart';
import '../provider_mode.dart';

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

  final String message;
  final String code;

  /// OpenRouter's status, when one arrived.
  final int? httpStatus;

  @override
  String toString() => 'OutlineException($code): $message';
}

/// A campaign's outlines, as the review screen needs them.
class CampaignOutlines {
  const CampaignOutlines({this.latest, this.approvedVersion});

  /// The newest outline version, or null when the campaign has none.
  final OutlineDraft? latest;

  /// The version the campaign is played by, or null when the player has
  /// accepted none.
  final int? approvedVersion;
}

/// Generates a campaign's outlines on this device and keeps them in the
/// local database (ADR-009).
///
/// In direct mode a model writes the outline from the campaign and the
/// player's brief. In offline mode the engine's template outline is used:
/// it needs no network, and its text does not reflect the brief.
class OutlineService {
  OutlineService({
    required LocalDatabaseApi database,
    required this.mode,
    OpenRouterClient? openRouter,
    this.env = const EngineEnv(),
  })  : _database = database,
        _openRouter = openRouter,
        _state = EngineStateStore(database);

  /// Recorded as the reason a generated outline exists.
  static const generatedReason = 'Generated from campaign setup.';

  /// Recorded as the reason for an edit to a beat.
  static const beatEditedReason = 'Beat edited by the player.';

  /// Recorded as the source of a review and of the beat it starts.
  static const reviewSource = 'review';

  final LocalDatabaseApi _database;
  final OpenRouterClient? _openRouter;
  final EngineStateStore _state;

  /// Direct mode asks a model; offline mode uses the template.
  final ProviderMode mode;
  final EngineEnv env;

  /// Generates an outline for [campaignId] from [parameters] (the fields
  /// of the engine's `OutlineParameters`: `mode`, `brief`, the three
  /// counts and `constraints`) and saves it as the campaign's next outline
  /// version, a draft for the player to review.
  ///
  /// Throws an [OutlineException] and saves nothing when the campaign
  /// cannot be read, the parameters are not acceptable, the model cannot
  /// be reached, or its reply is not a usable outline
  /// (`outline_invalid_reply`): asking again can succeed.
  Future<OutlineDraft> generate(
      String campaignId, Map<String, dynamic> parameters) async {
    final campaign = await _campaign(campaignId);
    final OutlineRequest request;
    try {
      request = OutlineRequest.validate(
          {...parameters, 'campaign_id': campaignId}, env);
    } on EngineValueError {
      throw const OutlineException(
          'Check the outline brief and sizes, then try again.',
          code: OutlineException.requestInvalid);
    }
    final OutlineDraft generated;
    try {
      generated = await OutlineGenerator(_provider(campaign))
          .generate(campaign, request);
    } on OutlineReplyError catch (error) {
      throw OutlineException(error.message, code: error.code);
    } on OpenRouterException catch (error) {
      throw OutlineException(error.message,
          code: error.code, httpStatus: error.httpStatus);
    }
    final latest = await _state.latestOutline(campaignId);
    final draft = generated.withChange(
      source: 'user',
      reason: generatedReason,
      changes: {
        'version': (latest?.version ?? 0) + 1,
        'previous_version': latest?.version,
        'change_history': const <Object?>[],
      },
      env: env,
    );
    await _state.saveOutline(draft);
    return draft;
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
    );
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
      throw const OutlineException(_gone,
          code: OutlineException.outlineNotFound);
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
                    }, env)
                      .json
                  : beat.json,
          ],
        },
        env: env,
      );
    } on EngineValueError {
      throw const OutlineException(
          'Give the beat a title of at most 200 characters.',
          code: OutlineException.requestInvalid);
    }
    await _state.saveOutline(edited);
    return edited;
  }

  /// Every outline version of [campaignId], oldest first.
  Future<List<OutlineDraft>> _versions(String campaignId) async {
    try {
      return await _state.outlines(campaignId);
    } on EngineValueError {
      throw const OutlineException(_unreadable,
          code: OutlineException.campaignInvalid);
    } on TypeError {
      throw const OutlineException(_unreadable,
          code: OutlineException.campaignInvalid);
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
      throw const OutlineException('Give a reason for the review.',
          code: OutlineException.requestInvalid);
    }
    await _state.saveOutline(reviewed);
    return reviewed;
  }

  Future<Campaign> _campaign(String campaignId) async {
    final Campaign? campaign;
    try {
      campaign = await loadEngineCampaign(_database, campaignId, env: env);
    } on EngineValueError {
      throw const OutlineException(_unreadable,
          code: OutlineException.campaignInvalid);
    } on TypeError {
      throw const OutlineException(_unreadable,
          code: OutlineException.campaignInvalid);
    }
    if (campaign == null) {
      throw const OutlineException('This campaign is not on this device.',
          code: OutlineException.campaignNotFound);
    }
    return campaign;
  }

  static const _unreadable = "This campaign's saved data could not be read.";

  OutlineProvider _provider(Campaign campaign) {
    if (mode != ProviderMode.direct) {
      return DeterministicOutlineProvider(env: env);
    }
    final openRouter = _openRouter;
    if (openRouter == null) {
      throw const OutlineException('Direct mode is not configured',
          code: OutlineException.directNotConfigured);
    }
    final settings = effectiveModelSettings(
      campaign,
      defaults: ModelOverrides(
        model: openRouter.model,
        temperature: openRouter.temperature,
        maxOutputTokens: openRouter.maxOutputTokens,
      ),
    );
    return ModelOutlineProvider((prompt, request) async {
      // An outline is far longer than a turn, so it gets the room its size
      // needs even when the campaign's limit for a turn is lower.
      final needed = outlineOutputTokens(request);
      // Streamed, so a long reply is held to the idle timeout, not to the
      // timeout of one whole request, and a cut-off reply is reported.
      final reply = StringBuffer();
      await for (final chunk in openRouter.streamChat(
        messages: [
          {'role': 'system', 'content': outlineSystemPrompt(campaign)},
          {'role': 'user', 'content': prompt},
        ],
        model: settings.model,
        temperature: settings.temperature,
        maxOutputTokens: settings.maxOutputTokens > needed
            ? settings.maxOutputTokens
            : needed,
      )) {
        reply.write(chunk);
      }
      return reply.toString();
    }, env: env);
  }
}
