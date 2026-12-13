import '../local_database.dart';

/// The story text size steps on the play screen (#418), in percent of the
/// system text size. 100 is the system size.
abstract final class StoryTextSize {
  static const steps = [80, 90, 100, 110, 125, 150, 175, 200];
  static const standard = 100;

  /// The next step up, or [percent] when it is the largest. A value
  /// between steps moves to the nearest step above it.
  static int larger(int percent) {
    for (final step in steps) {
      if (step > percent) return step;
    }
    return percent > steps.last ? steps.last : percent;
  }

  /// The next step down, or [percent] when it is the smallest. A value
  /// between steps moves to the nearest step below it.
  static int smaller(int percent) {
    for (final step in steps.reversed) {
      if (step < percent) return step;
    }
    return percent < steps.first ? steps.first : percent;
  }
}

/// The story text size on the play screen: one setting of this device,
/// used by every campaign. It is kept in the local database's settings,
/// so it survives a restart. It is not part of any campaign: a campaign
/// export does not carry it (a full backup does, #560), and deleting a
/// campaign keeps it.
class StoryTextSizeStore {
  StoryTextSizeStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'story_text_size';

  /// The saved step. [StoryTextSize.standard] when nothing is saved, or
  /// when what is saved is not one of [StoryTextSize.steps].
  Future<int> load() async {
    final Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } on TypeError {
      return StoryTextSize.standard;
    } on FormatException {
      return StoryTextSize.standard;
    }
    return stored is int && StoryTextSize.steps.contains(stored)
        ? stored
        : StoryTextSize.standard;
  }

  /// Saves [percent], which must be one of [StoryTextSize.steps].
  Future<void> save(int percent) {
    assert(StoryTextSize.steps.contains(percent));
    return _database.putSetting(key, percent);
  }
}
