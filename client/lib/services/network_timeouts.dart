/// How long the client waits for the network, in one place.
///
/// Some values depend on each other. [turnSilence] is derived from
/// [turnIdle] so that, in backend mode, the provider closes a stalled turn
/// stream itself before the conversation gives up on it.
class NetworkTimeouts {
  const NetworkTimeouts({
    this.request = const Duration(seconds: 15),
    this.turnStart = const Duration(seconds: 30),
    this.recap = const Duration(seconds: 30),
    this.turnIdle = const Duration(seconds: 40),
    this.openRouter = const Duration(seconds: 30),
  });

  /// The values the app uses.
  static const standard = NetworkTimeouts();

  /// How much longer than [turnIdle] the conversation waits.
  static const turnSilenceMargin = Duration(seconds: 5);

  /// One request to the campaign server: campaigns, characters, snapshots
  /// and the turn history.
  final Duration request;

  /// The campaign server starting a turn stream.
  final Duration turnStart;

  /// A recap from the campaign server, which writes it with the model.
  final Duration recap;

  /// The gap between two parts of a backend turn stream. The provider ends
  /// the HTTP stream when it passes, so a stalled connection is closed.
  final Duration turnIdle;

  /// An OpenRouter response, and the gap between two parts of a streamed
  /// reply, in direct mode and for the key test and character generation.
  final Duration openRouter;

  /// The gap between two events of a turn before the conversation reports
  /// it as timed out, in every mode. It limits the silence between events,
  /// not the length of the turn: a turn that keeps streaming never times out.
  Duration get turnSilence => turnIdle + turnSilenceMargin;
}
