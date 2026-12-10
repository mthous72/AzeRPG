/// How long the client waits for the network, in one place.
class NetworkTimeouts {
  const NetworkTimeouts({
    this.openRouter = const Duration(seconds: 30),
    this.turnSilence = const Duration(seconds: 45),
  });

  /// The values the app uses.
  static const standard = NetworkTimeouts();

  /// An OpenRouter response, and the gap between two parts of a streamed
  /// reply, in direct mode and for the key test and character generation.
  final Duration openRouter;

  /// The gap between two events of a turn before the conversation reports
  /// it as timed out, in every mode. It limits the silence between events,
  /// not the length of the turn: a turn that keeps streaming never times out.
  final Duration turnSilence;
}
