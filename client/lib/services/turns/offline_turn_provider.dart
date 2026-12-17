import 'dart:convert';
import 'dart:math';

import '../../engine/engine.dart' show cutText;
import '../ids.dart';
import '../local_recap.dart';
import 'campaign_opening.dart';
import 'device_turn_engine.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

/// Deterministic turns made on the device, with no network, and kept in the
/// local database.
///
/// A turn runs through the engine as a direct turn does, with a templated
/// narration in place of a model's reply. The narration carries no
/// proposals, so the campaign's engine state stays as it is.
///
/// A campaign's opening turn is the primary NPC card's greeting, or else a
/// template built from the premise, the opening hook and the characters'
/// names (see `templateOpening`).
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
    bool opening = false,
    Future<void>? abortTrigger,
  }) async* {
    final store = _store;
    if (store == null) {
      throw const TurnStreamException(
        'Offline storage is not available',
        code: 'storage_unavailable',
      );
    }
    final existing = await store.listTurns(campaignId);
    // The turn is saved before it streams, so a retry after an interruption
    // finds it here and replays it instead of saving it a second time.
    if (store.replay(trace, existing, turnId) case final saved?) {
      yield saved;
      return;
    }
    // A campaign that has begun gets no second opening.
    if (opening && existing.isNotEmpty) return;
    final engine = DeviceTurnEngine(store);
    final context = await engine.loadTurn(campaignId, trace);
    // A game master who sends nothing continues the story (#780).
    playerInput = DeviceTurnEngine.turnInput(context, playerInput);
    final id = turnId ?? newRequestId();
    final String narration;
    if (opening) {
      final parts = await engine.openingContext(context, trace);
      final greeting = parts.cardGreeting;
      narration =
          greeting ??
          (parts.gameMaster
              ? gameMasterTemplateOpening(
                  npcName: parts.npcName,
                  premise: parts.premise,
                  hook: parts.hook,
                )
              : templateOpening(
                  userName: parts.userName,
                  npcName: parts.npcName,
                  premise: parts.premise,
                  hook: parts.hook,
                ));
      await engine.save(
        context: context,
        existing: existing,
        id: id,
        playerInput: '',
        // As JSON, so text that starts with "{" is not read as a reply.
        raw: jsonEncode({'narration': narration, 'proposals': []}),
        shown: narration,
        trace: trace,
        opening: greeting != null ? OpeningSource.card : OpeningSource.template,
      );
    } else {
      final random = Random(seed + existing.length);
      narration =
          'Offline turn ${existing.length + 1}: '
          '${_responses[random.nextInt(_responses.length)]} to "$playerInput".';
      await engine.save(
        context: context,
        existing: existing,
        id: id,
        playerInput: playerInput,
        // As JSON, so a player's input that holds `{"narration"` is not
        // read as a reply (#407).
        raw: jsonEncode({'narration': narration, 'proposals': []}),
        shown: narration,
        trace: trace,
      );
    }
    trace.savedTurnId = id;
    final half = cutText(narration, narration.length ~/ 2);
    for (final chunk in [half, narration.substring(half.length)]) {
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
