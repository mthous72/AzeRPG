import 'dart:math';

final _random = Random();

/// A short, unique ID the backend accepts as `X-Request-ID`. Local providers
/// use one as a new turn's ID.
String newRequestId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
    '${_random.nextInt(1 << 32).toRadixString(36)}';

/// What a turn stream sends: narration text, or a summary of the state
/// changes the turn made.
sealed class TurnEvent {
  const TurnEvent();

  const factory TurnEvent.narration(String text) = TurnNarration;
  const factory TurnEvent.stateOutcome(String summary) = TurnStateOutcome;
}

/// A piece of the turn's narration.
final class TurnNarration extends TurnEvent {
  const TurnNarration(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is TurnNarration && other.text == text;

  @override
  int get hashCode => Object.hash(TurnNarration, text);

  @override
  String toString() => 'TurnNarration($text)';
}

/// The state changes a turn made, summarized for the player.
final class TurnStateOutcome extends TurnEvent {
  const TurnStateOutcome(this.summary);

  final String summary;

  @override
  bool operator ==(Object other) =>
      other is TurnStateOutcome && other.summary == summary;

  @override
  int get hashCode => Object.hash(TurnStateOutcome, summary);

  @override
  String toString() => 'TurnStateOutcome($summary)';
}

class TurnStreamException implements Exception {
  const TurnStreamException(this.message,
      {this.requestId, this.code = 'turn_failed', this.httpStatus});

  /// Safe to show the player.
  final String message;
  final String? requestId;

  /// A stable category for diagnostics. Backend failures keep the backend's
  /// error code; see docs/operations/observability.md.
  final String code;
  final int? httpStatus;
  @override
  String toString() => 'TurnStreamException: $message';
}

/// What one turn's diagnostic event needs from the provider that ran it.
class TurnTrace {
  TurnTrace(this.requestId);

  /// The ID logged for the turn and sent to the backend as `X-Request-ID`.
  /// The backend may replace it with the one it used.
  String requestId;

  /// The ID of the turn a local provider saved or replayed. The player is
  /// shown it as the turn's reference.
  String? savedTurnId;

  int? httpStatus;
  int events = 0;
  bool replayed = false;
}

/// Where one provider mode's turns are generated and kept.
abstract interface class TurnProvider {
  /// Plays one turn. [turnId] identifies a retry of an earlier attempt, so a
  /// turn that was already saved is replayed rather than played again.
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
  });

  Future<List<Map<String, dynamic>>> loadTurns(String campaignId);

  Future<String> loadRecap(String campaignId);
}
