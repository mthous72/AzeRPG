import '../../engine/engine.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import '../outlines/outline_service.dart';
import 'campaign_row_repository.dart';

class ArcException implements Exception {
  const ArcException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// Where the story stands once its arc is finished (#1156).
enum ArcStage {
  /// Every beat is finished and the player has not chosen what comes next.
  offered,

  /// The player chose an ending, and the next turn tells it.
  endingNext,

  /// The latest turn told the ending.
  ended,
}

/// Whether every beat of [outline] is finished.
bool arcFinished(OutlineDraft? outline) =>
    outline != null &&
    outline.beats.isNotEmpty &&
    outlinePosition(outline) == null;

/// What [row] records about the arc of outline [version], or null.
({String choice, int after})? _record(Map<String, dynamic>? row, int version) {
  final record = row?[arcEndKey];
  if (record is! Map || record['version'] != version) return null;
  final choice = record['choice'];
  final after = record['after'];
  if (choice is! String || after is! int) return null;
  return (choice: choice, after: after);
}

/// Whether the turn that follows turn [latest] of the campaign stored as
/// [row] tells the ending of the finished [outline].
bool arcEndingDue(
  Map<String, dynamic>? row,
  OutlineDraft? outline,
  int latest,
) {
  if (!arcFinished(outline)) return false;
  final record = _record(row, outline!.version);
  return record != null && record.choice == _ending && record.after == latest;
}

const _ending = 'ending';
const _open = 'open';

/// The highest sequence of [turns], or 0 with none.
int latestSequence(Iterable<Map<String, dynamic>> turns) => turns.fold(
  0,
  (latest, turn) => switch (turn['sequence']) {
    final num at when at > latest => at.toInt(),
    _ => latest,
  },
);

/// What happens when a relationship campaign on this device finishes its
/// arc (#1156): a new chapter, play with no arc, or an ending. Only a
/// player's own relationship story has the choice.
class ArcService {
  ArcService(this._database, this._outlines, {this.env = const EngineEnv()})
    : _rows = CampaignRowRepository(_database);

  final LocalDatabaseApi _database;
  final OutlineService _outlines;
  final CampaignRowRepository _rows;
  final EngineEnv env;

  /// Recorded as the reason for the approval of a new chapter.
  static const chapterReason = 'New chapter.';

  /// Put before the brief of a new chapter.
  static const chapterBrief = 'A new chapter of the same story.';

  static const _gone = ArcException('This campaign is not on this device.');

  /// The finished outline [campaignId] is played by, or null.
  Future<OutlineDraft?> _finished(String campaignId) async {
    final row = await _rows.get(campaignId);
    if (campaignTypeOf(row) != CampaignType.relationship ||
        isGameMasterStory(row)) {
      return null;
    }
    final OutlineDraft? outline;
    try {
      outline = await EngineStateStore(_database).approvedOutline(campaignId);
    } on EngineValueError {
      return null;
    }
    return arcFinished(outline) ? outline : null;
  }

  Future<int> _latest(String campaignId) async =>
      latestSequence(await _database.listCampaignItems('turns', campaignId));

  /// What the play screen offers for [campaignId], or null for nothing.
  Future<ArcStage?> stage(String campaignId) async {
    final outline = await _finished(campaignId);
    if (outline == null) return null;
    final record = _record(await _rows.get(campaignId), outline.version);
    if (record == null) return ArcStage.offered;
    if (record.choice != _ending) return null;
    final latest = await _latest(campaignId);
    if (latest == record.after) return ArcStage.endingNext;
    return latest == record.after + 1 ? ArcStage.ended : null;
  }

  Future<void> _choose(String campaignId, String choice) async {
    final outline = await _finished(campaignId);
    if (outline == null) return;
    final after = await _latest(campaignId);
    await _rows.update(
      campaignId,
      (row) => {
        ...row,
        arcEndKey: {
          'version': outline.version,
          'choice': choice,
          'after': after,
        },
      },
      notFound: () => _gone,
    );
  }

  /// Keeps playing with no arc.
  Future<void> playOn(String campaignId) => _choose(campaignId, _open);

  /// Has the next turn tell the ending.
  Future<void> end(String campaignId) => _choose(campaignId, _ending);

  /// Plans the next arc from how the relationship stands now, with the last
  /// outline's shape, and starts it.
  ///
  /// Throws an [OutlineException] when it cannot be written.
  Future<void> newChapter(String campaignId) async {
    final outline = await _finished(campaignId);
    if (outline == null) return;
    final brief = outline.brief.startsWith(chapterBrief)
        ? outline.brief
        : '$chapterBrief ${outline.brief}'.trim();
    final next = await _outlines.generate(campaignId, {
      'mode': outline.mode,
      'brief': brief,
      'act_count': outline.acts.length,
      'scenes_per_act': _most(outline.acts.map((act) => act.sceneIds.length)),
      'beats_per_scene': _most(outline.scenes.map((s) => s.beatIds.length)),
    });
    await _outlines.review(
      campaignId,
      next.version,
      accept: true,
      reason: chapterReason,
    );
  }

  static int _most(Iterable<int> counts) =>
      counts.fold(1, (most, count) => count > most ? count : most);
}
