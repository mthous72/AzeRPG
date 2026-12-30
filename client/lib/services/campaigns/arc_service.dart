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

/// Whether every beat of [outline] is finished.
bool arcFinished(OutlineDraft? outline) =>
    outline != null &&
    outline.beats.isNotEmpty &&
    outlinePosition(outline) == null;

/// Whether the player of the campaign stored as [row] has chosen to keep
/// playing after the arc of outline [version]. A campaign that chose the
/// ending an earlier build offered counts too (#1457).
bool _chosen(Map<String, dynamic>? row, int version) {
  final record = row?[arcEndKey];
  return record is Map && record['version'] == version;
}

/// What happens when a relationship campaign on this device finishes its
/// arc (#1156): a new chapter, or play with no arc. Only a player's own
/// relationship story has the choice. Nothing ends a story: a player who is
/// done stops playing (#1457).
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

  /// Whether the play screen offers [campaignId] the choice.
  Future<bool> offered(String campaignId) async {
    final outline = await _finished(campaignId);
    return outline != null &&
        !_chosen(await _rows.get(campaignId), outline.version);
  }

  /// Keeps playing with no arc.
  Future<void> playOn(String campaignId) async {
    final outline = await _finished(campaignId);
    if (outline == null) return;
    await _rows.update(
      campaignId,
      (row) => {
        ...row,
        arcEndKey: {'version': outline.version, 'choice': 'open'},
      },
      notFound: () => _gone,
    );
  }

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
