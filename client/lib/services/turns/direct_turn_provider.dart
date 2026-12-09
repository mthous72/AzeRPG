import '../direct_turn_prompt.dart';
import '../ids.dart';
import '../local_recap.dart';
import '../openrouter_client.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

/// Turns streamed straight from OpenRouter with the stored key and kept in
/// the local database. A failed or cut-off reply saves nothing.
class DirectTurnProvider implements TurnProvider {
  DirectTurnProvider({LocalTurnStore? store, OpenRouterClient? openRouter})
      : _store = store,
        _openRouter = openRouter;

  final LocalTurnStore? _store;
  final OpenRouterClient? _openRouter;

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    final store = _store;
    if (store == null) {
      throw TurnStreamException('Local storage is not available',
          requestId: trace.requestId, code: 'storage_unavailable');
    }
    final openRouter = _openRouter;
    if (openRouter == null) {
      throw TurnStreamException('Direct mode is not configured',
          requestId: trace.requestId, code: 'direct_not_configured');
    }
    final existing = await store.listTurns(campaignId);
    if (turnId != null) {
      // A retry of a turn that already finished replays it instead of
      // generating (and paying for) a second reply.
      final saved = LocalTurnStore.findById(existing, turnId);
      if (saved != null) {
        trace
          ..savedTurnId = turnId
          ..replayed = true;
        yield TurnEvent.narration(saved['narration'] as String? ?? '');
        return;
      }
    }
    final campaign = await store.campaign(campaignId) ?? const {};
    final characters = await store.characters();
    final prompt = DirectTurnPrompt.build(
      campaign: campaign,
      userCharacter:
          LocalTurnStore.findById(characters, campaign['user_character_id']),
      primaryNpc:
          LocalTurnStore.findById(characters, campaign['primary_npc_id']),
      history: existing,
      playerInput: playerInput,
    );
    final narration = StringBuffer();
    try {
      await for (final chunk in openRouter.streamGenerate(
        systemPrompt: prompt.systemPrompt,
        userMessage: prompt.userMessage,
        model: prompt.model,
        temperature: prompt.temperature,
        maxOutputTokens: prompt.maxOutputTokens,
      )) {
        narration.write(chunk);
        yield TurnEvent.narration(chunk);
      }
    } on OpenRouterException catch (error) {
      throw TurnStreamException(error.message,
          requestId: trace.requestId,
          code: error.code,
          httpStatus: error.httpStatus);
    }
    if (narration.isEmpty) {
      throw TurnStreamException('OpenRouter returned no narration',
          requestId: trace.requestId, code: 'provider_empty_stream');
    }
    final id = turnId ?? newRequestId();
    await store.saveTurn(
      campaignId: campaignId,
      existing: existing,
      id: id,
      playerInput: playerInput,
      narration: narration.toString(),
    );
    trace.savedTurnId = id;
  }

  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async =>
      await _store?.listTurns(campaignId) ?? const [];

  @override
  Future<String> loadRecap(String campaignId) async =>
      await _store?.loadRecap(campaignId) ?? LocalRecap.empty;
}
