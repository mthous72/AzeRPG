import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../../engine/engine.dart';
import '../crash/turn_events.dart' show storySummaryEvent;
import '../diagnostic_logger.dart';
import '../context_fit.dart';
import '../ids.dart';
import '../local_recap.dart';
import '../inference_client.dart';
import '../model_profiles.dart';
import '../model_router.dart';
import '../settings/refusal_flag_store.dart';
import '../sx5/sx5_loader.dart';
import 'campaign_opening.dart';
import 'device_turn_engine.dart';
import 'local_turn_store.dart';
import 'story_summarizer.dart';
import 'turn_provider.dart';

/// The longest a story summary request may take, start to end. The
/// client's idle timeout also applies between chunks.
const storySummaryTimeLimit = Duration(minutes: 2);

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
/// A campaign's opening turn is a card's greeting rewritten by the model in
/// the story's voice (#477), or else written by the model from the
/// campaign's prompt with the instruction to open the campaign in place of
/// a player action. Either way it is a story prompt. An opening asks for no
/// check.
///
/// Each request reports what OpenRouter says it used as a [TurnUsage],
/// as soon as the request ends, even when the turn then fails: it was paid
/// for either way.
///
/// Each story turn reports its prompt once as a [TurnPromptSent], before
/// sending it, for the play screen's Last prompt view (#471). The check
/// request is not reported.
///
/// A story reply that comes whole but with no JSON object, only prose
/// (#694), carries no state updates. With [recoverMissingUpdates], one
/// follow-up request then asks the same model for the object alone, given
/// the same prompt and the narration already shown; its proposals are read
/// as a reply's are (`readRecoveredUpdates`) and saved with the shown
/// narration, so the story the player saw never changes. Its usage is
/// reported as the turn's. When it fails, or its reply cannot be read, the
/// turn is saved without updates and the player is told
/// ([missingUpdatesNotice]), as for a reply cut off at the limit (#481).
///
/// While a request works without sending story text, such as a model that
/// reasons first, the check request, or a provider's keep-alive, the turn
/// sends a [TurnActivity] after each [TurnActivity.interval] with no other
/// event (#520), so the play screen does not take it for silence.
///
/// When the turn's abort trigger completes (the player pressed Stop or
/// left), its request is closed at once, whether it is the check request or
/// a reply still reasoning, and the turn ends with [turnAbortedCode]
/// (#526): no backup is tried. Some providers still bill for what the model
/// generates after the disconnect.
///
/// When the campaign's provider reports a free limit (#448) before any
/// narration has arrived, the turn switches once to the campaign's backup,
/// if it names one that can play, and sends the failed request again
/// there. A limit after narration began, a second limit, or a backup that
/// cannot play fails the turn with the limit's message. The turn's
/// [TurnTrace] records the limit and the switch.
///
/// A failure that may well clear (#530: a 5xx, a 408 or timeout, a network
/// failure or a dropped stream; see [InferenceException.isTransient]),
/// before any narration was shown, is sent again once, with the same turn
/// ID, after [transientRetryWait] or the provider's shorter `Retry-After`
/// (at most [transientRetryAfterLimit]; a longer one fails the turn). The
/// wait marks activity, and Stop ends it at once. If the resend fails the
/// same way, the turn switches to the backup as for a limit, else fails
/// as before. This holds for the check request and the story request,
/// once a turn in all; [TurnTrace.transientRetries] records it.
///
/// With [storySummaries], after a turn is saved the campaign's story
/// summary (#475) is brought up to date when one is due (see
/// `StorySummarizer`): one request to the campaign's own provider and model
/// (never the backup, and not after a turn that switched to it), made apart
/// from the turn, so it never delays the narration or the turn's end and is
/// not under the turn's silence timeout. At most one runs per campaign. A
/// failed or unreadable reply saves nothing and is never shown; the summary
/// stays due, and is asked for again after 1, 2, 4, then 8 turns (#500): a
/// saved one resets the wait. What each request used is reported on [storySummaryUsage], and each is logged as a
/// `story_summary` event.
///
/// When the device knows the model's context (#531), the check request and
/// the story prompt are estimated first (see `estimatePromptTokens`). One
/// whose prompt and output limit do not fit is sent with a lower output
/// limit, not below [minFittedOutputTokens]; a story prompt that still does
/// not fit is built again without the card's example lines (#1031), then
/// with less history, then none. One that cannot fit
/// even so fails before anything is sent, with
/// [InferenceException.contextExceeded]. [TurnTrace] records what was
/// shrunk. With an unknown context the request is sent as built, and a
/// provider's own context error gets the same message.
/// The code of the failure when a turn is stopped by the age rule (#1049).
const ageRuleCode = 'age_rule';

/// Whether the check is shown after what [plan] does first: a die given, gear
/// put on or taken off, or a spell cast.
bool _afterRound(FightPlan? plan) =>
    plan != null &&
    (plan.inspire.isNotEmpty || plan.gear.isNotEmpty || plan.casts.isNotEmpty);

class DirectTurnProvider implements TurnProvider, UsesProvider, ShopProvider {
  /// What the player picked for a turn, by its ID (#1317), kept so that a
  /// retry uses it too.
  final Map<String, ItemUse> _chosen = {};

  @override
  void chooseUse(String turnId, ItemUse? use) {
    if (use == null) {
      _chosen.remove(turnId);
    } else {
      _chosen[turnId] = use;
    }
  }

  @override
  Future<UseMenu?> loadUses(String campaignId) async {
    final store = _store;
    if (store == null) return null;
    final engine = DeviceTurnEngine(store);
    final context = await engine.loadTurn(campaignId, TurnTrace('uses'));
    return engine.useMenu(
      context,
      clock: savedWorldClock(await store.listTurns(campaignId)),
    );
  }

  @override
  Future<List<({String id, String name})>> newcomers(String campaignId) async =>
      await _store?.newcomers(campaignId) ?? const [];

  @override
  Future<void> playAs(String campaignId, String characterId) async =>
      _store?.playAs(campaignId, characterId);

  @override
  Future<ShopView?> loadShop(String campaignId) => shopTrade(campaignId);

  @override
  Future<ShopView?> shopTrade(
    String campaignId, {
    String? buy,
    String? sell,
  }) async {
    final store = _store;
    if (store == null) return null;
    final engine = DeviceTurnEngine(store);
    final context = await engine.loadTurn(campaignId, TurnTrace('shop'));
    final fight = savedFight(await store.listTurns(campaignId));
    return engine.shop(
      context,
      fighting: fight?.standing.isNotEmpty ?? false,
      buy: buy,
      sell: sell,
    );
  }

  /// [models] picks each campaign's provider and model (#446). Without it,
  /// every campaign plays through [openRouter], as before #446.
  DirectTurnProvider({
    this._store,
    ChatClient? openRouter,
    TaskModels? models,
    Sx5Loader? sx5,
    this.narrativeChecks = false,
    this.storySummaries = true,
    this.explicitModeAllowed = explicitModeBuild,
    this.recoverMissingUpdates = true,
    this.outlineJudge = false,
    this.narrationCheck = false,
    this.refusalFlags,
    this.meaning,
    this.npcRules = true,
    this.dealPrompts = startingPromptsDefault,
    this.profileFor = modelProfileFor,
    DiagnosticLogger? logger,
  }) : _models =
           models ??
           (openRouter == null ? null : SingleClientModels(openRouter)),
       _sx5 = sx5 ?? Sx5Loader(),
       _logger = logger ?? const DiagnosticLogger();

  final LocalTurnStore? _store;

  /// Finds memories by meaning (#1088), when there is a model for it.
  final MeaningScores? meaning;
  final TaskModels? _models;
  final Sx5Loader _sx5;
  final DiagnosticLogger _logger;

  /// Whether each turn asks the model if the action needs a check.
  final bool narrativeChecks;

  /// Whether the narration rules include the NPC behaviour rules, and
  /// whether each turn is dealt starting points (#834). The A/B playtest
  /// turns them off to play its baselines.
  final bool npcRules;
  final bool dealPrompts;

  /// Whether a saved turn brings the campaign's story summary up to date
  /// (#475).
  final bool storySummaries;

  /// Whether this build offers Explicit mode (#676); without it, a
  /// campaign with it on plays with the default limits.
  final bool explicitModeAllowed;

  /// Whether a story reply with no JSON object gets one follow-up request
  /// for its state updates (#694). Without it, the player is told they
  /// were skipped.
  final bool recoverMissingUpdates;

