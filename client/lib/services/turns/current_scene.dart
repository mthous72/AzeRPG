/// A suggestion offered when a scene has stalled: several turns were
/// played on one beat without the beat finishing. It is advice only; the
/// player may ignore or dismiss it, and it changes nothing by itself.
class PacingPrompt {
  const PacingPrompt({required this.beatId, required this.message});

  /// The stalled beat. A dismissed prompt stays away until play reaches
  /// another beat.
  final String beatId;

  /// The suggestion, in words the player may see.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is PacingPrompt &&
      other.beatId == beatId &&
      other.message == message;

  @override
  int get hashCode => Object.hash(beatId, message);

  @override
  String toString() => 'PacingPrompt($beatId, $message)';
}

/// Where a campaign is in its approved outline, as the player is shown it.
class CurrentScene {
  const CurrentScene({
    required this.title,
    required this.objective,
    this.pacing,
  });

  /// The active scene's title.
  final String title;

  /// What the active beat should achieve, or the scene's own objective
  /// when the beat has none. May be empty.
  final String objective;

  /// A suggestion for a stalled scene, or null when it is not stalled.
  final PacingPrompt? pacing;

  @override
  bool operator ==(Object other) =>
      other is CurrentScene &&
      other.title == title &&
      other.objective == objective &&
      other.pacing == pacing;

  @override
  int get hashCode => Object.hash(title, objective, pacing);

  @override
  String toString() => 'CurrentScene($title, $objective, $pacing)';
}
