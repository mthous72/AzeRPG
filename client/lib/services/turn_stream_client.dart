import 'dart:async';

import 'package:http/http.dart' as http;

import 'diagnostic_logger.dart';
import '../engine/engine.dart' show ItemUse, ShopView, UseMenu;
import '../engine/src/memory_search.dart' show MeaningScores;
import 'ids.dart';
import 'local_database.dart';
import 'network_timeouts.dart';
import 'inference_client.dart';
import 'model_router.dart';
import 'provider_mode.dart';
import 'settings/explicit_mode_store.dart';
import 'settings/refusal_flag_store.dart';
import 'sx5/sx5_loader.dart';
import 'turns/direct_turn_provider.dart';
import 'turns/local_turn_store.dart';
import 'turns/offline_turn_provider.dart';
import 'turns/turn_provider.dart';

export 'turns/turn_provider.dart'
    show
        TurnActivity,
        TurnEvent,
        TurnNarration,
        TurnPromptSent,
        TurnRecord,
        TurnRestart,
        TurnStateOutcome,
        StorySummaryUsage,
        TurnStreamException,
        TurnUsage;
export 'network_timeouts.dart' show NetworkTimeouts;

/// Plays turns through the [TurnProvider] for one [ProviderMode], and logs
/// one diagnostic event per turn.
class TurnStreamClient {
  /// A client for [mode]. Turns are kept in [localDatabase]; direct mode
  /// streams from the provider [models] picks for each campaign (#446), or
  /// from [openRouterClient] for every campaign without it, and downloads the SX-5
  /// framework with [httpClient] unless [sx5Loader] is given. With
  /// [narrativeChecks], a direct turn first asks the model whether the
  /// action needs a check.
  TurnStreamClient({
    required ProviderMode mode,
    http.Client? httpClient,
    DiagnosticLogger? logger,
    LocalDatabaseApi? localDatabase,
    ChatClient? openRouterClient,
    TaskModels? models,
    int? offlineSeed,
    Sx5Loader? sx5Loader,
    bool narrativeChecks = false,
    bool outlineJudge = false,
    bool narrationCheck = false,
    bool explicitModeAllowed = explicitModeBuild,
    RefusalFlagStore? refusalFlags,
    MeaningScores? meaning,
    NetworkTimeouts timeouts = NetworkTimeouts.standard,
  }) : this.withProvider(
         switch (mode) {
           ProviderMode.direct => DirectTurnProvider(
             store: _store(localDatabase, 'Recap', offlineSeed, logger),
             openRouter: openRouterClient,
             models: models,
             sx5:
                 sx5Loader ??
                 Sx5Loader(
                   httpClient: httpClient,
                   cache: localDatabase == null
                       ? null
                       : LocalSettingsRepository(localDatabase),
                 ),
             narrativeChecks: narrativeChecks,
             outlineJudge: outlineJudge,
             narrationCheck: narrationCheck,
             explicitModeAllowed: explicitModeAllowed,
             refusalFlags: refusalFlags,
             meaning: meaning,
             logger: logger,
           ),
           ProviderMode.offline => OfflineTurnProvider(
             store: _store(localDatabase, 'Offline recap', offlineSeed, logger),
             seed: offlineSeed ?? 0,
           ),
         },
         mode: mode,
         logger: logger,
         timeouts: timeouts,
       );

  /// A client that plays turns through [provider]; [mode] is what its
  /// diagnostic events report.
  TurnStreamClient.withProvider(
    TurnProvider provider, {
    required this.mode,
    DiagnosticLogger? logger,
    this.timeouts = NetworkTimeouts.standard,
  }) : _provider = provider,
       _logger = logger ?? const DiagnosticLogger();

  static LocalTurnStore? _store(
    LocalDatabaseApi? database,
    String recapLabel,
    int? seed,
    DiagnosticLogger? logger,
  ) => database == null
      ? null
      : LocalTurnStore(
          database,
          recapLabel: recapLabel,
          recapSeed: seed ?? 0,
          logger: logger,
        );

