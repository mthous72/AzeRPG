/// A campaign's type: an adventure, planned as a quest, or relationship
/// roleplay, planned as the arc of a relationship.
///
/// The backend has no campaign types (ADR-009: new engine features are
/// built here), so this has no parity fixtures.
library;

import 'errors.dart';
import 'locations.dart';
import 'models.dart';
import 'outline.dart';
import 'outline_position.dart';
import 'relationship_status.dart';
import 'schema.dart';
import 'stall.dart';

/// What a campaign is about.
abstract final class CampaignType {
  /// Acts, scenes and beats with objectives to reach. The default, and
  /// every campaign made before campaign types.
  static const adventure = 'adventure';

  /// The arc of a relationship, such as a friendship, a romance, a rivalry
  /// or family drama. Usually played with the Narrative play style.
  static const relationship = 'relationship';

  static const values = [adventure, relationship];
}

/// Added to a relationship campaign's engine instructions on every turn.
const relationshipInstructions =
    'This is a relationship campaign: the story follows the relationship between the player character and the primary NPC, not a quest. '
    'Play the NPC as a person with their own feelings, boundaries, history and life, who wants things for themselves, '
    'never as a quest giver or a guide. '
    'Favour conversation, small moments and time passing over action and objectives. '
    'Let the NPC\'s trust, feelings and opinions change slowly and believably, through what happens between them, '
    'and let the NPC disagree, hold back or say no.';

/// [relationshipInstructions] for a game master story (#783): the story
/// follows the relationship between [first] and [second], two NPCs, and
/// there is no player character.
String gameMasterRelationshipInstructions(String first, String second) =>
    'This is a relationship story: it follows the relationship between $first and $second, not a quest. '
    'Play both as people with their own feelings, boundaries, history and lives, who want things for themselves. '
    'Favour conversation, small moments and time passing over action and objectives. '
    'Let their trust, feelings and opinions of each other change slowly and believably, through what happens between them, '
    'and let either of them disagree, hold back or say no. '
    'Every other character is part of their world: they may help or hinder the pair, but the story stays about the pair.';

/// [relationshipScoreContract]'s other half for a game master story
/// (#783): how [second] feels about [first] is kept as a campaign fact,
/// since only the primary NPC has a state.
String gameMasterRelationshipReverseContract(String first, String second) =>
    'Their feelings need not match. Keep how $second feels about $first in a "relationship" proposal '
    'from "$second" to "$first", from -1.0 (hostile) to 1.0 (close), changing it in small steps, '
    'and only when what happens between them justifies it.';

/// Added after the beat progress contract in a relationship campaign: when
/// a beat of the relationship's arc is finished.
const relationshipBeatContract =
    'In this campaign a beat is an emotional milestone, such as a first confidence, an argument or a reconciliation. '
    'It is "completed" when the relationship changes the way its objective describes, not when a task is done.';

/// Follows [relationshipBeatContract] while the active beat needs the two to
/// move apart (#1306): the story offers [npcName] and the player a strain,
/// and the player may decline it.
String strainBeatInstructions(String npcName) =>
    'This beat is a strain between them, and it is an offer, not a requirement. '
    'Bring in a reason for it from the story, such as a duty, a differing wish or news from outside, '
    'and let the player\'s action decide what comes of it. '
    'Never make $npcName colder in answer to a kindness.';

/// Follows [relationshipBeatContract] once the active beat has been played for
/// several turns (#1454, see `closesBeat`): [npcName] makes their own side of
/// it plain, and [playerName]'s side stays the player's.
String closingBeatInstructions(String npcName, String playerName) =>
    'This beat has been in play for several turns, so do not put it off again. '
    'In this reply $npcName commits to their own side of the beat\'s objective, in plain words and with one act that shows it, '
    'without waiting for $playerName to speak first. '
    'What $playerName makes of it is left open: never decide it for $playerName.';

/// Added to the outline system message of a relationship campaign.
const relationshipOutlineInstructions =
    'This campaign is relationship roleplay. Plan the arc of the relationship between the player character and '
    'the primary NPC, not a quest: for example meeting, growing trust, a test or conflict, a turning point, and a resolution. '
    'Acts are stages of the relationship. Every beat is an emotional milestone, such as a first confidence, '
    'an argument or a reconciliation, and its objective says how the relationship should change, never a place to reach '
    'or a task to finish. Plan situations that invite those changes, never how the player character feels.';

