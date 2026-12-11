import 'dart:convert';

import '../../engine/engine.dart';
import '../ids.dart';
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
    if (opening) {
      final campaign = await engine.loadCampaign(campaignId, trace);
      final greeting =
          (await engine.openingContext(campaign, trace)).cardGreeting;
      // A card's greeting needs no model, and costs nothing.
      if (greeting != null) {
        await engine.save(
          campaign: campaign,
          existing: existing,
          id: id,
          playerInput: '',
          // As JSON, so text that starts with "{" is not read as a reply.
          raw: jsonEncode({'narration': greeting, 'proposals': []}),
          shown: greeting,
          trace: trace,
          opening: OpeningSource.card,
        );
        trace.savedTurnId = id;
        yield TurnEvent.narration(greeting);
        return;
      }
      openingCampaign = campaign;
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

    TurnCheck? check;
    if (narrativeChecks && !opening) {
      try {
        check = await engine.decideCheck(
          campaign: campaign,
          existing: existing,
          playerInput: playerInput,
          turnId: id,
          defaults: defaults,
          trace: trace,
          complete: (messages, model) => client.streamChat(
            messages: [for (final message in messages) message.toJson()],
            model: model.model,
            temperature: model.temperature,
            maxOutputTokens: model.maxOutputTokens,
            onUsage: recordUsage(model.model),
          ).join(),
        );
      } on InferenceException catch (error) {
        for (final used in takeUsage()) {
          yield used;
        }
        throw TurnStreamException(error.message,
            requestId: trace.requestId,
            code: error.code,
            httpStatus: error.httpStatus);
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
    );
    final raw = StringBuffer();
    // Hides a short lead-in before the reply's JSON (#407).
    final narration = TurnReplyStream();
    try {
      await for (final chunk in client.streamChat(
        messages: [for (final message in prompt.messages) message.toJson()],
        model: prompt.model?.model,
        temperature: prompt.model?.temperature,
        maxOutputTokens: prompt.model?.maxOutputTokens,
        onUsage: recordUsage(prompt.model?.model ?? task.defaultModel),
      )) {
        raw.write(chunk);
        final text = narration.feed(chunk);
        if (text.isNotEmpty) yield TurnEvent.narration(text);
      }
    } on InferenceException catch (error) {
      for (final used in takeUsage()) {
        yield used;
      }
      throw TurnStreamException(error.message,
          requestId: trace.requestId,
          code: error.code,
          httpStatus: error.httpStatus);
    }
    for (final used in takeUsage()) {
      yield used;
    }
    if (raw.isEmpty) {
      throw TurnStreamException('${client.provider.name} returned no narration',
          requestId: trace.requestId, code: 'provider_empty_stream');
    }
    // A short reply is held back until its format is known.
    final rest = narration.finish();
    if (rest.isNotEmpty) yield TurnEvent.narration(rest);
    final saved = await engine.save(
      campaign: campaign,
      existing: existing,
      id: id,
      playerInput: playerInput,
      raw: raw.toString(),
      shown: narration.emitted,
      trace: trace,
      beatId: prompt.beatId,
      check: check,
      opening: opening ? OpeningSource.generated : null,
    );
    trace.savedTurnId = id;
    for (final summary in saved.summaries) {
      yield TurnEvent.stateOutcome(summary);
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
