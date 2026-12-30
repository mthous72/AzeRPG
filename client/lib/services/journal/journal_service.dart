import '../../engine/engine.dart';
import '../campaigns/campaign_row_repository.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import '../settings/director_mode_store.dart';
import '../turns/current_place.dart';

/// A campaign's journal could not be shown. [message] is safe to show the
/// player; [code] is the category for diagnostics.
class JournalException implements Exception {
  const JournalException(this.message, {required this.code});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign's journal is stored in a form that cannot be read.
  static const campaignInvalid = 'campaign_invalid';

  final String message;
  final String code;

  @override
  String toString() => 'JournalException($code): $message';
}

/// One turn of a campaign, as its journal tells it.
class JournalItem {
  const JournalItem({
    required this.turnId,
    required this.sequence,
    required this.title,
    required this.summary,
    required this.eventType,
    this.sceneId,
    this.actTitle,
    this.sceneTitle,
    this.beatTitle,
    this.placeName,
    this.placeId,
    this.directorNotes = const [],
  });

  final String turnId;

  /// The turn's number in the campaign, from 1.
  final int sequence;

  /// What the player did.
  final String title;

  /// What happened, as the player was told it.
  final String summary;

  /// See `JournalEventType`.
  final String eventType;

  /// The scene the campaign was at when the turn was played, or null when
  /// it had no outline then or the entry does not say.
  final String? sceneId;

  /// The titles of that act, scene and beat, where the campaign's outlines
  /// still hold them.
  final String? actTitle;
  final String? sceneTitle;
  final String? beatTitle;

  /// The place the turn ended at, when the player may know it.
  final String? placeName;

  /// The ID of the place the turn ended at, or null. Never shown: use
  /// [placeName] for what the player may read.
  final String? placeId;

  /// The director's notes on that scene and beat. Always empty unless the
  /// journal was loaded for the director.
  final List<String> directorNotes;
}

/// Reads a campaign's journal from the local database (ADR-009): one item
/// for each turn, oldest first, which is the campaign's timeline.
///
/// A turn played on this device saves its journal entry with it. A turn
/// saved before that (or by the backend) has none, so its item is made
/// from the turn itself, worded the same way, with no scene or beat.
class JournalService {
  JournalService(LocalDatabaseApi database, {this.env = const EngineEnv()})
    : _database = database,
      _state = EngineStateStore(database),
      directorMode = DirectorModeStore(database);

  /// Each campaign's director mode: whether the journal screen also shows
  /// the director's notes.
  final DirectorModeStore directorMode;

  static const _invalid = JournalException(
    "This campaign's saved data could not be read.",
    code: JournalException.campaignInvalid,
  );

  final LocalDatabaseApi _database;
  final EngineStateStore _state;
  final EngineEnv env;