/// Follows [relationshipOutlineInstructions] when the player character is one
/// of the two, so a turn that goes the wrong way does not finish a beat
/// (#1185). The outline's reply schema asks for the same field.
const relationshipDirectionInstructions =
    'Every beat also has "relationship_direction": "warmer" when only the two growing closer can finish it, '
    '"colder" when only hurt or distance between them can, or "either".';

/// [relationshipOutlineInstructions] for a game master story (#783): the
/// arc of the relationship between [first] and [second].
String gameMasterRelationshipOutlineInstructions(String first, String second) =>
    'This story is about a relationship between two NPCs. Plan the arc of the relationship between $first and '
    '$second, not a quest: for example meeting, growing trust, a test or conflict, a turning point, and a resolution. '
    'Acts are stages of the relationship. Every beat is an emotional milestone, such as a first confidence, '
    'an argument or a reconciliation, and its objective says how the relationship should change, never a place to reach '
    'or a task to finish. There is no player character: plan situations that invite those changes, '
    'and never decide how either of them feels.';

/// Follows [relationshipOutlineInstructions] when the relationship did not
/// start between strangers (#648): where it stands when the story begins,
/// so the arc does not open with a first meeting. Empty for
/// [RelationshipBand.uncertain], so a campaign that starts between
/// strangers is planned as it always was.
String relationshipOutlineStart(String band) {
  final feeling = switch (band) {
    RelationshipBand.hostile => 'is hostile toward',
    RelationshipBand.wary => 'is wary of',
    RelationshipBand.warming => 'is warming to',
    RelationshipBand.close => 'is close to',
    _ => null,
  };
  if (feeling == null) return '';
  return 'The two characters are not strangers: when the story begins, the primary NPC $feeling the player character. '
      'Plan the arc from there: open with what is already between them and their shared history, never a first meeting.';
}

/// What a model is told about a new chapter's arc (#1156): the story has
/// already been played.
const relationshipChapterInstructions =
    'This is a new chapter of a story already played. The two characters '
    'know each other: plan from how the relationship stands now and from '
    'what has happened, never a first meeting, and do not replay what has '
    'already happened.';

/// A stage of the template relationship arc.
typedef _Stage = ({
  String title,
  String purpose,
  String objective,

  /// The generic place the stage's scenes are set at.
  String place,
  List<({String title, String objective, String summary, String direction})>
  beats,
});

const List<_Stage> _arc = [
  (
    title: 'Meeting',
    purpose: 'The two characters meet and form a first impression.',
    objective:
        'Let the characters notice each other and decide what they '
        'make of each other.',
    place: 'The meeting place',
    beats: [
      (
        title: 'A first impression',
        objective: 'The characters form a first impression of each other.',
        summary: 'Someone new comes into your life.',
        direction: BeatDirection.either,
      ),
      (
        title: 'Something in common',
        objective: 'The characters find something they share.',
        summary: 'You find you have something in common.',
        direction: BeatDirection.warmer,
      ),
    ],
  ),
  (
    title: 'Growing trust',
    purpose:
        'The characters spend time together and begin to trust each '
        'other.',
    objective: 'Give the characters time together and room to open up.',
    place: 'A quiet corner',
    beats: [
      (
        title: 'A first confidence',
        objective: 'One of them shares something personal with the other.',
        summary: 'A quiet moment invites honesty.',
        direction: BeatDirection.warmer,
      ),
      (
        title: 'A small kindness',
        objective: 'One of them does something for the other unasked.',
        summary: 'A small gesture says more than words.',
        direction: BeatDirection.warmer,
      ),
    ],
  ),
  (
    title: 'A test',
    purpose: 'Something strains the relationship.',
    objective:
        'Let a disagreement, a secret or an outside pressure test '
        'the relationship.',
    place: 'The crossroads',
    beats: [
      (
        title: 'A disagreement',
        objective:
            'The characters disagree about something that matters to '
            'them.',
        summary: 'Not everything is easy between you.',
        direction: BeatDirection.colder,
      ),
      (
        title: 'Distance',
        objective: 'One of them pulls back, and the other notices.',
        summary: 'Something has come between you.',
        direction: BeatDirection.colder,
      ),
    ],
  ),
  (
    title: 'A turning point',
    purpose: 'The relationship changes for good or for ill.',
    objective:
        'Bring the characters to a moment where the relationship '
        'must change.',
    place: 'The high place',
    beats: [
      (
        title: 'The truth',
        objective: 'Something left unsaid is finally said.',
        summary: 'It is time to be honest.',
        direction: BeatDirection.either,
      ),
      (
        title: 'A choice',
        objective: 'The characters choose what they are to each other.',
        summary: 'What happens next is up to you both.',
        direction: BeatDirection.either,
      ),
    ],
  ),
  (
    title: 'Resolution',
    purpose: 'The relationship settles into what it has become.',
    objective: 'Show what the relationship has become.',
    place: 'The old haunt',
    beats: [
      (
        title: 'A reconciliation',
        objective:
            'The characters make peace with what happened between '
            'them.',
        summary: 'There is a chance to set things right.',
        direction: BeatDirection.warmer,
      ),
      (
        title: 'What comes next',
        objective:
            'The characters look ahead to their future, together or '
            'apart.',
        summary: 'You look ahead.',
        direction: BeatDirection.either,
      ),
    ],
  ),
];

