import 'dart:math';

import '../ids.dart';
import '../local_recap.dart';
import 'device_turn_engine.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

/// Deterministic turns made on the device, with no network, and kept in the
/// local database.
///
/// A turn runs through the engine as a direct turn does, with a templated
/// narration in place of a model's reply. The narration carries no
/// proposals, so the campaign's engine state stays as it is.
class OfflineTurnProvider implements TurnProvider {
  OfflineTurnProvider({LocalTurnStore? store, this.seed = 0}) : _store = store;

  final LocalTurnStore? _store;

  /// Picks the narration; the same seed and history give the same turn.
  final int seed;

  static const _responses = [
    'the world responds with a cautious silence',
    'a new path opens beyond the familiar road',
    'an unexpected ally answers from the shadows',
  ];

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    final store = _store;
    if (store == null) {
      throw const TurnStreamException('Offline storage is not available',
          code: 'storage_unavailable');
    }
    final existing = await store.listTurns(campaignId);
    // The turn is saved before it streams, so a retry after an interruption
    // finds it here and replays it instead of saving it a second time.
    if (store.replay(trace, existing, turnId) case final saved?) {
      yield saved;
      return;
    }
    final engine = DeviceTurnEngine(store);
    final campaign = await engine.loadCampaign(campaignId, trace);
    final id = turnId ?? newRequestId();
    final random = Random(seed + existing.length);
    final narration = 'Offline turn ${existing.length + 1}: '
        '${_responses[random.nextInt(_responses.length)]} to "$playerInput".';
    await engine.save(
      campaign: campaign,
      existing: existing,
      id: id,
      playerInput: playerInput,
      raw: narration,
      shown: narration,
      trace: trace,
    );
    trace.savedTurnId = id;
    for (final chunk in [
      narration.substring(0, narration.length ~/ 2),
      narration.substring(narration.length ~/ 2)
    ]) {
      yield TurnEvent.narration(chunk);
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
  Future<List<String>> loadStatus(String campaignId) async => switch (_store) {
        final store? => DeviceTurnEngine(store).status(campaignId),
        null => const [],
      };
}
