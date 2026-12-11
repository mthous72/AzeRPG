/// Outlines written by a model: what the model is asked for, and reading
/// its reply into an [OutlineDraft].
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'campaign_type.dart';
import 'content_limits.dart';
import 'errors.dart';
import 'models.dart';
import 'outline.dart';
import 'py_json.dart';
import 'py_text.dart';
import 'schema.dart';
import 'turn_output.dart';

/// Tells the model how to reply to an outline prompt.
const outlineOutputContract =
    'Respond with exactly one JSON object and nothing else: no Markdown and no code fences.\n'
    '{"acts": [{"title": "<act title>", "purpose": "<what the act is for>", "scenes": [\n'
    '  {"title": "<scene title>", "objective": "<what the scene should achieve>", '
    '"director_notes": "<director-only guidance>", '
    '"location": {"name": "<the place where the scene happens>", '
    '"kind": "region", "settlement", "building", "room", "wilderness" or "other", '
    '"building_type": "castle", "manor", "house", "inn" or "tavern" (only for a building), '
    '"description": "<what the player may read about the place once they find it>"}, '
    '"beats": [\n'
    '    {"title": "<beat title>", "objective": "<what the beat should achieve>", '
    '"player_summary": "<what the player may be told>", '
    '"director_notes": "<director-only guidance>", "possible_outcomes": [\n'
    '      {"label": "<short name>", "player_summary": "<what the player may be told>", '
    '"director_notes": "<director-only guidance>"}]}]}]}],\n'
    ' "generation_notes": ["<optional note about the outline>"]}\n'
    'Give exactly the number of acts, scenes per act and beats per scene asked for.\n'
    'Every title and objective must be specific to this campaign and its brief.\n'
    'The player can read "player_summary". The player never sees "director_notes": '
    'put secrets, twists and plans there, and never repeat them in a "player_summary".\n'
    'Every scene names the place where it happens. Scenes at the same place give the same name; '
    'when the campaign already has a place for a scene, use that place\'s name. '
    'Never put secrets in a place\'s name or description.';

/// The protected instructions for an outline request: sent as the system
/// message, never edited by players.
const outlineInstructions =
    'You are the campaign director of a tabletop roleplaying game, planning a '
    'campaign outline of acts, scenes and beats for the player to review. '
    "Plan situations and decisions, never the player's choices.\n\n"
    '$outlineOutputContract';

/// The code of an [OutlineReplyError].
const outlineInvalidReply = 'outline_invalid_reply';

/// The model's reply is not an outline that can be used. Asking again can
/// succeed. The message never quotes the reply.
class OutlineReplyError extends EngineError {
  const OutlineReplyError(this.problem)
      : super('The model returned an outline that could not be used. '
            'Try again.');

  /// What was wrong, for logs and tests. It names fields and counts and
  /// never quotes the reply.
  final String problem;

  String get code => outlineInvalidReply;

  @override
  String toString() => 'OutlineReplyError: $problem';
}

/// The system message for an outline of [campaign]: [outlineInstructions]
/// and the campaign's content boundaries, followed by [contentLimits] (see
/// `contentLimitsText`) when given. With [relationship], the outline
/// follows the arc of a relationship ([relationshipOutlineInstructions]).
/// [places] (see `outlinePlacesText`), when not empty, follows the
/// instructions, before the safety part.
String outlineSystemPrompt(Campaign campaign,
    {bool relationship = false,
    String contentLimits = '',
    String places = ''}) {
  final planned = relationship
      ? '$outlineInstructions\n\n$relationshipOutlineInstructions'
      : outlineInstructions;
  final instructions = places.isEmpty ? planned : '$planned\n\n$places';
  final safety = withContentLimits(
      campaign.promptSettings.contentBoundaries, contentLimits);
  return pyStrip(safety).isEmpty
      ? instructions
      : '$instructions\n\n[safety]\n$safety';
}

/// A rough upper bound on the tokens an outline for [request] needs, so a
/// large outline is not cut off at a turn's output limit.
int outlineOutputTokens(OutlineParameters request) {
  final scenes = request.actCount * request.scenesPerAct;
  final beats = scenes * request.beatsPerScene;
  final estimate = 400 + request.actCount * 80 + scenes * 160 + beats * 220;
  return estimate > 32768 ? 32768 : estimate;
}

/// The outline in the model's whole reply, [raw], for [request].
///
/// The model writes the text; the engine builds the structure. IDs, the
/// links between acts, scenes and beats, and every beat's status are made
/// here, so a reply cannot carry them. Each scene starts at its first beat.
///
/// Throws an [OutlineReplyError] when the reply is not JSON in the
/// contract's shape, has the wrong number of acts, scenes or beats, has a
/// field the models refuse, or repeats director notes in a player summary.
OutlineDraft parseOutlineReply(String raw, OutlineRequest request,
        {EngineEnv env = const EngineEnv()}) =>
    readOutlineReply(raw, request, env: env).draft;

