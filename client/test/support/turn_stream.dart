import 'package:azerpg_client/services/turn_stream_client.dart';

/// Narration-only turns, for tests that do not look at state outcomes.
extension NarrationStream on TurnStreamClient {
  /// Streams one turn's narration, without its state outcomes.
  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) =>
      streamTurnEvents(
            campaignId: campaignId,
            playerInput: playerInput,
            turnId: turnId,
          )
          .where((event) => event is TurnNarration)
          .map((event) => (event as TurnNarration).text);
}
