import 'dart:convert';

import '../../engine/engine.dart';
import '../campaign_prompt_settings.dart' as device show CampaignPromptSettings;
import '../ids.dart';
import '../json_coerce.dart';
import '../local_recap.dart';
import '../inference_client.dart';
import '../model_router.dart';
import '../sx5/sx5_loader.dart';
import 'campaign_opening.dart';
import 'device_turn_engine.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

/// Turns streamed straight from the campaign's provider with that
/// provider's key (#446; OpenRouter for campaigns saved before), run through
/// the engine on this device and kept in the local database.
///
/// The prompt is the engine's: its protected layers, the SX-5 framework,
/// the campaign and the active scene and beat. The model replies with
/// narration and NPC state proposals; only the narration is streamed to the
/// player, and the proposals are validated and applied with the turn. A
/// failed, cut-off or unreadable reply saves nothing. When SX-5 cannot be
/// loaded the turn fails and nothing is sent.
///
/// With [narrativeChecks], a short request first asks the model whether
/// the action needs a check. The engine rolls it, the player is shown the
/// roll before the narration, and the narration is told to follow it.
///
/// A campaign's opening turn is the primary NPC card's greeting, with no
/// model call, or else written by the model from the campaign's prompt with
/// the instruction to open the campaign in place of a player action. An
/// opening asks for no check.
///
/// Each request reports what OpenRouter says it used as a [TurnUsage],
/// as soon as the request ends, even when the turn then fails: it was paid
/// for either way.
///
/// When the campaign's provider reports a free limit (#448) before any
/// narration has arrived, the turn switches once to the campaign's backup,
/// if it names one that can play, and sends the failed request again
/// there. A limit after narration began, a second limit, or a backup that
/// cannot play fails the turn with the limit's message. The turn's
/// [TurnTrace] records the limit and the switch.
class DirectTurnProvider implements TurnProvider {
  /// [models] picks each campaign's provider and model (#446). Without it,
  /// every campaign plays through [openRouter], as before #446.
  DirectTurnProvider({
    LocalTurnStore? store,
    InferenceClient? openRouter,
    TaskModels? models,
    Sx5Loader? sx5,
    this.narrativeChecks = false,
  })  : _store = store,
        _models = models ??
            (openRouter == null ? null : SingleClientModels(openRouter)),
        _sx5 = sx5 ?? Sx5Loader();

  final LocalTurnStore? _store;
  final TaskModels? _models;
  final Sx5Loader _sx5;