  /// The journal of [campaignId].
  ///
  /// This is the one place that decides what a reader may see. A journal
  /// entry holds only what the player wrote and was shown, and the titles
  /// of acts, scenes and beats are the player's to read, so all of that is
  /// always given. The director's notes on the scene and beat are given
  /// only when [director] is set.
  ///
  /// Throws a [JournalException]: `campaign_not_found` when the campaign is
  /// not on this device, `campaign_invalid` when a stored entry cannot be
  /// read.
  Future<List<JournalItem>> load(
    String campaignId, {
    bool director = false,
  }) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const JournalException(
        'This campaign is not on this device.',
        code: JournalException.campaignNotFound,
      );
    }
    // A Narrative campaign shows no checks, even ones rolled before.
    final narrative = campaignPlayStyle(campaign) == PlayStyle.narrative;
    final List<JournalEntry> entries;
    try {
      entries = await _state.journal(campaignId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    // The latest entry of each turn; a turn has one.
    final byTurn = {for (final entry in entries) entry.turnId: entry};
    final outline = await _outline(campaignId);
    final places = await _places(campaignId);
    final turns = [
      for (final turn in await _database.listCampaignItems('turns', campaignId))
        if (turn['id'] is String && turn['sequence'] is int) turn,
    ]..sort((a, b) => (a['sequence'] as int).compareTo(b['sequence'] as int));
    return [
      for (final turn in turns)
        _item(
          turn,
          byTurn[turn['id']],
          outline,
          places,
          director: director,
          narrative: narrative,
        ),
    ];
  }

  /// The promises and plans [campaignId]'s story has made (#1152), oldest
  /// first, with the story's clock their times are told from. The story said
  /// each aloud, so none is the director's alone.
  Future<({List<Commitment> list, WorldClock clock})> commitments(
    String campaignId,
  ) async {
    final campaign = await _database.get('campaigns', campaignId);
    final turns = await LocalTurnRepository(_database)
        .listForCampaign(campaignId);
    return (
      list: savedCommitments(turns, removed: campaign?[removedCommitmentsKey]),
      clock: savedWorldClock(turns),
    );
  }

  /// Removes [commitment] from [campaignId], as the player asked: later
  /// prompts do not hold it, and the story does not make it again.
  Future<void> removeCommitment(String campaignId, Commitment commitment) =>
      CampaignRowRepository(_database).update(
        campaignId,
        (campaign) => {
          ...campaign,
          removedCommitmentsKey: [
            if (campaign[removedCommitmentsKey] case final List<Object?> gone)
              ...gone,
            commitmentRemoval(commitment),
          ],
        },
        notFound: () => const JournalException(
          'This campaign is not on this device.',
          code: JournalException.campaignNotFound,
        ),
      );

  JournalItem _item(
    Map<String, dynamic> turn,
    JournalEntry? entry,
    _Outline outline,
    Map<String, Location> places, {
    required bool director,
    required bool narrative,
  }) {
    final eventType = entry?.eventType ?? JournalEventType.narrative;
    final scene = outline.scenes[entry?.sceneId];
    final beat = outline.beats[entry?.beatId];
    final place = places[turn[placeKey]];
    return JournalItem(
      turnId: turn['id'] as String,
      sequence: turn['sequence'] as int,
      title: entry?.title ?? _title(jsonText(turn['player_input'])),
      summary:
          entry?.summary ??
          _summary(stripSpeakerTags(jsonText(turn['narration']))),
      eventType: narrative && eventType == JournalEventType.ruleResolution
          ? JournalEventType.narrative
          : eventType,
      sceneId: entry?.sceneId,
      actTitle: outline.acts[entry?.actId]?.title,
      sceneTitle: scene?.title,
      beatTitle: beat?.title,
      placeName: place != null && place.playerVisible ? place.name : null,
      placeId: switch (turn[placeKey]) {
        final String id when id.isNotEmpty => id,
        _ => null,
      },
      directorNotes: director
          ? [
              ..._directorNotes(scene, beat),
              // What an earlier version drew for the NPCs that turn (#835):
              // the winner is marked >>, never shown to the player.
              for (final line in savedNpcIntentLines(turn['outcomes']))
                'NPC action draw. $line',
              ?savedSceneDangerLine(turn['outcomes']),
              ?savedFightLine(turn['outcomes']),
            ]
          : const [],
    );
  }

  /// The campaign's places by ID. Like the outlines they are extra: places
  /// that cannot be read give none.
  Future<Map<String, Location>> _places(String campaignId) async {
    try {
      return {
        for (final place in await _state.locations(campaignId)) place.id: place,
      };
    } on EngineValueError {
      return const {};
    } on TypeError {
      return const {};
    }
  }

  static List<String> _directorNotes(Scene? scene, Beat? beat) => [
    for (final notes in [scene?.directorNotes, beat?.directorNotes])
      if (notes != null && notes.trim().isNotEmpty) notes.trim(),
  ];

  // Worded as `turnJournalEntry` words a stored entry.
  static String _title(String input) {
    final title = 'Turn: ${input.trim()}';
    return cutText(title, journalTitleMaxLength);
  }

  static String _summary(String narration) {
    final summary = narration.trim();
    if (summary.isEmpty) return journalNoNarration;
    return cutText(summary, journalSummaryMaxLength);
  }

  /// The acts, scenes and beats of every outline version, by ID; a later
  /// version's wording wins. The journal is still worth reading without
  /// them, so outlines that cannot be read give none.
  Future<_Outline> _outline(String campaignId) async {
    final found = _Outline();
    final List<OutlineDraft> outlines;
    try {
      outlines = await _state.outlines(campaignId);
    } on EngineValueError {
      return found;
    } on TypeError {
      return found;
    }
    for (final outline in outlines) {
      for (final act in outline.acts) {
        found.acts[act.id] = act;
      }
      for (final scene in outline.scenes) {
        found.scenes[scene.id] = scene;
      }
      for (final beat in outline.beats) {
        found.beats[beat.id] = beat;
      }
    }
    return found;
  }
}

class _Outline {
  final acts = <String?, Act>{};
  final scenes = <String?, Scene>{};
  final beats = <String?, Beat>{};
}
