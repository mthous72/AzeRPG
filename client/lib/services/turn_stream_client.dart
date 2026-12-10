import 'dart:async';

import 'package:http/http.dart' as http;

import 'diagnostic_logger.dart';
import 'ids.dart';
import 'local_database.dart';
import 'network_timeouts.dart';
import 'openrouter_client.dart';
import 'provider_mode.dart';
import 'secure_key_store.dart';
import 'sx5/sx5_loader.dart';
import 'turns/backend_turn_provider.dart';
import 'turns/direct_turn_provider.dart';
import 'turns/local_turn_store.dart';
import 'turns/offline_turn_provider.dart';
import 'turns/turn_provider.dart';

export 'turns/turn_provider.dart'
    show
        TurnEvent,
        TurnNarration,
        TurnRecord,
        TurnStateOutcome,
        TurnStreamException;
export 'network_timeouts.dart' show NetworkTimeouts;

/// Plays turns through the [TurnProvider] for one [ProviderMode], and logs
/// one diagnostic event per turn.
class TurnStreamClient {
  /// A client for [mode]. Backend mode talks to [baseUrl] and sends the key
  /// in [keyStore]; offline and direct modes keep turns in [localDatabase];
  /// direct mode streams from [openRouterClient], and downloads the SX-5
  /// framework with [httpClient] unless [sx5Loader] is given. With
  /// [narrativeChecks], a direct turn first asks the model whether the
  /// action needs a check.
  TurnStreamClient({
    required String baseUrl,
    http.Client? httpClient,
    DiagnosticLogger? logger,
    ProviderMode mode = ProviderMode.backend,
    SecureKeyStore? keyStore,
    LocalDatabase? localDatabase,
    OpenRouterClient? openRouterClient,
    int? offlineSeed,
    Sx5Loader? sx5Loader,
    bool narrativeChecks = false,
    NetworkTimeouts timeouts = NetworkTimeouts.standard,
  }) : this.withProvider(
          switch (mode) {
            ProviderMode.backend => BackendTurnProvider(
                baseUrl: baseUrl,
                httpClient: httpClient ?? http.Client(),
                keyStore: keyStore,
                timeouts: timeouts,
              ),
            ProviderMode.direct => DirectTurnProvider(
                store: _store(localDatabase, 'Recap', offlineSeed, logger),
                openRouter: openRouterClient,
                sx5: sx5Loader ??
                    Sx5Loader(
                      httpClient: httpClient,
                      cache: localDatabase == null
                          ? null
                          : LocalSettingsRepository(localDatabase),
                    ),
                narrativeChecks: narrativeChecks,
              ),
            ProviderMode.offline => OfflineTurnProvider(
                store:
                    _store(localDatabase, 'Offline recap', offlineSeed, logger),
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
  })  : _provider = provider,
        _logger = logger ?? const DiagnosticLogger();

  static LocalTurnStore? _store(LocalDatabase? database, String recapLabel,
          int? seed, DiagnosticLogger? logger) =>
      database == null
          ? null
          : LocalTurnStore(database,
              recapLabel: recapLabel, recapSeed: seed ?? 0, logger: logger);

  final ProviderMode mode;

  /// The network timeouts turns are played with; the conversation takes
  /// its own limit, [NetworkTimeouts.turnSilence], from here.
  final NetworkTimeouts timeouts;
  final TurnProvider _provider;
  final DiagnosticLogger _logger;

  /// The reference of the last turn: the backend's request ID, or the ID of
  /// the turn a local provider saved.
  String? lastRequestId;

  /// Attempts per turn ID in this session, so a retry shows up as one.
  final Map<String, int> _attempts = {};

  /// Streams one turn: its narration and the state outcomes it reports.
  ///
  /// Logs one `turn_stream` diagnostic event when the turn ends, however it
  /// ends: completed, failed, timed out, or cancelled because the caller
  /// stopped listening. The event holds the request ID, mode, outcome,
  /// category, HTTP status, attempt number and duration, and no content.
  Stream<TurnEvent> streamTurnEvents({
    required String campaignId,
    required String playerInput,
    String? turnId,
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
      await for (final event in _provider.stream(trace,
          campaignId: campaignId, playerInput: playerInput, turnId: turnId)) {
        trace.events++;
        lastRequestId = trace.savedTurnId ?? trace.requestId;
        yield event;
      }
      outcome = 'ok';
    } on TurnStreamException catch (error) {
      outcome = 'error';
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
      _logger.event(
        'turn_stream',
        {
          'request_id': trace.requestId,
          'operation': 'turn',
          'provider_mode': mode.name,
          'outcome': outcome,
          'category': category,
          'http_status': trace.httpStatus,
          'attempt': attempt,
          'retry': attempt > 1,
          'replayed': trace.replayed,
          'chunks': trace.events,
          'beat_advanced': trace.beatAdvanced,
          'beat_proposals_rejected': trace.beatProposalsRejected,
          'facts_recorded': trace.factsRecorded,
          'fact_proposals_rejected': trace.factProposalsRejected,
          'continuity_warnings': trace.continuityWarnings,
          'continuity_warnings_rejected': trace.continuityWarningsRejected,
          'check_rolled': trace.checkRolled,
          'mechanical_applied': trace.mechanicalApplied,
          'mechanical_rejected': trace.mechanicalRejected,
          'check_decision_unreadable': trace.checkDecisionUnreadable,
          'duration_ms': stopwatch.elapsedMilliseconds,
          if (errorType != null) 'error_type': errorType,
        },
        level: outcome == 'ok' ? 'info' : 'warning',
      );
    }
  }

  Future<List<TurnRecord>> loadTurns(String campaignId) =>
      _provider.loadTurns(campaignId);

  Future<String> loadRecap(String campaignId) =>
      _provider.loadRecap(campaignId);

  /// Where the campaign is in its approved outline, or null.
  Future<CurrentScene?> loadScene(String campaignId) =>
      _provider.loadScene(campaignId);

  /// The hit points and conditions worth showing, one line a character.
  Future<List<String>> loadStatus(String campaignId) =>
      _provider.loadStatus(campaignId);
}