  /// Whether each turn asks the model if the action needs a check.
  final bool narrativeChecks;

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
  }) async* {
    final store = _store;
    if (store == null) {
      throw TurnStreamException('Local storage is not available',
          requestId: trace.requestId, code: 'storage_unavailable');
    }
    final existing = await store.listTurns(campaignId);
    // A retry of a turn that already finished replays it instead of
    // generating (and paying for) a second reply.
    if (store.replay(trace, existing, turnId) case final saved?) {
      yield saved;
      return;
    }
    // A campaign that has begun gets no second opening.
    if (opening && existing.isNotEmpty) return;
    final engine = DeviceTurnEngine(store);
    final id = turnId ?? newRequestId();
    Campaign? openingCampaign;
    OpeningContext? openingParts;
    if (opening) {
      openingCampaign = await engine.loadCampaign(campaignId, trace);
      // A card's greeting is rewritten by the model in the story's voice,
      // not shown as written (#477).
      openingParts = await engine.openingContext(openingCampaign, trace);
    }
    final models = _models;
    if (models == null) {
      throw TurnStreamException('Direct mode is not configured',
          requestId: trace.requestId, code: 'direct_not_configured');
    }
    // Before anything is sent: a provider that cannot be used fails the
    // turn here, never part-way through it (#446).
    final TaskModel task;
    try {
      task = await models.forCampaign(campaignId, ModelTask.turns);
    } on InferenceException catch (error) {
      throw TurnStreamException(error.message,
          requestId: trace.requestId, code: error.code);
    }
    final route = _Route(task);
    trace.provider = route.client.provider.id;
    final client = task.client;
    final campaign =
        openingCampaign ?? await engine.loadCampaign(campaignId, trace);
    final Sx5Framework sx5;
    try {
      sx5 = await _sx5.load();
    } on Sx5Exception catch (error) {
      throw TurnStreamException(error.message,
          requestId: trace.requestId, code: Sx5Exception.code);
    }
    final defaults = ModelOverrides(
      model: task.defaultModel,
      temperature: client.temperature,
      maxOutputTokens: client.maxOutputTokens,
    );
    // What each request used, reported when it ends.
    final usage = <TurnUsage>[];
    void Function(InferenceUsage) recordUsage(String model) =>
        (reported) => usage.add(TurnUsage(
              model: model,
              promptTokens: reported.promptTokens,
              completionTokens: reported.completionTokens,
              cost: reported.cost,
            ));
    List<TurnUsage> takeUsage() {
      final taken = List.of(usage);
      usage.clear();
      return taken;
    }

    // A model that reasons first is asked to reason as little as it can,
    // unless the campaign lets it (#481).
    final lightReasoning = !device.CampaignPromptSettings.fromJson(
            jsonMap((await store.campaign(campaignId))?['prompt_settings']))
        .modelSettings
        .reasoning;
    TurnCheck? check;
    if (narrativeChecks && !opening) {
      // Asked again at most once, on the backup (see [_switchOrFail]).
      while (true) {
        try {
          check = await engine.decideCheck(
            campaign: campaign,
            existing: existing,
            playerInput: playerInput,
            turnId: id,
            defaults: defaults,
            trace: trace,
            complete: (messages, model) => route.client.streamChat(
              messages: [for (final message in messages) message.toJson()],
              model: route.model ?? model.model,
              temperature: model.temperature,
              maxOutputTokens: model.maxOutputTokens,
              onUsage: recordUsage(route.model ?? model.model),
              lightReasoning: lightReasoning,
            ).join(),
          );
          trace.model = route.model ?? trace.model;
          break;
        } on InferenceException catch (error) {
          for (final used in takeUsage()) {
            yield used;
          }
          final failure = await _switchOrFail(error,
              route: route,
              models: models,
              campaignId: campaignId,
              trace: trace,
              narrationStarted: false);
          if (failure != null) throw failure;
          yield TurnEvent.stateOutcome(route.notice);
        }
      }
      for (final used in takeUsage()) {
        yield used;
      }
      // Shown before the narration that follows from it.
      if (check != null) yield TurnEvent.stateOutcome(check.summary);
    }
    final prompt = await engine.prompt(
      campaign: campaign,
      existing: existing,
      playerInput: playerInput,
      sx5Instructions: sx5.instructions,
      defaults: defaults,
      trace: trace,
      check: check?.result,
      opening: opening,
      openingGreeting: openingParts,
    );
    trace.model = route.model ?? trace.model;
    final raw = StringBuffer();
    // Hides a short lead-in before the reply's JSON (#407).
    final narration = TurnReplyStream();
    // Sent again at most once, on the backup, and only while nothing has
    // arrived, so no narration is shown twice (see [_switchOrFail]).
    while (true) {
      try {
        await for (final chunk in route.client.streamChat(
          messages: [for (final message in prompt.messages) message.toJson()],
          model: route.model ?? prompt.model?.model,
          temperature: prompt.model?.temperature,
          maxOutputTokens: prompt.model?.maxOutputTokens,
          onUsage: recordUsage(
              route.model ?? prompt.model?.model ?? task.defaultModel),
          lightReasoning: lightReasoning,
        )) {
          raw.write(chunk);
          final text = narration.feed(chunk);
          if (text.isNotEmpty) yield TurnEvent.narration(text);
        }
        break;
      } on InferenceException catch (error) {
        for (final used in takeUsage()) {
          yield used;
        }
        // Cut off at the output limit after the story began: keep the
        // story, and leave out the state updates that did not arrive whole
        // (#481). Cut off before any story, the turn fails as before.
        if (error.code == InferenceClient.truncatedCode) {
          final rest = narration.finish();
          if (rest.isNotEmpty) yield TurnEvent.narration(rest);
          if (narration.emitted.trim().isNotEmpty) {
            trace.cutOff = true;
            break;
          }
        }
        final failure = await _switchOrFail(error,
            route: route,
            models: models,
            campaignId: campaignId,
            trace: trace,
            narrationStarted: raw.isNotEmpty);
        if (failure != null) throw failure;
        trace.model = route.model;
        yield TurnEvent.stateOutcome(route.notice);
      }
    }
    for (final used in takeUsage()) {
      yield used;
    }
    if (raw.isEmpty) {
      throw TurnStreamException(
          '${route.client.provider.name} returned no narration',
          requestId: trace.requestId,
          code: 'provider_empty_stream');
    }
    // A short reply is held back until its format is known.
    final rest = narration.finish();
    if (rest.isNotEmpty) yield TurnEvent.narration(rest);
    final saved = await engine.save(
      campaign: campaign,
      existing: existing,
      id: id,
      playerInput: playerInput,
      // As JSON, so the cut-off reply's narration is read as it was shown.
      raw: trace.cutOff
          ? jsonEncode({'narration': narration.emitted, 'proposals': []})
          : raw.toString(),
      shown: narration.emitted,
      trace: trace,
      beatId: prompt.beatId,
      check: check,
      opening: !opening
          ? null
          : openingParts?.cardGreeting != null
              ? OpeningSource.rewritten
              : OpeningSource.generated,
    );
    trace.savedTurnId = id;
    if (trace.cutOff) yield const TurnEvent.stateOutcome(cutOffNotice);
    for (final summary in saved.summaries) {
      yield TurnEvent.stateOutcome(summary);
    }
  }

  /// What the player is told when a reply was cut off at the output token
  /// limit and kept (#481).
  static const cutOffNotice = 'The reply reached the output limit, so it '
      'may end early and its story updates were skipped.';

  /// What a request of the turn that failed with [error] leads to: null
  /// when the turn has switched to the campaign's backup and the request
  /// is to be sent again, otherwise the error the turn fails with.
  ///
  /// Only a free limit (#448) switches, only once a turn, only before any
  /// narration arrived ([narrationStarted]) and only to a backup that can
  /// play now and is not the provider and model that reported the limit.
  /// [trace] records the limit and what became of the backup.
  static Future<TurnStreamException?> _switchOrFail(
    InferenceException error, {
    required _Route route,
    required TaskModels models,
    required String campaignId,
    required TurnTrace trace,
    required bool narrationStarted,
  }) async {
    final explained = await route.task.explain(error);
    TurnStreamException fail(String message) => TurnStreamException(message,
        requestId: trace.requestId,
        code: error.code,
        httpStatus: error.httpStatus);
    if (!error.isLimit) return fail(error.message);
    if (route.switchedFrom case final first?) {
      // The backup reached a limit too: no second switch.
      trace.backup = 'limited';
      return fail('${explained.message} This turn had switched to '
          '${route.client.provider.name} after $first reached its free '
          'limit.');
    }
    trace
      ..limit = error.limit!.name
      ..limitProvider = route.client.provider.id
      ..retryAfterSeconds = error.retryAfter?.inSeconds;
    TurnBackup backup;
    try {
      backup = await models.backupFor(campaignId);
    } catch (_) {
      backup = TurnBackup.none;
    }
    trace
      ..backup = backup.state.word
      ..backupProvider = backup.providerId;
    if (backup.state == BackupState.none) return fail(explained.message);
    if (narrationStarted) {
      // Sending again would show the narration twice.
      trace.backup = 'narration_started';
      return fail('${explained.message} The story had already begun, so '
          'the backup was not used. Try the turn again.');
    }
    switch (backup.state) {
      case BackupState.ready:
        route
          ..switchedFrom = route.client.provider.name
          ..task = backup.task!;
        trace
          ..backup = 'used'
          ..provider = route.client.provider.id;
        return null;
      case BackupState.notReady:
        return fail('${explained.message} The backup, '
            '${backup.providerName ?? backup.providerId}, cannot play now '
            '(no key saved, or not on this device), so it was not tried.');
      case BackupState.same || BackupState.none:
        return fail(explained.message);
    }
  }

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async {
    final store = _store;
    if (store == null) return const [];
    // A Narrative campaign shows no checks, even ones rolled before.
    final checks = !await DeviceTurnEngine(store).isNarrative(campaignId);
    return [
      for (final turn in await store.listTurns(campaignId))
        TurnRecord.fromJson(turn, checks: checks)
    ];
  }

  @override
  Future<String> loadRecap(String campaignId) async =>
      await _store?.loadRecap(campaignId) ?? LocalRecap.empty;

  @override
  Future<CurrentScene?> loadScene(String campaignId) async => switch (_store) {
        final store? => DeviceTurnEngine(store).currentScene(campaignId),
        null => null,
      };

  @override
  Future<String?> loadPlace(String campaignId) async => switch (_store) {
        final store? => DeviceTurnEngine(store).currentPlace(campaignId),
        null => null,
      };

  @override
  Future<List<String>> loadStatus(String campaignId) async => switch (_store) {
        final store? => DeviceTurnEngine(store).status(campaignId),
        null => const [],
      };
}

/// The provider and model a turn plays with: the campaign's, until a free
/// limit switches it to the campaign's backup (#448).
class _Route {
  _Route(this.task);

  TaskModel task;

  /// The name of the provider whose free limit switched the turn to its
  /// backup, or null while it plays on the campaign's own.
  String? switchedFrom;

  InferenceClient get client => task.client;

  /// The model every request asks for after the switch; null before it,
  /// when each request asks for the campaign's model.
  String? get model => switchedFrom == null ? null : task.modelOrDefault;

  /// What the player is told when the turn switches.
  String get notice => "$switchedFrom's free limit was reached, so this "
      'turn is played with ${client.provider.name}.';
}