  final ProviderMode mode;

  /// The network timeouts turns are played with; the conversation takes
  /// its own limit, [NetworkTimeouts.turnSilence], from here.
  final NetworkTimeouts timeouts;
  final TurnProvider _provider;
  final DiagnosticLogger _logger;

  /// The reference of the last turn: the ID of the turn that was saved, or
  /// the request ID when none was.
  String? lastRequestId;

  /// Attempts per turn ID in this session, so a retry shows up as one.
  final Map<String, int> _attempts = {};

  /// Streams one turn: its narration and the state outcomes it reports, and
  /// in direct mode the prompt it sent ([TurnPromptSent], never logged).
  ///
  /// Logs one `turn_stream` diagnostic event when the turn ends, however it
  /// ends: completed, failed, timed out, or cancelled because the caller
  /// stopped listening. The event holds the request ID, mode, the model the
  /// turn asked for, outcome, category, HTTP status, attempt number and
  /// duration, and no content. For a campaign's opening turn ([opening]), it
  /// also records where the opening came from.
  Stream<TurnEvent> streamTurnEvents({
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
    Future<void>? abortTrigger,
  }) async* {
    final trace = TurnTrace(newRequestId());
    final attempt = turnId == null
        ? 1
        : _attempts.update(turnId, (count) => count + 1, ifAbsent: () => 1);
    final stopwatch = Stopwatch()..start();
    var outcome = 'cancelled';
    String? category;
    String? errorType;
    // Kept current while the turn runs: a caller that gives up on a slow turn
    // reports this turn's reference, not the previous one's.
    lastRequestId = trace.requestId;
    try {
      await for (final event in _provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: playerInput,
        turnId: turnId,
        opening: opening,
        abortTrigger: abortTrigger,
      )) {
        if (event is TurnActivity) {
          trace.activity++;
        } else {
          trace.events++;
        }
        lastRequestId = trace.savedTurnId ?? trace.requestId;
        yield event;
      }
      outcome = 'ok';
    } on TurnStreamException catch (error) {
      // A request stopped by [abortTrigger] is a cancelled turn (#526).
      outcome = error.code == turnAbortedCode ? 'cancelled' : 'error';
      category = error.code;
      trace.httpStatus ??= error.httpStatus;
      rethrow;
    } on TimeoutException {
      outcome = 'timeout';
      category = 'stream_idle_timeout';
      rethrow;
    } catch (error) {
      outcome = 'error';
      category = 'client_unexpected';
      errorType = error.runtimeType.toString();
      rethrow;
    } finally {
      lastRequestId = trace.savedTurnId ?? trace.requestId;
      _logger.event('turn_stream', {
        'request_id': trace.requestId,
        // Which reply this was, for a report of it (#656).
        if (trace.savedTurnId != null) 'turn_id': trace.savedTurnId,
        'operation': 'turn',
        'provider_mode': mode.name,
        'model': trace.model,
        'provider': trace.provider,
        'outcome': outcome,
        'category': category,
        'http_status': trace.httpStatus,
        'attempt': attempt,
        'retry': attempt > 1,
        'replayed': trace.replayed,
        'chunks': trace.events,
        'activity_events': trace.activity,
        'beat_advanced': trace.beatAdvanced,
        'beat_proposals_rejected': trace.beatProposalsRejected,
        'proposal_envelopes_rejected': trace.proposalEnvelopesRejected,
        'npc_proposals_rejected': trace.npcProposalsRejected,
        'facts_recorded': trace.factsRecorded,
        'fact_proposals_rejected': trace.factProposalsRejected,
        'continuity_warnings': trace.continuityWarnings,
        'continuity_warnings_rejected': trace.continuityWarningsRejected,
        // Counts and fixed words only: a place's name may come from the
        // model. A proposal type is logged only as a short sanitised word.
        'places_created': trace.placesCreated,
        'places_updated': trace.placesUpdated,
        'location_proposals_rejected': trace.locationProposalsRejected,
        'location_parts_dropped': trace.locationPartsDropped,
        'location_contradictions': trace.locationContradictions,
        'moved': trace.moved,
        'move_proposals_rejected': trace.moveProposalsRejected,
        'reply_format': trace.replyFormat,
        'reply_repairs': trace.replyRepairs,
        'reply_problem': trace.replyProblem,
        'proposals_read': trace.proposalsRead,
        'location_proposals_read': trace.locationProposalsRead,
        'move_proposals_read': trace.moveProposalsRead,
        'unknown_proposal_types': trace.unknownProposalTypes,
        'location_rejection_reasons': trace.locationRejectionReasons,
        'location_drop_reasons': trace.locationDropReasons,
        'mechanical_rejection_reasons': trace.mechanicalRejectionReasons,
        'npc_rejection_reasons': trace.npcRejectionReasons,
        'cast_activity_rejection_reasons': trace.castActivityRejectionReasons,
        'fact_rejection_reasons': trace.factRejectionReasons,
        'location_repairs': trace.locationRepairs,
        'move_rejection_reasons': trace.moveRejectionReasons,
        'move_repairs': trace.moveRepairs,
        'relationship_status_rejection_reason':
            trace.relationshipStatusRejectionReason,
        'check_rolled': trace.checkRolled,
        'mechanical_applied': trace.mechanicalApplied,
        'mechanical_rejected': trace.mechanicalRejected,
        'opening_drawn': trace.openingDrawn,
        'opening_idea_ms': trace.openingIdeaMilliseconds,
        'opening_idea_failed': trace.openingIdeaFailed,
        'overused_wordings': trace.overusedWordings,
        'stock_names_said': trace.stockNamesSaid,
        'encounter': trace.encounter,
        'foes': trace.foes,
        'fight_ended': trace.fightEnded,
        'attacks_rolled': trace.attacksRolled,
        'inspiration_given': trace.inspirationGiven,
        'concentration': trace.concentration,
        'held_bonuses_rolled': trace.heldBonusesRolled,
        'fight_rejection_reasons': trace.fightRejectionReasons,
        'hazards_set': trace.hazardsSet,
        'hazard_met': trace.hazardMet,
        'hazard_rejection_reasons': trace.hazardRejectionReasons,
        'features_set': trace.featuresSet,
        'features_opened': trace.featuresOpened,
        'feature_tried': trace.featureTried,
        'obstacle': trace.obstacle,
        'feature_rejection_reasons': trace.featureRejectionReasons,
        'check_decision_unreadable': trace.checkDecisionUnreadable,
        'check_actor_unknown': trace.checkActorUnknown,
        'check_actor_down': trace.checkActorDown,
        'check_cut_off': trace.checkCutOff,
        'check_retried': trace.checkRetried,
        'check_provider': trace.checkProvider,
        'check_model': trace.checkModel,
        'duration_ms': stopwatch.elapsedMilliseconds,
        'error_type': ?errorType,
        if (trace.opening != null) 'opening': trace.opening,
        if (trace.cutOff) 'cut_off': true,
        // A reply with no JSON object, and whether its updates were
        // recovered (#694).
        if (trace.objectMissing) ...{
          'object_missing': true,
          'updates_recovered': trace.updatesRecovered,
        },
        // Provider IDs and fixed words only (#448): never a key or text.
        'transient_retries': trace.transientRetries,
        // What each request was for and the host that served it, and the
        // ones that failed (#1162): fixed words, codes and host names.
        'requests': TurnTrace.joinedInOrder(trace.requests),
        'request_failures': TurnTrace.joinedInOrder(trace.requestFailures),
        if (trace.limit != null) ...{
          'limit': trace.limit,
          'limit_provider': trace.limitProvider,
          'retry_after_s': trace.retryAfterSeconds,
        },
        // Fitting the prompt to the model's context (#531): token counts
        // only.
        if (trace.contextLength != null) ...{
          'context_length': trace.contextLength,
          'prompt_tokens_estimate': trace.promptTokensEstimate,
        },
        if (trace.outputTokensLowered != null)
          'output_tokens_lowered': trace.outputTokensLowered,
        if (trace.historyBudgetShrunk != null)
          'history_budget_shrunk': trace.historyBudgetShrunk,
        if (trace.examplesDropped) 'examples_dropped': true,
        // A limit (#448), or a failure that may clear (#530).
        if (trace.backup != null) ...{
          'backup': trace.backup,
          'backup_reason': trace.backupReason,
          'backup_provider': trace.backupProvider,
        },
        // A model refused the turn (#699).
        if (trace.refusedProvider != null) ...{
          'refused_provider': trace.refusedProvider,
          'refused_model': trace.refusedModel,
        },
      }, level: outcome == 'ok' ? 'info' : 'warning');
    }
  }

  /// What each story summary request (#475) used, for the session cost.
  /// Only direct mode makes them.
  Stream<StorySummaryUsage> get storySummaryUsage => switch (_provider) {
    final DirectTurnProvider direct => direct.storySummaryUsage,
    _ => const Stream.empty(),
  };

  Future<List<TurnRecord>> loadTurns(String campaignId) =>
      _provider.loadTurns(campaignId);

  Future<String> loadRecap(String campaignId) =>
      _provider.loadRecap(campaignId);

  /// Where the campaign is in its approved outline, or null.
  Future<CurrentScene?> loadScene(String campaignId) =>
      _provider.loadScene(campaignId);

  /// The name of the place the campaign is at, or null.
  Future<String?> loadPlace(String campaignId) =>
      _provider.loadPlace(campaignId);

  /// The hit points and conditions worth showing, one line a character.
  Future<List<String>> loadStatus(String campaignId) =>
      _provider.loadStatus(campaignId);

  /// Whether the latest turn can be undone or regenerated (#546).
  Future<bool> canUndoLastTurn(String campaignId) =>
      _provider.canUndoLastTurn(campaignId);

  /// Undoes the latest turn (#546); returns it, or null when there was
  /// nothing to undo.
  Future<TurnRecord?> undoLastTurn(String campaignId) =>
      _provider.undoLastTurn(campaignId);

  /// What the player can use before a turn (#1317), or null when nothing.
  Future<UseMenu?> loadUses(String campaignId) async => switch (_provider) {
    final UsesProvider provider => provider.loadUses(campaignId),
    _ => null,
  };

  /// The saved player characters who could take over (#1330).
  Future<List<({String id, String name})>> newcomers(String campaignId) async =>
      switch (_provider) {
        final UsesProvider provider => provider.newcomers(campaignId),
        _ => const [],
      };

  /// Carries on as [characterId] after a death (#1330).
  Future<void> playAs(String campaignId, String characterId) async {
    if (_provider case final UsesProvider provider) {
      await provider.playAs(campaignId, characterId);
    }
  }

  /// The campaign's shop (#1344), or null when there is none now.
  Future<ShopView?> loadShop(String campaignId) async => switch (_provider) {
    final ShopProvider provider => provider.loadShop(campaignId),
    _ => null,
  };

  /// Buys or sells in the campaign's shop (#1344).
  Future<ShopView?> shopTrade(
    String campaignId, {
    String? buy,
    String? sell,
  }) async => switch (_provider) {
    final ShopProvider provider => provider.shopTrade(
      campaignId,
      buy: buy,
      sell: sell,
    ),
    _ => null,
  };

  /// What the turn [turnId] uses (#1317).
  void chooseUse(String turnId, ItemUse? use) {
    if (_provider case final UsesProvider provider) {
      provider.chooseUse(turnId, use);
    }
  }
}
