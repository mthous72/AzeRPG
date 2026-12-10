/// Where a campaign is in its approved outline, as the player is shown it.
class CurrentScene {
  const CurrentScene({required this.title, required this.objective});

  /// The active scene's title.
  final String title;

  /// What the active beat should achieve, or the scene's own objective
  /// when the beat has none. May be empty.
  final String objective;

  @override
  bool operator ==(Object other) =>
      other is CurrentScene &&
      other.title == title &&
      other.objective == objective;

  @override
  int get hashCode => Object.hash(title, objective);

  @override
  String toString() => 'CurrentScene($title, $objective)';
}