  /// Whether a finished turn is judged (#1185) in campaigns that have not
  /// turned it off.
  final bool outlineJudge;

  /// Whether a turn with a roll has its story compared with it (#1111), in
  /// campaigns that turned it on.
  final bool narrationCheck;

  /// Where a model that refuses an Explicit-mode turn is flagged (#700).
  /// Null flags nothing.
  final RefusalFlagStore? refusalFlags;

  /// The settings each model plays best with (#1162). The playtest gives
  /// its own, to compare them.
  final ModelProfile Function(InferenceProvider provider, String model)
  profileFor;

  /// A random session ID for each campaign played since the app started
  /// (#1162): it names neither the campaign nor the player.
  final _sessions = <String, String>{};

  String _sessionOf(String campaignId) =>
      _sessions.putIfAbsent(campaignId, newRequestId);

  /// The story summary requests running, by campaign ID.
  final _summarizing = <String, Future<void>>{};

  final _summaryUsage = StreamController<StorySummaryUsage>.broadcast();

  /// What each story summary request used, as soon as it reports it.
  Stream<StorySummaryUsage> get storySummaryUsage => _summaryUsage.stream;

  /// Completes when the story summary requests running now have ended.
  /// The app never waits for them; tests and the playtest do.
  Future<void> summariesSettled() => Future.wait(_summarizing.values.toList());

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
    Future<void>? abortTrigger,
  }) {
    final activity = _ActivitySignal();
    return activity.mergeInto(
      _play(
        trace,
        campaignId: campaignId,
        playerInput: playerInput,
        turnId: turnId,
        opening: opening,
        activity: activity,
        abortTrigger: abortTrigger,
      ),
    );
  }

  /// The turn's own events. Activity from its requests goes to [activity],
  /// which sends it on beside them: the check request runs in a callback
  /// that cannot yield (#520).
  Stream<TurnEvent> _play(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    required String? turnId,
    required bool opening,
    required _ActivitySignal activity,
    required Future<void>? abortTrigger,
  }) async* {
    final store = _store;
    if (store == null) {
      throw TurnStreamException(
        'Local storage is not available',
        requestId: trace.requestId,
        code: 'storage_unavailable',
      );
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
    final engine = DeviceTurnEngine(
      store,
      explicitModeAllowed: explicitModeAllowed,
      npcRules: npcRules,
      dealPrompts: dealPrompts,
      meaning: meaning,
    );
    final id = turnId ?? newRequestId();
    // Read once for the whole turn (#575).
    TurnContext? openingTurn;
    OpeningContext? openingParts;
    if (opening) {
      openingTurn = await engine.loadTurn(campaignId, trace);
      // A card's greeting is rewritten by the model in the story's voice,
      // not shown as written (#477).
      openingParts = await engine.openingContext(openingTurn, trace);
    }
    final models = _models;
    if (models == null) {
      throw TurnStreamException(
        'Direct mode is not configured',
        requestId: trace.requestId,
        code: 'direct_not_configured',
      );
    }
    // Before anything is sent: a provider that cannot be used fails the
    // turn here, never part-way through it (#446).
    final TaskModel task;
    try {
      task = await models.forCampaign(campaignId, ModelTask.turns);
    } on InferenceException catch (error) {
      throw TurnStreamException(
        error.message,
        requestId: trace.requestId,
        code: error.code,
      );
    }
    final route = _Route(task);
    trace.provider = route.client.provider.id;
    final client = task.client;
    final context = openingTurn ?? await engine.loadTurn(campaignId, trace);
    // A game master who sends nothing continues the story (#780).
    playerInput = DeviceTurnEngine.turnInput(context, playerInput);
    // No sexual content with a minor (#1049), checked here in code: on the
    // player's input now, before a die is rolled or a request carries it,
    // then on the reply.
    bool breaksRule(String text) => breaksAgeRule(
      text,
      childInScene: context.childInScene('$playerInput\n$text'),
    );
    TurnStreamException stopped() => TurnStreamException(
      ageRuleMessage,
      requestId: trace.requestId,
      code: ageRuleCode,
    );
    if (breaksRule(playerInput)) throw stopped();
    // A build without Explicit mode (Google Play, #251) plays no sexual
    // content at all, whoever is in the scene.
    final playsNone = !explicitModeAllowed;
    TurnStreamException sexual(String message) => TurnStreamException(
      message,
      requestId: trace.requestId,
      code: sexualContentCode,
    );
    if (playsNone && hasExplicitContent(playerInput)) {
      throw sexual(sexualInputMessage);
    }
    // What the reply is written from, too: a card saved before the app
    // checked it is not sent.
    if (playsNone) {
      if (await store.sexualProblem(campaignId, context.row)
          case final problem?) {
        throw sexual(problem);
      }
    }
    final Sx5Framework sx5;
    try {
      sx5 = await _sx5.load();
    } on Sx5Exception catch (error) {
      throw TurnStreamException(
        error.message,
        requestId: trace.requestId,
        code: Sx5Exception.code,
      );
    }
    // The campaign's model may play best with settings of its own (#1162);
    // what the player set still wins (see [effectiveModelSettings]).
    final profile = profileFor(
      client.provider,
      context.campaign.promptSettings.modelSettings.model ?? task.defaultModel,
    );
    final defaults = ModelOverrides(
      model: task.defaultModel,
      temperature: client.temperature,
      maxOutputTokens: max(
        client.maxOutputTokens,
        profile.outputTokens(lightReasoning: context.lightReasoning) ?? 0,
      ),
    );
    // What each request used, reported when it ends.
    final usage = <TurnUsage>[];
    void Function(InferenceUsage) recordUsage(
      String model, [
      String purpose = TurnRequest.other,
    ]) => (reported) {
      trace.recordRequest(purpose, reported.host);
      usage.add(
        TurnUsage(
          model: model,
          promptTokens: reported.promptTokens,
          completionTokens: reported.completionTokens,
          cost: reported.cost,
          cachedTokens: reported.cachedTokens,
          cacheWriteTokens: reported.cacheWriteTokens,
        ),
      );
    };
    List<TurnUsage> takeUsage() {
      final taken = List.of(usage);
      usage.clear();
      return taken;
    }

    // A model that reasons first is asked to reason as little as it can,
    // unless the campaign lets it (#481). The check request always is
    // (#517).
    final lightReasoning = context.lightReasoning;
    // The model the last request asked for, for its error's message
    // (#531).
    String? asked;
    // A dying player character's death save (#568), rolled and shown
    // before anything else: it decides whether they can act at all.
    // A game master story's dying NPCs each roll one (#847).
    final deathSaves = opening
        ? const <DeathSaveRoll>[]
        : await engine.deathSaves(context: context, turnId: id);
    for (final roll in deathSaves) {
      yield TurnEvent.stateOutcome(roll.summary);
    }
    // What the player picked to use is done before the turn is (#1317).
    if (_chosen[id] case final use? when !opening) {
      final context = openingTurn ?? await engine.loadTurn(campaignId, trace);
      final done = await engine.useItem(
        context,
        use,
        id,
        deathSaves: deathSaves,
        clock: savedWorldClock(existing),
      );
      for (final one in done?.outcomes ?? const <MechanicalOutcome>[]) {
        yield TurnEvent.stateOutcome(one.summary);
      }
    }
    TurnCheck? check;
    FeatureRoll? feature;
    // Who attacks whom, asked for with the check (#1081).
    FightPlan? plan;
    // What the last narration changed about where people and things are, asked
    // for with the check. Null when nothing asked, and the story reply reports
    // it instead. An opening has none before it, and the next turn asks.
    List<Standing>? standing = opening && narrativeChecks && !context.narrative
        ? const []
        : null;
    // Whom and what the action is about, named with the check.
    var about = const <String>[];
    // What passive Perception finds here before the action (#1127).
    final noticed = opening || await engine.deadPlayer(context) != null
        ? null
        : await engine.noticedAt(
            context: context,
            existing: existing,
            deathSaves: deathSaves,
          );
    for (final line in noticed?.lines ?? const <String>[]) {
      yield TurnEvent.stateOutcome(line);
    }
    // A character still down after the save cannot act, so has no check,
    // and neither has a dead one (#1208).
    if (narrativeChecks &&
        !opening &&
        await engine.deadPlayer(context) == null &&
        // A game master story's other characters can still act while one
        // is dying (#848).
        (context.campaign.isGameMaster ||
            deathSaves.isEmpty ||
            deathSaves.every(
              (roll) => roll.outcome == DeathSaveOutcome.revived,
            ))) {
      // The campaign's own model for rules checks, when it names one. It
      // never costs a turn: when it fails, the story's model is asked.
      TaskModel? checker;
      String checkerFailed(InferenceException error) {
        checker = null;
        trace.requestFailures.add('${TurnRequest.check}:${error.code}');
        return 'The model for rules and dice could not be used: '
            '${error.message} The story\'s model decides this turn.';
      }

      try {
        final own = await models.forCampaign(campaignId, ModelTask.checks);
        if (own.model case final model?
            when own.client.provider.id != client.provider.id ||
                model !=
                    (context.campaign.promptSettings.modelSettings.model ??
                        task.defaultModel)) {
          checker = own;
        }
      } on InferenceException catch (error) {
        yield TurnEvent.stateOutcome(checkerFailed(error));
      }
      // Asked again at most once, on the backup (see [_switchOrFail]).
      while (true) {
        try {
          check = await engine.decideCheck(
            context: context,
            existing: existing,
            playerInput: playerInput,
            turnId: id,
            defaults: defaults,
            trace: trace,
            onPlan: (planned) => plan = planned,
            onFeature: (roll) => feature = roll,
            onStanding: (changes) => standing = changes,
            onAbout: (names) => about = names,
            deathSaves: deathSaves,
            noticed: noticed,
            complete: (messages, model) async {
              final by = checker;
              final checkModel = by?.model ?? route.model ?? model.model;
              asked = checkModel;
              trace
                ..checkProvider = (by ?? route.task).client.provider.id
                ..checkModel = checkModel;
              // Fitted to the model's context, when it is known (#531).
              final outputTokens = await _fitCheck(
                by ?? route.task,
                checkModel,
                messages,
                model.maxOutputTokens,
              );
              // Kept chunk by chunk, so a reply cut off at the limit keeps
              // what arrived (#517).
              final text = StringBuffer();
              try {
                await for (final chunk in (by ?? route.task).client.streamChat(
                  messages: [for (final message in messages) message.toJson()],
                  model: checkModel,
                  temperature: model.temperature,
                  maxOutputTokens: outputTokens,
                  onUsage: recordUsage(checkModel, TurnRequest.check),
                  // A check decision never needs reasoning, whatever the
                  // campaign's setting (#517).
                  lightReasoning: true,
                  onActivity: activity.mark,
                  abortTrigger: abortTrigger,
                )) {
                  text.write(chunk);
                  // Its text is never shown, so it counts as activity.
                  activity.mark();
                }
              } on InferenceException catch (error) {
                // A cut-off is an answer, not a failed request: the engine
                // reads it or asks again (see DeviceTurnEngine.decideCheck).
                if (error.code != ChatClient.truncatedCode) rethrow;
                return (text: text.toString(), cutOff: true);
              }
              return (text: text.toString(), cutOff: false);
            },
          );
          trace.model = route.model ?? trace.model;
          break;
        } on InferenceException catch (error) {
          if (error.code == ChatClient.abortedCode) throw _aborted(trace);
          for (final used in takeUsage()) {
            yield used;
          }
          if (checker != null) {
            yield TurnEvent.stateOutcome(checkerFailed(error));
            continue;
          }
          // Nothing of the check is shown, so it may always be resent
          // (#530).
          final resend = await _withBackup(
            error,
            purpose: TurnRequest.check,
            mayWait: true,
            narrationStarted: false,
            route: route,
            models: models,
            campaignId: campaignId,
            trace: trace,
            model: asked,
            activity: activity,
            abortTrigger: abortTrigger,
          );
          if (resend == _Resend.onBackup) {
            yield TurnEvent.stateOutcome(route.notice);
          }
        }
      }
      for (final used in takeUsage()) {
        yield used;
      }
      // Shown before the narration that follows from it.
      // One that used a die given this turn is shown after it (#1086).
      // So is one on a turn that changes what is worn.
      if (check != null && !_afterRound(plan)) {
        yield TurnEvent.stateOutcome(check.summary);
      }
    }
    // The whole reply to a small request made before the narration.
    Future<String> draw(
      List<ChatMessage> messages,
      ModelOverrides model,
    ) async {
      final intentModel = route.model ?? model.model;
      final text = StringBuffer();
      await for (final chunk in route.client.streamChat(
        messages: [for (final message in messages) message.toJson()],
        model: intentModel,
        temperature: model.temperature,
        maxOutputTokens: model.maxOutputTokens,
        onUsage: recordUsage(intentModel, TurnRequest.opening),
        lightReasoning: true,
        onActivity: activity.mark,
        abortTrigger: abortTrigger,
      )) {
        text.write(chunk);
        activity.mark();
      }
      return text.toString();
    }

    // How the story opens, drawn before it is written: never blocks the
    // turn. A card's greeting (#477) or the player's own opening hook
    // already says how it opens.
    final variety = await store.narrationVarietyOn(campaignId);
    String? openingIdea;
    if (opening &&
        variety &&
        openingParts?.cardGreeting == null &&
        openingParts?.hook == null) {
      final watch = Stopwatch()..start();
      try {
        openingIdea = await engine.decideOpening(
          context: context,
          turnId: id,
          defaults: defaults,
          trace: trace,
          complete: draw,
        );
      } on InferenceException catch (error) {
        if (error.code == ChatClient.abortedCode) throw _aborted(trace);
        trace.openingIdeaFailed = true;
        trace.requestFailures.add('${TurnRequest.opening}:${error.code}');
      }
      trace.openingIdeaMilliseconds = watch.elapsedMilliseconds;
      for (final used in takeUsage()) {
        yield used;
      }
    }
    final encounter = await engine.rollForEncounter(
      context: context,
      existing: existing,
      turnId: id,
      playerInput: playerInput,
      defaults: defaults,
      // An opening has nothing yet to score.
      askScore: opening
          ? null
          : (messages, model) => _askScore(
              messages,
              route: route,
              model: route.model ?? model,
              onUsage: recordUsage(route.model ?? model),
              activity: activity,
              abortTrigger: abortTrigger,
              trace: trace,
            ),
      // One danger a turn: a trap met is enough (#1128).
      quiet: opening || deathSaves.isNotEmpty || check?.hazard != null,
      plan: plan ?? FightPlan.none,
    );
    for (final used in takeUsage()) {
      yield used;
    }
    final fight = await engine.playRound(
      context: context,
      existing: existing,
      encounter: encounter,
      turnId: id,
      // With the player character down nothing is asked, and the foes still
      // fight the others (#1116).
      plan:
          plan ??
          (narrativeChecks &&
                  !opening &&
                  deathSaves.any(
                    (roll) => roll.outcome != DeathSaveOutcome.revived,
                  )
              ? FightPlan.none
              : null),
      check: check,
      deathSaves: deathSaves,
      action: playerInput,
    );
    for (final line in fight?.gear ?? const <String>[]) {
      yield TurnEvent.stateOutcome(line);
    }
    for (final line in fight?.cast ?? const <String>[]) {
      yield TurnEvent.stateOutcome(line);
    }
    for (final line in fight?.inspired ?? const <String>[]) {
      yield TurnEvent.stateOutcome(line);
    }
    if (check != null && _afterRound(plan)) {
      yield TurnEvent.stateOutcome(check.summary);
    }
    for (final line in fight?.hazardLines ?? const <String>[]) {
      yield TurnEvent.stateOutcome(line);
    }
    // Shown before the narration that follows from them, as a check is.
    for (final roll in fight?.round.rolls ?? const <String>[]) {
      yield TurnEvent.stateOutcome(roll);
    }
    for (final line in fight?.held ?? const <String>[]) {
      yield TurnEvent.stateOutcome(line);
    }
    trace.encounter = encounter?.encounter?.kind.word ?? '';
    Future<DeviceTurnPrompt> build(
      int historyBudget, {
      bool exampleDialogue = true,
    }) => engine.prompt(
      context: context,
      existing: existing,
      playerInput: playerInput,
      sx5Instructions: sx5.instructions,
      defaults: defaults,
      trace: trace,
      check: check?.result,
      checkAdvantage: check?.advantage ?? CheckAdvantage.none,
      checkActor: check?.actor,
      groupRolls: check?.group ?? const [],
      hazard: check?.hazard,
      feature: feature,
      noticed: noticed,
      deathSaves: deathSaves,
      opening: opening,
      openingGreeting: openingParts,
      historyBudget: historyBudget,
      turnLimit: profile.historyTurnLimit ?? historyTurnLimit,
      turnId: id,
      openingIdea: openingIdea,
      variety: variety,
      encounter: encounter,
      fight: fight,
      standing: standing,
      about: about,
      exampleDialogue: exampleDialogue,
    );
    // Fitted to the model's context, when it is known (#531): a null
    // [lowered] keeps the campaign's output limit.
    final historyBudget = profile.historyTokenBudget ?? appHistoryTokenBudget;
    final built = await build(historyBudget);
    final (prompt, lowered) = await _fitStory(
      built,
      build,
      task: route.task,
      model: route.model ?? built.model?.model ?? task.defaultModel,
      requested: built.model?.maxOutputTokens ?? client.maxOutputTokens,
      trace: trace,
      historyBudget: historyBudget,
    );
    // The backup's model may need a larger limit than the campaign's own; one
    // the player set stays.
    int? storyTokens() {
      final limit = prompt.model?.maxOutputTokens;
      final backup = route.model;
      if (backup == null ||
          context.campaign.promptSettings.modelSettings.maxOutputTokens !=
              null) {
        return limit;
      }
      final own = profileFor(
        route.client.provider,
        backup,
      ).outputTokens(lightReasoning: context.lightReasoning);
      return own == null ? limit : max(limit ?? 0, own);
    }

    // What the turn sends, for the play screen's Last prompt view (#471).
    // Once: a resend to the backup sends the same messages.
    yield TurnPromptSent(prompt);
    trace.model = route.model ?? trace.model;
    // In Explicit mode a refusal in plain prose is read as one (#699).
    final explicit = context.contentLimits?.explicitMode ?? false;
    final raw = StringBuffer();
    // Hides a short lead-in before the reply's JSON (#407), and JSON on a
    // line after longer text (#653). Puts back a name a speaker tag stands
    // in place of (#1406), as the save does.
    final speakers = context.speakerCast;
    TurnReplyStream replyStream() => TurnReplyStream(speakers: speakers);
    var narration = replyStream();
    // With a minor in the campaign, Explicit mode chosen, or a build that
    // plays no sexual content, a sentence is shown only once it has passed
    // the checks; other campaigns are checked as a whole below.
    final gated =
        playsNone || context.ages.minors.isNotEmpty || context.explicitChosen;
    var held = '';
    // How many replies cut short at an unescaped quote mark were asked for
    // again (#1162).
    var cutResends = 0;
    // Sent again at most once after a failure that may clear (#530), and
    // at most once on the backup, only while no narration has been shown,
    // so none is shown twice (see [_transientWait] and [_switchOrFail]).
    while (true) {
      try {
        final storyModel =
            route.model ?? prompt.model?.model ?? task.defaultModel;
        asked = storyModel;
        final profile = profileFor(route.client.provider, storyModel);
        // Why the reply was given up, for the log; null while it was not.
        String? cutShort;
        var blanks = 0;
        await for (final chunk in route.client.streamStory(
          profile: profile,
          sessionId: _sessionOf(campaignId),
          schema: turnReplySchema(),
          narrates: true,
          // With the system message's cached prefix marked (#532).
          messages: [
            for (final message in prompt.messages) message.toRequest(),
          ],
          model: route.model ?? prompt.model?.model,
          temperature: prompt.model?.temperature,
          maxOutputTokens: lowered ?? storyTokens(),
          onUsage: recordUsage(
            route.model ?? prompt.model?.model ?? task.defaultModel,
            TurnRequest.story,
          ),
          lightReasoning: lightReasoning,
          onActivity: activity.mark,
          abortTrigger: abortTrigger,
        )) {
          raw.write(chunk);
          var text = narration.feed(chunk);
          // A model held to a schema that forgets to escape a quote mark
          // ends its narration there, and may then send blanks up to the
          // output limit (#1162): the rest is not waited for. A quote mark
          // that opens a line leaves its tag behind; one that closes a line
          // shows only by the blanks.
          final body = chunk.trimRight();
          blanks = chunk.length - body.length + (body.isEmpty ? blanks : 0);
          if (profile.replySchema) {
            // The last try is read to its end: it may be whole after
            // all, updates included (#1211).
            if (narration.cutAtTag && cutResends < maxCutResends) {
              cutShort = 'cut_at_quote';
            } else if (narration.narrationClosed && blanks >= maxBlanks) {
              cutShort = 'blank_run';
            }
            if (cutShort != null) break;
          }
          if (gated && text.isNotEmpty) {
            if (breaksRule(narration.emitted)) {
              yield const TurnEvent.restart();
              throw stopped();
            }
            held += text;
            final end = held.lastIndexOf(RegExp(r'[.!?\n]["”\x27)*]*\s'));
            final cut = end < 0 ? 0 : end + 1;
            text = held.substring(0, cut);
            held = held.substring(cut);
            // Whole sentences only: a word still arriving can look like
            // another ("cum" of "cumbersome").
            if (playsNone &&
                text.isNotEmpty &&
                hasExplicitContent(
                  narration.emitted.substring(
                    0,
                    narration.emitted.length - held.length,
                  ),
                )) {
              yield const TurnEvent.restart();
              throw sexual(sexualReplyMessage);
            }
          }
          if (text.isNotEmpty) {
            yield TurnEvent.narration(text);
          } else {
            // Reply text that shows nothing yet, such as the reply's JSON
            // around the narration, still shows the model is working.
            activity.mark();
          }
        }
        if (cutShort != null) {
          // Its usage never came, so its host is not known.
          trace.recordRequest(TurnRequest.story, null);
          trace.requestFailures.add('${TurnRequest.story}:$cutShort');
          if (cutResends == maxCutResends) {
            // Kept as a reply cut off at its limit is (#481).
            trace.cutOff = true;
            break;
          }
          cutResends++;
          if (narration.emitted.isNotEmpty) yield const TurnEvent.restart();
          raw.clear();
          narration = replyStream();
          held = '';
          continue;
        }
        // The last try ended its narration on a tag and is no whole object:
        // cut off, as far as its story goes.
        if (profile.replySchema &&
            narration.cutAtTag &&
            !_isWholeObject(raw.toString())) {
          trace.requestFailures.add('${TurnRequest.story}:cut_at_quote');
          trace.cutOff = true;
        }
        if (explicit && looksLikeRefusal(_narrationOf(raw.toString()))) {
          // Declined in plain prose (#699): treated as a refusal the
          // provider flagged.
          throw InferenceException(
            '${route.client.provider.name} declined to write this reply.',
            code: ChatClient.refusedCode,
          );
        }
        break;
      } on InferenceException catch (error) {
        if (error.code == ChatClient.abortedCode) throw _aborted(trace);
        // A refused Explicit-mode turn marks the provider and model that
        // declined it, for a warning later (#700). Never blocks.
        final refusedModel = asked;
        if (explicit &&
            error.code == ChatClient.refusedCode &&
            refusedModel != null) {
          await refusalFlags?.flag(route.client.provider.id, refusedModel);
        }
        for (final used in takeUsage()) {
          yield used;
        }
        // The client stopped the reply. Never sent to the backup, which
        // would be asked for the same scene.
        if (error.code == sexualContentCode) {
          if (narration.emitted.isNotEmpty) yield const TurnEvent.restart();
          throw sexual(error.message);
        }
        // Cut off at the output limit after the story began: keep the
        // story, and leave out the state updates that did not arrive whole
        // (#481). Cut off before any story, the turn fails as before.
        if (error.code == ChatClient.truncatedCode) {
          held += narration.finish();
          if (narration.emitted.trim().isNotEmpty) {
            trace.cutOff = true;
            break;
          }
        }
        // Text that showed nothing yet, such as the reply's JSON around
        // the narration, is dropped and asked for again (#530).
        final shown = narration.emitted.isNotEmpty;
        final resend = await _withBackup(
          error,
          purpose: TurnRequest.story,
          mayWait: !shown,
          narrationStarted: error.isTransient ? shown : raw.isNotEmpty,
          route: route,
          models: models,
          campaignId: campaignId,
          trace: trace,
          model: asked,
          activity: activity,
          abortTrigger: abortTrigger,
        );
        if (resend == _Resend.afterWait) {
          raw.clear();
          narration = replyStream();
          held = '';
          continue;
        }
        // A refused reply that showed text is discarded before the replay
        // (#699).
        if (route.reason == _SwitchReason.refused &&
            narration.emitted.isNotEmpty) {
          yield const TurnEvent.restart();
        }
        raw.clear();
        narration = replyStream();
        held = '';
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
        code: 'provider_empty_stream',
      );
    }
    // A short reply is held back until its format is known.
    final rest = held + narration.finish();
    if (breaksRule(narration.emitted)) {
      yield const TurnEvent.restart();
      throw stopped();
    }
    if (playsNone &&
        (hasExplicitContent(narration.emitted) || hasExplicitContent('$raw'))) {
      yield const TurnEvent.restart();
      throw sexual(sexualReplyMessage);
    }
    if (rest.isNotEmpty) yield TurnEvent.narration(rest);
    // As JSON, so the cut-off reply's narration is read as it was shown.
    var saveRaw = trace.cutOff
        ? jsonEncode({'narration': narration.emitted, 'proposals': []})
        : raw.toString();
    // A whole reply with no JSON object carries no updates (#694): asked
    // for once more, or the player is told.
    if (!trace.cutOff && _lacksObject(raw.toString(), narration.emitted)) {
      trace.objectMissing = true;
      final recovered = recoverMissingUpdates
          ? await _recoverUpdates(
              route: route,
              campaignId: campaignId,
              prompt: prompt,
              shown: narration.emitted,
              maxOutputTokens: lowered ?? storyTokens(),
              onUsage: recordUsage(
                route.model ?? prompt.model?.model ?? task.defaultModel,
                TurnRequest.updates,
              ),
              activity: activity,
              abortTrigger: abortTrigger,
              trace: trace,
            )
          : null;
      for (final used in takeUsage()) {
        yield used;
      }
      if (recovered != null) {
        trace.updatesRecovered = true;
        saveRaw = jsonEncode({
          'narration': narration.emitted,
          'proposals': recovered.proposals,
        });
      }
    }
    // The whole reply, its updates included, before any of it is saved.
    // And a child the reply itself reports as there.
    if (breaksRule(raw.toString()) ||
        breaksRule(saveRaw) ||
        (hasSexualContent(narration.emitted) &&
            (sceneReportIn(readTurnReply(saveRaw).proposals)?.childPresent ??
                false))) {
      yield const TurnEvent.restart();
      throw stopped();
    }
    trace.stockNamesSaid = inventedStockNames(
      narration.emitted,
      inUse: prompt.stockNamesInUse,
    ).length;
    // Judged after the story (#1185); a judge that fails changes nothing.
    JudgeReply? judge;
    if (outlineJudge && !opening && await store.outlineJudgeOn(campaignId)) {
      final request = await engine.judgeRequest(
        context: context,
        beatId: prompt.beatId,
        held: prompt.strainHeld,
        playerInput: playerInput,
        narration: narration.emitted,
      );
      if (request != null) {
        final model = route.model ?? prompt.model?.model ?? task.defaultModel;
        final answer = await _askScore(
          request.messages,
          schema: request.schema,
          route: route,
          model: model,
          onUsage: recordUsage(model, TurnRequest.judge),
          activity: activity,
          abortTrigger: abortTrigger,
          trace: trace,
        );
        judge = answer == null ? null : JudgeReply.read(answer);
        trace.judged = judge != null;
        trace.judgeFailed = judge == null;
        for (final used in takeUsage()) {
          yield used;
        }
      }
    }
    // The story against the dice (#1111), only when something was rolled; a
    // check that fails changes nothing.
    final rolled = [
      ?check?.summary,
      ...?fight?.hazardLines,
      ...?fight?.round.rolls,
      ...?fight?.held,
      for (final roll in deathSaves) roll.summary,
    ];
    String? contradicted;
    if (narrationCheck &&
        rolled.isNotEmpty &&
        await store.narrationCheckOn(campaignId)) {
      final model = route.model ?? prompt.model?.model ?? task.defaultModel;
      final answer = await _askScore(
        narrationCheckMessages(results: rolled, narration: narration.emitted),
        route: route,
        model: model,
        onUsage: recordUsage(model, TurnRequest.narrationCheck),
        activity: activity,
        abortTrigger: abortTrigger,
        trace: trace,
      );
      final verdict = answer == null
          ? null
          : readNarrationVerdict(answer, rolled);
      trace.narrationChecked = verdict != null;
      trace.narrationCheckFailed = verdict == null;
      trace.narrationContradicts = verdict?.isNotEmpty ?? false;
      if (trace.narrationContradicts) contradicted = verdict;
      for (final used in takeUsage()) {
        yield used;
      }
    }
    // Healing that does not say what heals is asked about once (#1124); a
    // question that fails leaves it to be refused.
    ({List<int> asked, String reply})? healing;
    final unclear = await engine.healingToAsk(
      context,
      readTurnReply(saveRaw).proposals,
    );
    if (unclear != null) {
      final model = route.model ?? prompt.model?.model ?? task.defaultModel;
      final answer = await _askScore(
        healingQuestionMessages(
          names: [for (final one in unclear) one.name],
          playerInput: playerInput,
          narration: narration.emitted,
        ),
        route: route,
        model: model,
        onUsage: recordUsage(model, TurnRequest.healing),
        activity: activity,
        abortTrigger: abortTrigger,
        trace: trace,
      );
      if (answer != null) {
        healing = (
          asked: [for (final one in unclear) one.index],
          reply: answer,
        );
      }
      for (final used in takeUsage()) {
        yield used;
      }
    }
    final saved = await engine.save(
      healing: healing,
      context: context,
      contradicted: contradicted,
      judge: judge,
      existing: existing,
      id: id,
      playerInput: playerInput,
      raw: saveRaw,
      shown: narration.emitted,
      trace: trace,
      beatId: prompt.beatId,
      strainHeld: prompt.strainHeld,
      check: check,
      feature: feature,
      noticed: noticed,
      deathSaves: deathSaves,
      encounter: encounter,
      fight: fight,
      standing: standing,
      opening: !opening
          ? null
          : openingParts?.cardGreeting != null
          ? OpeningSource.rewritten
          : OpeningSource.generated,
    );
    trace.savedTurnId = id;
    // After the save, apart from the turn (#475): never delays the narration
    // or the turn's end, and is not under the turn's silence timeout.
    if (storySummaries && route.switchedFrom == null) {
      _startSummary(
        store,
        context.campaign,
        task: task,
        model: prompt.model?.model ?? task.defaultModel,
        maxOutputTokens:
            prompt.model?.maxOutputTokens ?? client.maxOutputTokens,
        lightReasoning: lightReasoning,
        historyBudget: trace.historyBudgetShrunk ?? historyBudget,
        turnLimit: profile.historyTurnLimit ?? historyTurnLimit,
      );
    }
    if (trace.cutOff) yield const TurnEvent.stateOutcome(cutOffNotice);
    if (trace.objectMissing && !trace.updatesRecovered) {
      yield const TurnEvent.stateOutcome(missingUpdatesNotice);
    }
    for (final summary in saved.summaries) {
      yield TurnEvent.stateOutcome(summary);
    }
    if (contradicted != null) {
      yield TurnEvent.stateOutcome(contradictionWarning(contradicted));
    }
  }

  /// Starts bringing [campaign]'s story summary up to date, unless a request
  /// for it is running already.
  void _startSummary(
    LocalTurnStore store,
    Campaign campaign, {
    required TaskModel task,
    required String model,
    required int maxOutputTokens,
    required bool lightReasoning,
    required int historyBudget,
    required int turnLimit,
  }) {
    final id = campaign.id;
    if (_summarizing.containsKey(id)) return;
    _summarizing[id] =
        _summarize(
          store,
          campaign,
          task: task,
          model: model,
          maxOutputTokens: maxOutputTokens,
          lightReasoning: lightReasoning,
          historyBudget: historyBudget,
          turnLimit: turnLimit,
        ).whenComplete(() {
          // A block: returning the removed future would wait on itself.
          unawaited(_summarizing.remove(id));
        });
  }

  /// Brings [campaign]'s story summary up to date with [model] on [task]'s
  /// provider, and logs the request. Never throws.
  ///
  /// [lightReasoning] is the campaign's reasoning setting, as its story
  /// turns use it (#481, #499), unless the model's profile writes summaries
  /// without it (#1187). A reply cut off at the output limit still
  /// saves nothing: [_collect] ends with the error.
  Future<void> _summarize(
    LocalTurnStore store,
    Campaign campaign, {
    required TaskModel task,
    required String model,
    required int maxOutputTokens,
    required bool lightReasoning,
    required int historyBudget,
    required int turnLimit,
  }) async {
    try {
      final stopwatch = Stopwatch()..start();
      final profile = profileFor(task.client.provider, model);
      final light = profile.lightSummaries;
      final outputTokens = max(maxOutputTokens, storySummaryOutputTokens);
      final result = await StorySummarizer(store).update(
        campaign,
        historyBudget: historyBudget,
        turnLimit: turnLimit,
        complete: (request) => _collect(
          task.client.streamStory(
            profile: profile,
            sessionId: _sessionOf(campaign.id),
            messages: [
              for (final message in request.messages) message.toJson(),
            ],
            model: model,
            temperature: storySummaryTemperature,
            maxOutputTokens: light
                ? min(outputTokens, profile.maxOutputTokens ?? outputTokens)
                : outputTokens,
            onUsage: (used) => _summaryUsage.add(
              StorySummaryUsage(
                campaign.id,
                TurnUsage(
                  model: model,
                  promptTokens: used.promptTokens,
                  completionTokens: used.completionTokens,
                  cost: used.cost,
                  cachedTokens: used.cachedTokens,
                  cacheWriteTokens: used.cacheWriteTokens,
                ),
              ),
            ),
            lightReasoning: light || lightReasoning,
          ),
          storySummaryTimeLimit,
        ),
      );
      if (result.outcome
          case StorySummaryOutcome.notDue || StorySummaryOutcome.waiting) {
        return;
      }
      final error = result.error;
      // Counts and fixed words only: never the summary or the turns.
      _logger.event(
        storySummaryEvent,
        {
          'request_id': newRequestId(),
          'operation': 'story_summary',
          'model': model,
          'provider': task.client.provider.id,
          'outcome': result.outcome.name,
          'category': switch (error) {
            null => null,
            InferenceException(:final code) => code,
            TimeoutException() => 'story_summary_timeout',
            _ => 'client_unexpected',
          },
          'http_status': error is InferenceException ? error.httpStatus : null,
          'turns_summarized': result.request?.turns,
          'through_sequence': result.request?.throughSequence,
          // Failed attempts in a row after this one (#500).
          'failures': result.failures,
          'duration_ms': stopwatch.elapsedMilliseconds,
        },
        level: result.outcome == StorySummaryOutcome.saved ? 'info' : 'warning',
      );
    } catch (_) {
      // Nothing escapes: the summary is asked for again when it is due.
    }
  }

  /// The whole text of [chunks], or a [TimeoutException] when it takes
  /// longer than [limit]; the request is then cancelled.
  static Future<String> _collect(Stream<String> chunks, Duration limit) {
    final text = StringBuffer();
    final done = Completer<String>();
    late final StreamSubscription<String> subscription;
    final timer = Timer(limit, () {
      unawaited(subscription.cancel());
      if (!done.isCompleted) {
        done.completeError(TimeoutException('Story summary', limit));
      }
    });
    subscription = chunks.listen(
      text.write,
      onError: (Object error, StackTrace stack) {
        timer.cancel();
        if (!done.isCompleted) done.completeError(error, stack);
      },
      onDone: () {
        timer.cancel();
        if (!done.isCompleted) done.complete(text.toString());
      },
      cancelOnError: true,
    );
    return done.future;
  }

  /// The error a turn whose request was stopped ends with (#526). Never
  /// shown: the play screen has already marked the turn cancelled.
  static TurnStreamException _aborted(TurnTrace trace) => TurnStreamException(
    'The turn was stopped',
    requestId: trace.requestId,
    code: turnAbortedCode,
  );

  /// How many blank characters in a row, after the narration, mean that the
  /// model will send nothing else (#1162). The longest run in 1,196 whole
  /// replies was 89; a run that never ended reached 220,000.
  static const maxBlanks = 200;

  /// The most times a turn asks again for a story cut short at an unescaped
  /// quote mark (#1162). About one reply in 40 is, and one in 10 when the
  /// model reasons.
  static const maxCutResends = 2;

  /// What the player is told when a reply was cut off at the output token
  /// limit and kept (#481).
  static const cutOffNotice =
      'The reply reached the output limit, so it '
      'may end early and its story updates were skipped.';

  /// What the player is told when a story reply came with no JSON object
  /// and its updates could not be recovered (#694).
  static const missingUpdatesNotice =
      'The reply came without its story '
      'updates, so they were skipped.';

  /// What the follow-up request for a reply with no JSON object asks
  /// (#694), after the narration the model wrote.
  static const recoverUpdatesRequest =
      'Your reply above has the narration but not the JSON object. Do not '
      'write or change any narration. Reply with exactly one JSON object '
      'and nothing else: {"proposals": [<zero or more proposals>]}, the '
      'proposals that narration calls for, in the form the instructions '
      'give. Use "proposals": [] when nothing changes.';

  /// Whether the whole reply [raw] has no JSON object, only prose, while
  /// narration was shown (#694). A reply whose object cannot be read is
  /// not one: saving it fails as before.
  static bool _isWholeObject(String raw) {
    try {
      return jsonDecode(raw.trim()) is Map;
    } on FormatException {
      return false;
    }
  }

  static bool _lacksObject(String raw, String shown) {
    if (shown.trim().isEmpty) return false;
    final reply = readTurnReply(raw);
    return reply.problem == null && reply.format == TurnReplyFormat.plain;
  }

  /// One follow-up request for the state updates of a reply with no JSON
  /// object (#694): [prompt]'s messages, the narration [shown] as the
  /// model's reply, then [recoverUpdatesRequest]. Sent to the model the
  /// story reply came from, with light reasoning: reasoning is what most
  /// often left the object out. Null when it fails or its reply cannot be
  /// read (see `readRecoveredUpdates`); never sent again. A stopped turn
  /// still ends as stopped.
  Future<TurnReply?> _recoverUpdates({
    required _Route route,
    required String campaignId,
    required DeviceTurnPrompt prompt,
    required String shown,
    required int? maxOutputTokens,
    required void Function(InferenceUsage) onUsage,
    required _ActivitySignal activity,
    required Future<void>? abortTrigger,
    required TurnTrace trace,
  }) async {
    final text = StringBuffer();
    try {
      final model =
          route.model ?? prompt.model?.model ?? route.task.defaultModel;
      await for (final chunk in route.client.streamStory(
        profile: profileFor(route.client.provider, model),
        sessionId: _sessionOf(campaignId),
        schema: turnReplySchema(updatesOnly: true),
        messages: [
          for (final message in prompt.messages) message.toRequest(),
          {'role': 'assistant', 'content': shown},
          {'role': 'user', 'content': recoverUpdatesRequest},
        ],
        model: route.model ?? prompt.model?.model,
        temperature: prompt.model?.temperature,
        maxOutputTokens: maxOutputTokens,
        onUsage: onUsage,
        lightReasoning: true,
        onActivity: activity.mark,
        abortTrigger: abortTrigger,
      )) {
        text.write(chunk);
        // Never shown, so it counts as activity.
        activity.mark();
      }
    } on InferenceException catch (error) {
      if (error.code == ChatClient.abortedCode) throw _aborted(trace);
      trace.requestFailures.add('${TurnRequest.updates}:${error.code}');
      return null;
    } catch (_) {
      return null;
    }
    return readRecoveredUpdates(text.toString(), shown);
  }

  /// How long a turn waits for a score asked for on its own (#1080).
  static const sceneScoreTimeLimit = Duration(seconds: 20);

  /// The reply to [messages], a request for the scene's score alone, or null
  /// when it failed: the turn then keeps the score it had. With [schema],
  /// the provider is asked for a reply of that shape where it can be.
  Future<String?> _askScore(
    List<ChatMessage> messages, {
    Map<String, Object?>? schema,
    required _Route route,
    required String? model,
    required void Function(InferenceUsage) onUsage,
    required _ActivitySignal activity,
    required Future<void>? abortTrigger,
    required TurnTrace trace,
  }) async {
    activity.mark();
    final sent = [for (final message in messages) message.toJson()];
    try {
      return await _collect(
        schema == null
            ? route.client.streamChat(
                messages: sent,
                model: model,
                temperature: 0,
                // Room for a model that reasons however little it is asked to.
                maxOutputTokens: checkDecisionOutputTokens,
                onUsage: onUsage,
                lightReasoning: true,
                onActivity: activity.mark,
                abortTrigger: abortTrigger,
              )
            : route.client.streamStructured(
                messages: sent,
                schema: schema,
                model: model,
                temperature: 0,
                maxOutputTokens: checkDecisionOutputTokens,
                onUsage: onUsage,
                lightReasoning: true,
                onActivity: activity.mark,
                abortTrigger: abortTrigger,
              ),
        sceneScoreTimeLimit,
      );
    } on InferenceException catch (error) {
      if (error.code == ChatClient.abortedCode) throw _aborted(trace);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// How long the provider may ask to wait (`Retry-After`) before a
  /// failure that may clear is sent again (#530); longer than this, the
  /// turn fails as before.
  static const transientRetryAfterLimit = Duration(seconds: 10);

  /// How long the turn waits before it sends a request again after a
  /// failure that may clear, when the provider names no wait (#530).
  static const transientRetryWait = Duration(seconds: 2);

  /// The wait before [error]'s request is sent again (#530), or null when
  /// it is not: the failure may not clear, the turn has resent once
  /// already, or the provider asked for longer than
  /// [transientRetryAfterLimit]. When there is one, [trace] counts the
  /// resend. The caller checks that no narration has been shown.
  static Duration? _transientWait(InferenceException error, TurnTrace trace) {
    if (!error.isTransient || trace.transientRetries > 0) return null;
    final wait = error.retryAfter ?? transientRetryWait;
    if (wait > transientRetryAfterLimit) return null;
    trace.transientRetries++;
    return wait;
  }

  /// Waits [wait] before a request is sent again (#530), marking
  /// [activity] meanwhile so the play screen's silence limit does not end
  /// the turn (#520). True when [abortTrigger] completed first: the player
  /// pressed Stop, and the wait ended at once (#526).
  static Future<bool> _waitToRetry(
    Duration wait,
    _ActivitySignal activity,
    Future<void>? abortTrigger,
  ) async {
    final ended = Completer<bool>();
    final timer = Timer(wait, () {
      if (!ended.isCompleted) ended.complete(false);
    });
    activity.mark();
    final ticks = Timer.periodic(
      const Duration(seconds: 1),
      (_) => activity.mark(),
    );
    abortTrigger?.whenComplete(() {
      if (!ended.isCompleted) ended.complete(true);
    }).ignore();
    try {
      return await ended.future;
    } finally {
      timer.cancel();
      ticks.cancel();
    }
  }

  /// The output limit for the check request's [messages] to [model] (#531):
  /// [requested], lowered when the device knows [model]'s context and the
  /// two do not fit (see [fitOutputTokens]). Throws
  /// [InferenceException.contextExceeded] when they cannot fit, so nothing
  /// is sent.
  static Future<int> _fitCheck(
    TaskModel task,
    String model,
    List<ChatMessage> messages,
    int requested,
  ) async {
    final limit = (await task.contextOf(model))?.contextLength;
    if (limit == null) return requested;
    final fitted = fitOutputTokens(
      promptTokens: estimatePromptTokens(messages),
      requested: requested,
      contextLength: limit,
    );
    if (fitted == null) throw InferenceException.contextTooLong();
    return fitted;
  }

  /// [prompt], to [model] with [requested] output tokens, fitted to the
  /// model's context when the device knows it (#531), and the output limit
  /// it was lowered to (null when it was not).
  ///
  /// When the two do not fit, the output limit is lowered first (see
  /// [fitOutputTokens]). When that is not enough, the prompt is built again
  /// with [build] without the card's example lines (#1031), then also with
  /// less history, then with none. A prompt that cannot
  /// fit even so fails the turn before anything is sent. [trace] records
  /// the context, the estimate and what was shrunk.
  static Future<(DeviceTurnPrompt, int?)> _fitStory(
    DeviceTurnPrompt prompt,
    Future<DeviceTurnPrompt> Function(int historyBudget, {bool exampleDialogue})
    build, {
    required TaskModel task,
    required String model,
    required int requested,
    required TurnTrace trace,
    required int historyBudget,
  }) async {
    final known = await task.contextOf(model);
    final limit = known?.contextLength;
    if (known == null || limit == null) return (prompt, null);
    var tokens = estimatePromptTokens(prompt.messages);
    var fitted = fitOutputTokens(
      promptTokens: tokens,
      requested: requested,
      contextLength: limit,
    );
    // The card's example lines go before any of the history (#1031).
    final examplesDropped = fitted == null && prompt.hasExamples;
    if (examplesDropped) {
      prompt = await build(historyBudget, exampleDialogue: false);
      tokens = estimatePromptTokens(prompt.messages);
      fitted = fitOutputTokens(
        promptTokens: tokens,
        requested: requested,
        contextLength: limit,
      );
      trace.examplesDropped = true;
    }
    if (fitted == null && prompt.historyTokens > 0) {
      var budget = shrunkHistoryBudget(
        historyTokens: prompt.historyTokens,
        promptTokens: tokens,
        outputTokens: min(requested, minFittedOutputTokens),
        contextLength: limit,
      );
      while (true) {
        prompt = await build(budget, exampleDialogue: !examplesDropped);
        tokens = estimatePromptTokens(prompt.messages);
        fitted = fitOutputTokens(
          promptTokens: tokens,
          requested: requested,
          contextLength: limit,
        );
        trace.historyBudgetShrunk = budget;
        if (fitted != null || budget == 0) break;
        budget = 0;
      }
    }
    trace
      ..contextLength = limit
      ..promptTokensEstimate = tokens;
    if (fitted == null) {
      throw TurnStreamException(
        InferenceException.contextTooLong(
          model: known.name,
          contextLength: limit,
        ).message,
        requestId: trace.requestId,
        code: InferenceException.contextExceeded,
      );
    }
    if (fitted >= requested) return (prompt, null);
    trace.outputTokensLowered = fitted;
    return (prompt, fitted);
  }

  /// What a turn does after a request failed with [error] (#576), for the
  /// check and the story alike: waits and asks for a resend of the same
  /// request ([_Resend.afterWait], when [mayWait] and the failure may clear,
  /// see [_transientWait]), switches to the campaign's backup
  /// ([_Resend.onBackup], see [_switchOrFail]), or throws the error the turn
  /// fails with. A stop while it waits throws the stopped error.
  static Future<_Resend> _withBackup(
    InferenceException error, {
    required String purpose,
    required bool mayWait,
    required bool narrationStarted,
    required _Route route,
    required TaskModels models,
    required String campaignId,
    required TurnTrace trace,
    required String? model,
    required _ActivitySignal activity,
    required Future<void>? abortTrigger,
  }) async {
    trace.requestFailures.add('$purpose:${error.code}');
    if (mayWait) {
      if (_transientWait(error, trace) case final wait?) {
        if (await _waitToRetry(wait, activity, abortTrigger)) {
          throw _aborted(trace);
        }
        return _Resend.afterWait;
      }
    }
    final failure = await _switchOrFail(
      error,
      route: route,
      models: models,
      campaignId: campaignId,
      trace: trace,
      model: model,
      narrationStarted: narrationStarted,
    );
    if (failure != null) throw failure;
    return _Resend.onBackup;
  }

  /// What a request of the turn that failed with [error] leads to: null
  /// when the turn has switched to the campaign's backup and the request
  /// is to be sent again, otherwise the error the turn fails with.
  ///
  /// A free limit (#448) switches, and so does a failure that may clear
  /// once it was sent again and failed the same way (#530). Only once a
  /// turn, only before any narration arrived ([narrationStarted]) and only
  /// to a backup that can play now and is not the provider and model that
  /// failed. [trace] records the limit, what became of the backup and why
  /// it was asked for. A prompt too long for [model], the model the request
  /// asked for, names it and its context (#531).
  static Future<TurnStreamException?> _switchOrFail(
    InferenceException error, {
    required _Route route,
    required TaskModels models,
    required String campaignId,
    required TurnTrace trace,
    required String? model,
    required bool narrationStarted,
  }) async {
    // A refusal has nothing to add to its message (#699).
    final explained = error.code == ChatClient.refusedCode
        ? error
        : await route.task.explain(error, model: model);
    TurnStreamException fail(String message) => TurnStreamException(
      message,
      requestId: trace.requestId,
      code: error.code,
      httpStatus: error.httpStatus,
    );
    if (error.code == ChatClient.refusedCode) {
      return _switchForRefusal(
        error,
        explained: explained,
        route: route,
        models: models,
        campaignId: campaignId,
        trace: trace,
        model: model,
        fail: fail,
      );
    }
    // Sent again once already, and failed the same way (#530). After
    // narration was shown it fails as before, with no word of the backup.
    final transient =
        error.isTransient && trace.transientRetries > 0 && !narrationStarted;
    if (!error.isLimit && !transient) return fail(explained.message);
    if (route.switchedFrom case final first?) {
      final why = switch (route.reason) {
        _SwitchReason.limit => 'reached its free limit',
        _SwitchReason.transient => 'was unavailable',
        _SwitchReason.refused => 'declined the turn',
      };
      // The backup failed too: no second switch.
      if (error.isLimit) {
        trace
          ..backup = 'limited'
          ..limit ??= error.limit!.name
          ..limitProvider ??= route.client.provider.id;
      }
      return fail(
        '${explained.message} This turn had switched to '
        '${route.client.provider.name} after $first $why.',
      );
    }
    if (error.isLimit) {
      trace
        ..limit = error.limit!.name
        ..limitProvider = route.client.provider.id
        ..retryAfterSeconds = error.retryAfter?.inSeconds;
    }
    final reason = error.isLimit
        ? _SwitchReason.limit
        : _SwitchReason.transient;
    trace.backupReason = reason.name;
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
      return fail(
        '${explained.message} The story had already begun, so '
        'the backup was not used. Try the turn again.',
      );
    }
    switch (backup.state) {
      case BackupState.ready:
        route
          ..switchedFrom = route.client.provider.name
          ..reason = reason
          ..task = backup.task!;
        trace
          ..backup = 'used'
          ..provider = route.client.provider.id;
        return null;
      case BackupState.notReady:
        return fail(
          '${explained.message} The backup, '
          '${backup.providerName ?? backup.providerId}, cannot play now '
          '(no key saved, or not on this device), so it was not tried.',
        );
      case BackupState.same || BackupState.none:
        return fail(explained.message);
    }
  }

  /// What a refusal leads to (#699): the turn is played again once on the
  /// campaign's fallback for refusals, even after narration was shown (the
  /// caller discards it), or fails with the providers that declined named.
  static Future<TurnStreamException?> _switchForRefusal(
    InferenceException error, {
    required InferenceException explained,
    required _Route route,
    required TaskModels models,
    required String campaignId,
    required TurnTrace trace,
    required String? model,
    required TurnStreamException Function(String) fail,
  }) async {
    final name = route.client.provider.name;
    trace
      ..refusedProvider ??= route.client.provider.id
      ..refusedModel ??= model ?? route.task.modelOrDefault
      ..backupReason = _SwitchReason.refused.name;
    if (route.refusalSwitched) {
      return fail(
        '$name declined this turn too. Try rewording your action, '
        'or choose another model.',
      );
    }
    TurnBackup fallback;
    try {
      fallback = await models.nsfwFallbackFor(campaignId);
    } catch (_) {
      fallback = TurnBackup.none;
    }
    trace
      ..backup = fallback.state.word
      ..backupProvider = fallback.providerId;
    switch (fallback.state) {
      case BackupState.ready:
        route
          ..switchedFrom = name
          ..reason = _SwitchReason.refused
          ..refusalSwitched = true
          ..task = fallback.task!;
        trace.backup = 'used';
        return null;
      case BackupState.notReady:
        return fail(
          '$name declined this turn. The fallback for refusals, '
          '${fallback.providerName ?? fallback.providerId}, cannot play now '
          '(no key saved, or not on this device), so it was not tried.',
        );
      case BackupState.same || BackupState.none:
        return fail(
          '$name declined this turn. Try rewording your action, '
          'choose another model, or set a fallback for refusals in the '
          "campaign's model settings.",
        );
    }
  }

  /// The narration a reply [raw] would show, read as the play screen reads
  /// it.
  static String _narrationOf(String raw) {
    final stream = TurnReplyStream();
    return stream.feed(raw) + stream.finish();
  }

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async {
    final store = _store;
    if (store == null) return const [];
    // A Narrative campaign shows no checks, even ones rolled before.
    final checks = !await DeviceTurnEngine(store).isNarrative(campaignId);
    return [
      for (final turn in await store.listTurns(campaignId))
        TurnRecord.fromJson(turn, checks: checks),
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

  @override
  Future<bool> canUndoLastTurn(String campaignId) async =>
      await _store?.canUndoLastTurn(campaignId) ?? false;

  @override
  Future<TurnRecord?> undoLastTurn(String campaignId) async =>
      switch (await _store?.undoLastTurn(campaignId)) {
        final turn? => TurnRecord.fromJson(turn, checks: false),
        null => null,
      };
}

/// Sends a [TurnActivity] beside a turn's own events when a request
/// reports activity (#520), but only after [TurnActivity.interval] with no
/// event at all: a turn that is streaming, or has just begun, needs none.
/// So it is sent at most once every [TurnActivity.interval].
class _ActivitySignal {
  StreamController<TurnEvent>? _out;

  /// Running until [TurnActivity.interval] has passed since the last event.
  Timer? _quiet;

  void _restartQuiet() {
    _quiet?.cancel();
    _quiet = Timer(TurnActivity.interval, () => _quiet = null);
  }

  void _stop() {
    _quiet?.cancel();
    _quiet = null;
  }

  /// Notes that a request of the turn is still working.
  void mark() {
    final out = _out;
    if (out == null || out.isClosed || _quiet != null) return;
    out.add(const TurnActivity());
    _restartQuiet();
  }

  /// [events] with the activity events merged in. Pausing or cancelling
  /// the result pauses or cancels [events]; activity stops when [events]
  /// ends.
  Stream<TurnEvent> mergeInto(Stream<TurnEvent> events) {
    late final StreamController<TurnEvent> out;
    StreamSubscription<TurnEvent>? subscription;
    out = StreamController<TurnEvent>(
      onListen: () {
        _restartQuiet();
        subscription = events.listen(
          (event) {
            out.add(event);
            _restartQuiet();
          },
          onError: out.addError,
          onDone: () {
            // Ended: nothing is left to cancel or wait for.
            subscription = null;
            _stop();
            unawaited(out.close());
          },
        );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () {
        _stop();
        return subscription?.cancel();
      },
    );
    _out = out;
    return out.stream;
  }
}

/// How a failed request is sent again (see `_withBackup`).
enum _Resend {
  /// The same request, after a wait (#530).
  afterWait,

  /// On the campaign's backup provider and model.
  onBackup,
}

/// Why a turn switched to the campaign's backup; its name is the
/// `backup_reason` turn events record.
enum _SwitchReason {
  /// A free limit (#448).
  limit,

  /// A failure that may clear, which failed again when sent again (#530).
  transient,

  /// The model refused the turn (#699): it is played again on the
  /// campaign's fallback for refusals.
  refused,
}

/// The provider and model a turn plays with: the campaign's, until a free
/// limit (#448), or a failure that may clear and failed again (#530),
/// switches it to the campaign's backup.
/// What a turn's request was for (#1162), as logged.
abstract final class TurnRequest {
  /// A request with no name of its own here.
  static const other = 'other';

  static const check = 'check';
  static const opening = 'opening';
  static const story = 'story';

  /// The follow-up for the updates of a reply with no JSON object (#694).
  static const updates = 'updates';

  /// The judge of a finished turn (#1185).
  static const judge = 'judge';

  /// The check of the story against the dice (#1111).
  static const narrationCheck = 'narration_check';

  /// What healed, when the story did not say (#1124).
  static const healing = 'healing';
}

class _Route {
  _Route(this.task);

  TaskModel task;

  /// The name of the provider whose failure switched the turn to its
  /// backup, or null while it plays on the campaign's own.
  String? switchedFrom;

  /// Why the turn switched, once [switchedFrom] is set.
  _SwitchReason reason = _SwitchReason.limit;

  /// Whether the turn was played again after a refusal (#699): at most
  /// once, whatever else it switched for.
  bool refusalSwitched = false;

  ChatClient get client => task.client;

  /// The model every request asks for after the switch; null before it,
  /// when each request asks for the campaign's model.
  String? get model => switchedFrom == null ? null : task.modelOrDefault;

  /// What the player is told when the turn switches.
  String get notice => switch (reason) {
    _SwitchReason.limit =>
      "$switchedFrom's free limit was reached, so "
          'this turn is played with ${client.provider.name}.',
    _SwitchReason.refused =>
      '$switchedFrom declined this turn, so it is '
          'played with ${client.provider.name}.',
    _SwitchReason.transient =>
      '$switchedFrom is unavailable right now, '
          'so this turn is played with ${client.provider.name}.',
  };
}
