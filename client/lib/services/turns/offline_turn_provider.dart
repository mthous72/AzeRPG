import 'dart:math';

import '../ids.dart';
import '../local_recap.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

/// Deterministic turns made on the device, with no network, and kept in the
/// local database.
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
    if (turnId != null) {
      // The turn is saved before it streams, so a retry after an interruption
      // finds it here and replays it instead of saving it a second time.
      final saved = LocalTurnStore.findById(existing, turnId);
      if (saved != null) {
        trace
          ..savedTurnId = turnId
          ..replayed = true;
        yield TurnEvent.narration(saved['narration'] as String? ?? '');
        return;
      }
    }
    final id = turnId ?? newRequestId();
    final random = Random(seed + existing.length);
    final narration = 'Offline turn ${existing.length + 1}: '
        '${_responses[random.nextInt(_responses.length)]} to "$playerInput".';
    await store.saveTurn(
      campaignId: campaignId,
      existing: existing,
      id: id,
      playerInput: playerInput,
      narration: narration,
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
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async =>
      await _store?.listTurns(campaignId) ?? const [];

  @override
  Future<String> loadRecap(String campaignId) async =>
      await _store?.loadRecap(campaignId) ?? LocalRecap.empty;
}