/// Like [parseOutlineReply], and also reads the place each scene names
/// (#352) into [GeneratedOutline.scenePlaces]. A scene's place is read
/// leniently: a missing or unusable `location` gives the scene no place
/// and never refuses the outline.
GeneratedOutline readOutlineReply(String raw, OutlineRequest request,
    {EngineEnv env = const EngineEnv()}) {
  final campaignId = request.campaignId;
  if (campaignId == null) {
    throw const InvalidInputError('campaign id is required');
  }
  final Object? payload;
  try {
    payload = pyJsonDecode(stripCodeFence(raw));
  } on FormatException {
    throw const OutlineReplyError('the reply is not JSON');
  }
  if (payload is! Map<String, dynamic>) {
    throw const OutlineReplyError('the reply is not a JSON object');
  }
  final acts = <Map<String, dynamic>>[];
  final scenes = <Map<String, dynamic>>[];
  final beats = <Map<String, dynamic>>[];
  final scenePlaces = <String, Map<String, dynamic>>{};
  try {
    for (final actReply
        in _items(payload, 'acts', 'the reply', request.actCount)) {
      final act = Act.schema.validate({
        'title': actReply['title'],
        'purpose': _text(actReply, 'purpose'),
      }, env);
      acts.add(act);
      for (final sceneReply
          in _items(actReply, 'scenes', 'an act', request.scenesPerAct)) {
        final scene = Scene.schema.validate({
          'title': sceneReply['title'],
          'objective': _text(sceneReply, 'objective'),
          'director_notes': _text(sceneReply, 'director_notes'),
        }, env);
        scenes.add(scene);
        (act['scene_ids'] as List).add(scene['id']);
        if (_scenePlace(sceneReply) case final place?) {
          scenePlaces[scene['id'] as String] = place;
        }
        for (final beatReply
            in _items(sceneReply, 'beats', 'a scene', request.beatsPerScene)) {
          _checkNoLeak(beatReply, 'a beat');
          final outcomes = beatReply['possible_outcomes'] ?? const [];
          if (outcomes is! List ||
              !outcomes.every((item) => item is Map<String, dynamic>)) {
            throw const OutlineReplyError(
                'possible_outcomes is not a list of objects');
          }
          final beat = Beat.schema.validate({
            'title': beatReply['title'],
            'objective': beatReply['objective'],
            'status': BeatStatus.planned,
            'player_summary': _text(beatReply, 'player_summary'),
            'director_notes': _text(beatReply, 'director_notes'),
            'possible_outcomes': [
              for (final outcome in outcomes.cast<Map<String, dynamic>>())
                {
                  'label': outcome['label'],
                  'player_summary': _text(outcome, 'player_summary'),
                  'director_notes': _text(outcome, 'director_notes'),
                },
            ],
          }, env);
          for (final outcome in outcomes.cast<Map<String, dynamic>>()) {
            _checkNoLeak(outcome, 'a possible outcome');
          }
          beats.add(beat);
          (scene['beat_ids'] as List).add(beat['id']);
        }
        scene['active_beat_id'] = (scene['beat_ids'] as List).first;
      }
    }
    final notes = payload['generation_notes'] ?? const [];
    final draft = OutlineDraft.validate({
      'campaign_id': campaignId,
      'version': 1,
      'mode': request.mode,
      'brief': request.brief,
      'acts': acts,
      'scenes': scenes,
      'beats': beats,
      'generation_notes': [
        if (notes is List)
          for (final note in notes)
            if (note is String && pyStrip(note).isNotEmpty) note,
      ],
    }, env);
    return GeneratedOutline(draft, scenePlaces: scenePlaces);
  } on ValidationError catch (error) {
    // The issues name fields; their messages can quote the reply.
    throw OutlineReplyError('${error.model} has a field that is missing or '
        'not acceptable: ${error.issues.first.loc.join('.')}');
  }
}

/// The [count] objects under [key] of [parent].
List<Map<String, dynamic>> _items(
    Map<String, dynamic> parent, String key, String where, int count) {
  final items = parent[key];
  if (items is! List || !items.every((item) => item is Map<String, dynamic>)) {
    throw OutlineReplyError('$key of $where is not a list of objects');
  }
  if (items.length != count) {
    throw OutlineReplyError(
        '$where has ${items.length} $key, not the $count asked for');
  }
  return items.cast<Map<String, dynamic>>();
}

/// The fields of a scene's place that are read; the rest are dropped.
const _scenePlaceFields = ['kind', 'building_type', 'description'];

/// The place [scene] names under `location`, as a location proposal's
/// `updates`: a name alone, or a name with any of [_scenePlaceFields].
/// Null when it names no place; this never throws.
Map<String, dynamic>? _scenePlace(Map<String, dynamic> scene) {
  final location = scene['location'];
  if (location is String) {
    return pyStrip(location).isEmpty ? null : {'name': location};
  }
  if (location is! Map) return null;
  final name = location['name'];
  if (name is! String || pyStrip(name).isEmpty) return null;
  return {
    'name': name,
    for (final key in _scenePlaceFields)
      if (location.containsKey(key)) key: location[key],
  };
}

/// The text under [key], or '' when the model left it out.
Object? _text(Map<String, dynamic> item, String key) => item[key] ?? '';

/// Refuses [item] when its player summary repeats its director notes.
void _checkNoLeak(Map<String, dynamic> item, String where) {
  final notes = item['director_notes'];
  final summary = item['player_summary'];
  if (notes is! String || summary is! String) return;
  final secret = pyStrip(notes).toLowerCase();
  if (secret.isNotEmpty && summary.toLowerCase().contains(secret)) {
    throw OutlineReplyError(
        'the player summary of $where repeats its director notes');
  }
}

/// Writes outlines with a model: sends the prompt through [complete] and
/// reads the reply with [readOutlineReply].
class ModelOutlineProvider implements OutlineProvider {
  const ModelOutlineProvider(this.complete, {this.env = const EngineEnv()});

  /// Sends an outline prompt to the model and returns its whole reply.
  final Future<String> Function(String prompt, OutlineRequest request) complete;
  final EngineEnv env;

  @override
  Future<GeneratedOutline> generate(
          String prompt, OutlineRequest request) async =>
      readOutlineReply(await complete(prompt, request), request, env: env);
}