/// The first stage of an arc that starts hostile or wary (#648), in place
/// of "Meeting": the characters already know each other.
const _Stage _sharedHistory = (
  title: 'Shared history',
  purpose:
      'The characters already know each other, and their history '
      'stands between them.',
  objective:
      'Bring up what happened between the characters before the '
      'story began.',
  place: 'The old ground',
  beats: [
    (
      title: 'An old wound',
      objective:
          'Something from their past comes up between the '
          'characters.',
      summary: 'The past is not done with you.',
      direction: BeatDirection.colder,
    ),
    (
      title: 'A reason to stay',
      objective:
          'Something keeps the characters together despite their '
          'history.',
      summary: 'Something keeps you in each other\'s way.',
      direction: BeatDirection.either,
    ),
  ],
);

/// The template arc for a relationship that starts in [band] (see
/// [RelationshipBand]) (#648):
///
/// | Start | Stages |
/// | --- | --- |
/// | Strangers (uncertain) | Meeting, Growing trust, A test, A turning point, Resolution |
/// | Warming | Growing trust, A test, A turning point, Resolution |
/// | Close | A test, A turning point, Resolution |
/// | Hostile, Wary | Shared history, Growing trust, A test, A turning point, Resolution |
List<_Stage> _arcFrom(String band) => switch (band) {
  RelationshipBand.warming => _arc.sublist(1),
  RelationshipBand.close => _arc.sublist(2),
  RelationshipBand.hostile ||
  RelationshipBand.wary => [_sharedHistory, ..._arc.sublist(1)],
  _ => _arc,
};

/// Which stage of [arc] the [index]th of [count] parts belongs to. The
/// last of several parts is always the resolution, so even a short outline
/// runs from the arc's first stage to resolution.
_Stage _stageAt(List<_Stage> arc, int index, int count) =>
    count > 1 && index == count - 1
    ? arc.last
    : arc[index * arc.length ~/ count];

/// Writes the same template relationship arc for every request: meeting,
/// growing trust, a test, a turning point and a resolution, spread across
/// the acts, scenes and beats asked for. A relationship that does not
/// [start] between strangers starts at a later stage, or with the
/// characters' shared history (#648). It needs no model, so it works
/// offline.
class RelationshipOutlineProvider implements OutlineProvider {
  const RelationshipOutlineProvider({
    this.env = const EngineEnv(),
    this.start = RelationshipBand.uncertain,
    this.pair,
    this.chapter = false,
  });

  final EngineEnv env;

  /// The names of the two NPCs a game master story follows (#783), or null
  /// for the player character and the primary NPC. A pair has no "you" in
  /// its summaries.
  final (String, String)? pair;

  /// The band the relationship starts in (see [RelationshipBand]).
  final String start;

  /// A new chapter of a story already played (#1156): the characters have
  /// met.
  final bool chapter;

  List<_Stage> get _stages => chapter && start == RelationshipBand.uncertain
      ? _arc.sublist(1)
      : _arcFrom(start);

  /// The template arc, with each scene set at its stage's generic place.
  @override
  Future<GeneratedOutline> generate(
    String prompt,
    OutlineRequest request,
  ) async {
    final draft = build(request);
    final sceneCount = draft.scenes.length;
    final arc = _stages;
    return GeneratedOutline(
      draft,
      scenePlaces: {
        for (final (i, scene) in draft.scenes.indexed)
          scene.id: {
            'name': _stageAt(arc, i, sceneCount).place,
            'kind': LocationKind.other,
          },
      },
    );
  }

