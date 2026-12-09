import '../direct_turn_prompt.dart';
import '../ids.dart';
import '../local_recap.dart';
import '../openrouter_client.dart';
import '../sx5/sx5_loader.dart';
import 'local_turn_store.dart';
import 'turn_provider.dart';

/// Turns streamed straight from OpenRouter with the stored key and kept in
/// the local database. A failed or cut-off reply saves nothing. Every turn
/// carries the SX-5 framework: when it cannot be loaded, the turn fails and
/// nothing is sent.
class DirectTurnProvider implements TurnProvider {
  DirectTurnProvider({
    LocalTurnStore? store,
    OpenRouterClient? openRouter,
    Sx5Loader? sx5,
  })  : _store = store,
        _openRouter = openRouter,
        _sx5 = sx5 ?? Sx5Loader();

  final LocalTurnStore? _store;
  final OpenRouterClient? _openRouter;
  final Sx5Loader _sx5;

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
    // A retry of a turn that already finished replays it instead of
    // generating (and paying for) a second reply.
    if (store.replay(trace, existing, turnId) case final saved?) {
      yield saved;
      return;
    }
    final Sx5Framework sx5;
    try {
      sx5 = await _sx5.load();
    } on Sx5Exception catch (error) {
      throw TurnStreamException(error.message,
          requestId: trace.requestId, code: Sx5Exception.code);
    }
    final campaign = await store.campaign(campaignId) ?? const {};
    final prompt = DirectTurnPrompt.build(
      campaign: campaign,
      userCharacter: await store.character(campaign['user_character_id']),
      primaryNpc: await store.character(campaign['primary_npc_id']),
      history: [for (final turn in existing) TurnRecord.fromJson(turn)],
      playerInput: playerInput,
      sx5Instructions: sx5.instructions,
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
  Future<List<TurnRecord>> loadTurns(String campaignId) async => [
        for (final turn in await _store?.listTurns(campaignId) ?? const [])
          TurnRecord.fromJson(turn)
      ];

  @override
  Future<String> loadRecap(String campaignId) async =>
      await _store?.loadRecap(campaignId) ?? LocalRecap.empty;
}
