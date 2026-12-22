/// How long the client waits for the network, in one place.
class NetworkTimeouts {
  const NetworkTimeouts({
    this.openRouter = const Duration(seconds: 30),
    this.turnSilence = const Duration(seconds: 45),
    this.localReply = const Duration(minutes: 5),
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

  /// For a model server on this device or the local network, instead of
  /// [openRouter]: it sends nothing while it loads a model or reads the
  /// prompt, which can take minutes (#1017).
  final Duration localReply;
}
