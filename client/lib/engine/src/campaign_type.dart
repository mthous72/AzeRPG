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

/// Added after the beat progress contract in a relationship campaign: when
/// a beat of the relationship's arc is finished.
const relationshipBeatContract =
    'In this campaign a beat is an emotional milestone, such as a first confidence, an argument or a reconciliation. '
    'It is "completed" when the relationship changes the way its objective describes, not when a task is done.';

/// Added to the outline system message of a relationship campaign.
const relationshipOutlineInstructions =
    'This campaign is relationship roleplay. Plan the arc of the relationship between the player character and '
    'the primary NPC, not a quest: for example meeting, growing trust, a test or conflict, a turning point, and a resolution. '
    'Acts are stages of the relationship. Every beat is an emotional milestone, such as a first confidence, '
    'an argument or a reconciliation, and its objective says how the relationship should change, never a place to reach '
    'or a task to finish. Plan situations that invite those changes, never how the player character feels.';

/// A stage of the template relationship arc.
typedef _Stage = ({
  String title,
  String purpose,
  String objective,

  /// The generic place the stage's scenes are set at.
  String place,
  List<({String title, String objective, String summary})> beats,
});

const List<_Stage> _arc = [
  (
    title: 'Meeting',
    purpose: 'The two characters meet and form a first impression.',
    objective: 'Let the characters notice each other and decide what they '
        'make of each other.',
    place: 'The meeting place',
    beats: [
      (
        title: 'A first impression',
        objective: 'The characters form a first impression of each other.',
        summary: 'Someone new comes into your life.',
      ),
      (
        title: 'Something in common',
        objective: 'The characters find something they share.',
        summary: 'You find you have something in common.',
      ),
    ],
  ),
  (
    title: 'Growing trust',
    purpose: 'The characters spend time together and begin to trust each '
        'other.',
    objective: 'Give the characters time together and room to open up.',
    place: 'A quiet corner',
    beats: [
      (
        title: 'A first confidence',
        objective: 'One of them shares something personal with the other.',
        summary: 'A quiet moment invites honesty.',
      ),
      (
        title: 'A small kindness',
        objective: 'One of them does something for the other unasked.',
        summary: 'A small gesture says more than words.',
      ),
    ],
  ),
  (
    title: 'A test',
    purpose: 'Something strains the relationship.',
    objective: 'Let a disagreement, a secret or an outside pressure test '
        'the relationship.',
    place: 'The crossroads',
    beats: [
      (
        title: 'A disagreement',
        objective: 'The characters disagree about something that matters to '
            'them.',
        summary: 'Not everything is easy between you.',
      ),
      (
        title: 'Distance',
        objective: 'One of them pulls back, and the other notices.',
        summary: 'Something has come between you.',
      ),
    ],
  ),
  (
    title: 'A turning point',
    purpose: 'The relationship changes for good or for ill.',
    objective: 'Bring the characters to a moment where the relationship '
        'must change.',
    place: 'The high place',
    beats: [
      (
        title: 'The truth',
        objective: 'Something left unsaid is finally said.',
        summary: 'It is time to be honest.',
      ),
      (
        title: 'A choice',
        objective: 'The characters choose what they are to each other.',
        summary: 'What happens next is up to you both.',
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
        objective: 'The characters make peace with what happened between '
            'them.',
        summary: 'There is a chance to set things right.',
      ),
      (
        title: 'What comes next',
        objective: 'The characters look ahead to their future, together or '
            'apart.',
        summary: 'You look ahead.',
      ),
    ],
  ),
];

/// Which stage of the arc the [index]th of [count] parts belongs to. The
/// last of several parts is always the resolution, so even a short outline
/// runs from meeting to resolution.
_Stage _stageAt(int index, int count) => count > 1 && index == count - 1
    ? _arc.last
    : _arc[index * _arc.length ~/ count];

/// Writes the same template relationship arc for every request: meeting,
/// growing trust, a test, a turning point and a resolution, spread across
/// the acts, scenes and beats asked for. It needs no model, so it works
/// offline.
class RelationshipOutlineProvider implements OutlineProvider {
  const RelationshipOutlineProvider({this.env = const EngineEnv()});

  final EngineEnv env;

  /// The template arc, with each scene set at its stage's generic place.
  @override
  Future<GeneratedOutline> generate(
      String prompt, OutlineRequest request) async {
    final draft = build(request);
    final sceneCount = draft.scenes.length;
    return GeneratedOutline(draft, scenePlaces: {
      for (final (i, scene) in draft.scenes.indexed)
        scene.id: {
          'name': _stageAt(i, sceneCount).place,
          'kind': LocationKind.other,
        },
    });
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
    var sceneIndex = 0;
    var beatIndex = 0;
    for (var actNumber = 1; actNumber <= request.actCount; actNumber++) {
      final actStage = _stageAt(actNumber - 1, request.actCount);
      final act = Act.schema.validate({
        'title': 'Act $actNumber: ${actStage.title}',
        'purpose': actStage.purpose,
      }, env);
      acts.add(act);
      for (var sceneNumber = 1;
          sceneNumber <= request.scenesPerAct;
          sceneNumber++) {
        final sceneStage = _stageAt(sceneIndex++, sceneCount);
        final scene = Scene.schema.validate({
          'title': '${sceneStage.title}, scene $sceneNumber',
          'objective': sceneStage.objective,
          'director_notes': 'Let the relationship change slowly, through '
              'what the characters say and do.',
        }, env);
        scenes.add(scene);
        (act['scene_ids'] as List).add(scene['id']);
        for (var beatNumber = 1;
            beatNumber <= request.beatsPerScene;
            beatNumber++) {
          final index = beatIndex++;
          final beatStage = _stageAt(index, beatCount);
          final occurrence = used[beatStage] ?? 0;
          used[beatStage] = occurrence + 1;
          final milestone =
              beatStage.beats[occurrence % beatStage.beats.length];
          final beat = Beat.schema.validate({
            'title': milestone.title,
            'objective': milestone.objective,
            'status': BeatStatus.planned,
            'player_summary': milestone.summary,
            'director_notes': 'Play the NPC as a person with their own '
                'feelings; never force the milestone.',
            'possible_outcomes': [
              {
                'label': 'Closer',
                'player_summary': 'The two of you grow closer.',
                'director_notes': 'Let trust grow a little.',
              },
              {
                'label': 'Further apart',
                'player_summary': 'Something comes between you.',
                'director_notes': 'Let the NPC hold back for now.',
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
    'message': 'In scene "${position.scene.title}", give the relationship a '
        'chance to move: ask a question, share something or let time pass, '
        'toward "${beat.title}": ${beat.objective}',
    'scene_id': position.scene.id,
    'beat_id': beat.id,
  }, env);
}
