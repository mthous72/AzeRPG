/// Outline generation: a port of `backend/app/engine/outline.py`.
library;

import 'errors.dart';
import 'locations.dart';
import 'models.dart';
import 'schema.dart';

/// An outline as a provider wrote it, and the place each scene is set at
/// (#352).
class GeneratedOutline {
  const GeneratedOutline(
    this.draft, {
    this.scenePlaces = const {},
    this.repairs = const {},
  });

  final OutlineDraft draft;

  /// Fixed identifiers (`outlineReplyRepairs`) for what was repaired in a
  /// model's reply (#408); empty for a template outline.
  final Set<String> repairs;

  /// The place each scene is set at, by scene ID: a location proposal's
  /// `updates` with only `name`, `kind`, `building_type` and `description`.
  /// A scene with no entry has no place.
  final Map<String, Map<String, dynamic>> scenePlaces;
}

/// Something that can write an outline for a request.
abstract interface class OutlineProvider {
  Future<GeneratedOutline> generate(String prompt, OutlineRequest request);
}

class OutlineGenerator {
  const OutlineGenerator(this.provider);

  final OutlineProvider provider;

  /// An outline for [campaign], and the places of its scenes. Throws an
  /// [InvalidInputError] when the provider answers for another campaign or
  /// another request.
  Future<GeneratedOutline> generate(
    Campaign campaign,
    OutlineRequest request,
  ) async {
    final asked = request.copyWith({'campaign_id': campaign.id});
    final generated = await provider.generate(
      buildPrompt(campaign, asked),
      asked,
    );
    final draft = generated.draft;
    if (draft.campaignId != campaign.id) {
      throw const InvalidInputError(
        'outline provider returned the wrong campaign id',
      );
    }
    if (draft.mode != asked.mode || draft.brief != asked.brief) {
      throw const InvalidInputError(
        'outline provider returned mismatched request metadata',
      );
    }
    return generated;
  }

  static String buildPrompt(Campaign campaign, OutlineRequest request) {
    final modeInstruction = switch (request.mode) {
      OutlineMode.guided => 'Follow the requested structure closely.',
      OutlineMode.freeform =>
        'Use the brief as the primary creative constraint.',
      _ => 'Introduce surprising but campaign-consistent turns.',
    };
    final listed = request.constraints.map((item) => '- $item').join('\n');
    final constraints = listed.isEmpty ? '- None' : listed;
    return 'Create a reviewable campaign outline. Return structured data only.\n'
        'Campaign: ${campaign.title}\n'
        // A blank premise is left out (#1041).
        '${campaign.premise.trim().isEmpty ? '' : 'Premise: ${campaign.premise}\n'}'
        'Mode: ${request.mode}\nBrief: ${request.brief}\n'
        'Acts: ${request.actCount}; scenes per act: ${request.scenesPerAct}; '
        'beats per scene: ${request.beatsPerScene}\n$modeInstruction\n'
        'Constraints:\n$constraints\n'
        'Keep player summaries free of director-only information.';
  }
}

/// The generic places the template outline's scenes are set at, in turn.
const List<({String name, String kind})> _templatePlaces = [
  (name: 'The crossroads', kind: LocationKind.wilderness),
  (name: 'The market square', kind: LocationKind.other),
  (name: 'The old mill', kind: LocationKind.building),
  (name: 'The watchtower', kind: LocationKind.building),
  (name: 'The river ford', kind: LocationKind.wilderness),
  (name: 'The ruined chapel', kind: LocationKind.building),
  (name: 'The forest edge', kind: LocationKind.wilderness),
  (name: 'The harbour', kind: LocationKind.settlement),
];

/// Writes the same template outline for every request. It needs no model,
/// so it works offline. Its scenes are set at generic places, in turn.
class DeterministicOutlineProvider implements OutlineProvider {
  const DeterministicOutlineProvider({this.env = const EngineEnv()});

  final EngineEnv env;

  @override
  Future<GeneratedOutline> generate(
    String prompt,
    OutlineRequest request,
  ) async {
    final draft = build(request);
    return GeneratedOutline(
      draft,
      scenePlaces: {
        for (final (i, scene) in draft.scenes.indexed)
          scene.id: {
            'name': _templatePlaces[i % _templatePlaces.length].name,
            'kind': _templatePlaces[i % _templatePlaces.length].kind,
          },
      },
    );
  }

  /// The template outline for [request], which must name its campaign.
  OutlineDraft build(OutlineRequest request) {
    final campaignId = request.campaignId;
    if (campaignId == null) {
      throw const InvalidInputError('campaign id is required');
    }
    final acts = <Map<String, dynamic>>[];
    final scenes = <Map<String, dynamic>>[];
    final beats = <Map<String, dynamic>>[];
    for (var actNumber = 1; actNumber <= request.actCount; actNumber++) {
      final act = Act.schema.validate({
        'title': 'Act $actNumber',
        'purpose': request.brief,
      }, env);
      acts.add(act);
      for (
        var sceneNumber = 1;
        sceneNumber <= request.scenesPerAct;
        sceneNumber++
      ) {
        final scene = Scene.schema.validate({
          'title': 'Act $actNumber, Scene $sceneNumber',
          'objective': 'Advance the campaign brief.',
          'director_notes': 'Adjust pacing to player choices.',
        }, env);
        scenes.add(scene);
        (act['scene_ids'] as List).add(scene['id']);
        for (
          var beatNumber = 1;
          beatNumber <= request.beatsPerScene;
          beatNumber++
        ) {
          final beat = Beat.schema.validate({
            'title': 'Beat $actNumber.$sceneNumber.$beatNumber',
            'objective': 'Create a meaningful decision.',
            'status': BeatStatus.planned,
            'player_summary': 'A consequential moment unfolds.',
            'director_notes': 'Keep the primary NPC reactive.',
            'possible_outcomes': [
              {
                'label': 'Progress',
                'player_summary': 'The characters gain momentum.',
                'director_notes': 'Advance the next scene.',
              },
              {
                'label': 'Complication',
                'player_summary': 'A new problem changes the situation.',
                'director_notes': 'Introduce pressure without forcing a path.',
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
      'generation_notes': ['Generated by deterministic fixture provider.'],
    }, env);
  }
}