  /// The template relationship arc for [request], which must name its
  /// campaign.
  OutlineDraft build(OutlineRequest request) {
    final campaignId = request.campaignId;
    if (campaignId == null) {
      throw const InvalidInputError('campaign id is required');
    }
    final acts = <Map<String, dynamic>>[];
    final scenes = <Map<String, dynamic>>[];
    final beats = <Map<String, dynamic>>[];
    final sceneCount = request.actCount * request.scenesPerAct;
    final beatCount = sceneCount * request.beatsPerScene;
    // How many beats each stage has had so far, to pick its next milestone.
    final used = <_Stage, int>{};
    final arc = _stages;
    var sceneIndex = 0;
    var beatIndex = 0;
    for (var actNumber = 1; actNumber <= request.actCount; actNumber++) {
      final actStage = _stageAt(arc, actNumber - 1, request.actCount);
      final act = Act.schema.validate({
        'title': 'Act $actNumber: ${actStage.title}',
        'purpose': actStage.purpose,
      }, env);
      acts.add(act);
      for (
        var sceneNumber = 1;
        sceneNumber <= request.scenesPerAct;
        sceneNumber++
      ) {
        final sceneStage = _stageAt(arc, sceneIndex++, sceneCount);
        final scene = Scene.schema.validate({
          'title': '${sceneStage.title}, scene $sceneNumber',
          'objective': sceneStage.objective,
          'director_notes':
              'Let the relationship change slowly, through '
              'what the characters say and do.',
        }, env);
        scenes.add(scene);
        (act['scene_ids'] as List).add(scene['id']);
        for (
          var beatNumber = 1;
          beatNumber <= request.beatsPerScene;
          beatNumber++
        ) {
          final index = beatIndex++;
          final beatStage = _stageAt(arc, index, beatCount);
          final occurrence = used[beatStage] ?? 0;
          used[beatStage] = occurrence + 1;
          final milestone =
              beatStage.beats[occurrence % beatStage.beats.length];
          final beat = Beat.schema.validate({
            'title': milestone.title,
            'objective': milestone.objective,
            'status': BeatStatus.planned,
            'relationship_direction': milestone.direction,
            'player_summary': pair == null
                ? milestone.summary
                : milestone.objective,
            'director_notes': pair == null
                ? 'Play the NPC as a person with their own '
                      'feelings; never force the milestone.'
                : 'Play both as people with their own feelings; '
                      'never force the milestone.',
            'possible_outcomes': [
              {
                'label': 'Closer',
                'player_summary': pair == null
                    ? 'The two of you grow closer.'
                    : '${pair!.$1} and ${pair!.$2} grow closer.',
                'director_notes': 'Let trust grow a little.',
              },
              {
                'label': 'Further apart',
                'player_summary': pair == null
                    ? 'Something comes between you.'
                    : 'Something comes between ${pair!.$1} and ${pair!.$2}.',
                'director_notes': pair == null
                    ? 'Let the NPC hold back for now.'
                    : 'Let them hold back for now.',
              },
            ],
          }, env);
          beats.add(beat);
          (scene['beat_ids'] as List).add(beat['id']);
        }
        scene['active_beat_id'] = (scene['beat_ids'] as List).first;
      }
    }
    return OutlineDraft.validate({
      'campaign_id': campaignId,
      'version': 1,
      'mode': request.mode,
      'brief': request.brief,
      'acts': acts,
      'scenes': scenes,
      'beats': beats,
      'generation_notes': ['Generated from the relationship arc template.'],
    }, env);
  }
}

/// Like `stalledSuggestion`, for a relationship campaign: the suggestion
/// is worded for the relationship, not for an objective to advance.
PacingSuggestion? stalledRelationshipSuggestion(
  OutlinePosition? position,
  Iterable<Object?> turnTimes, {
  EngineEnv env = const EngineEnv(),
}) {
  if (position == null) return null;
  final beat = position.beat;
  if (beat.status != BeatStatus.active) return null;
  if (turnsOnBeat(beat, turnTimes) < stalledTurnCount) return null;
  return PacingSuggestion.validate({
    'message':
        'In scene "${position.scene.title}", give the relationship a '
        'chance to move: ask a question, share something or let time pass, '
        'toward "${beat.title}": ${beat.objective}',
    'scene_id': position.scene.id,
    'beat_id': beat.id,
  }, env);
}
