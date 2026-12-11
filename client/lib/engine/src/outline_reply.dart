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
import 'py_text.dart';
import 'reply_json.dart';
import 'schema.dart';

/// Tells the model how to reply to an outline prompt.
const outlineOutputContract =
    'Respond with exactly one JSON object and nothing else: no Markdown and no code fences.\n'
    '{"acts": [{"title": "<act title>", "purpose": "<what the act is for>", "scenes": [\n'
    '  {"title": "<scene title>", "objective": "<what the scene should achieve>", '
    '"director_notes": "<director-only guidance>", '
    '"location": {"name": "<the place where the scene happens>", '
    '"kind": "<region, settlement, building, room, wilderness or other>", '
    '"building_type": "<castle, manor, house, inn or tavern; only for a building>", '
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
            'Try again, or try another model.');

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
/// instructions, and [cast] (see `outlineCastText`), when not empty,
/// follows the places, before the safety part.
String outlineSystemPrompt(Campaign campaign,
    {bool relationship = false,
    String contentLimits = '',
    String places = '',
    String cast = ''}) {
  final planned = relationship
      ? '$outlineInstructions\n\n$relationshipOutlineInstructions'
      : outlineInstructions;
  final placed = places.isEmpty ? planned : '$planned\n\n$places';
  final instructions = cast.isEmpty ? placed : '$placed\n\n$cast';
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

/// Every repair [readOutlineReply] may make to a model's reply, as recorded
/// in [GeneratedOutline.repairs] (#408).
const outlineReplyRepairs = {
  surroundingTextRemoved,
  _wrapperRemoved,
  _extraItemsTrimmed,
  _nonObjectItemsDropped,
  _textCoerced,
  _titleShortened,
  _objectiveFromTitle,
  _placeholderNotesCleared,
  _outcomesRepaired,
};

const _wrapperRemoved = 'wrapper_removed';
const _extraItemsTrimmed = 'extra_items_trimmed';
const _nonObjectItemsDropped = 'non_object_items_dropped';
const _textCoerced = 'text_coerced';
const _titleShortened = 'title_shortened';
const _objectiveFromTitle = 'objective_from_title';
const _placeholderNotesCleared = 'placeholder_notes_cleared';
const _outcomesRepaired = 'outcomes_repaired';

/// The outline in the model's whole reply, [raw], for [request].
///
/// The model writes the text; the engine builds the structure. IDs, the
/// links between acts, scenes and beats, and every beat's status are made
/// here, so a reply cannot carry them. Each scene starts at its first beat.
///
/// What a less exact model writes is repaired where that is safe (#408):
/// prose or a fence around the JSON object, one wrapper object, extra or
/// non-object acts, scenes and beats, numbers or booleans in text, a
/// missing beat objective, titles that are too long, placeholder director
/// notes and odd `possible_outcomes` (see [readOutlineReply]).
///
/// Throws an [OutlineReplyError] when the reply holds no JSON object in
/// the contract's shape, has fewer acts, scenes or beats than asked for,
/// is missing a title or label, has an object or list where text belongs,
/// or repeats director notes in a player summary.
OutlineDraft parseOutlineReply(String raw, OutlineRequest request,
        {EngineEnv env = const EngineEnv()}) =>
    readOutlineReply(raw, request, env: env).draft;

/// Like [parseOutlineReply], and also reads the place each scene names
/// (#352) into [GeneratedOutline.scenePlaces]. A scene's place is read
/// leniently: a missing or unusable `location` gives the scene no place
/// and never refuses the outline.
///
/// Each repair made is recorded in [GeneratedOutline.repairs] as one of
/// [outlineReplyRepairs]:
///  - `surrounding_text_removed`: prose before or after the JSON object, or
///    a fence followed by prose, was ignored;
///  - `wrapper_removed`: the outline was the only entry of a wrapper object;
///  - `extra_items_trimmed`: acts, scenes or beats beyond those asked for
///    were dropped;
///  - `non_object_items_dropped`: acts, scenes or beats that are not
///    objects were dropped;
///  - `text_coerced`: a number or boolean was read as text;
///  - `title_shortened`: a title or label over 200 characters was cut;
///  - `objective_from_title`: a missing or empty beat objective became the
///    beat's title;
///  - `placeholder_notes_cleared`: director notes such as "None" or "n/a"
///    were taken as no notes;
///  - `outcomes_repaired`: `possible_outcomes` was not a list of objects;
///    text items became labels, one object became a list and anything else
///    was dropped.
///
/// It never repairs JSON syntax, invents titles or accepts fewer items
/// than asked for, and real director notes are never let into a player
/// summary.
GeneratedOutline readOutlineReply(String raw, OutlineRequest request,
    {EngineEnv env = const EngineEnv()}) {
  final campaignId = request.campaignId;
  if (campaignId == null) {
    throw const InvalidInputError('campaign id is required');
  }
  final repairs = <String>{};
  Object? payload;
  try {
    payload = readReplyObject(raw, repairs: repairs);
  } on FormatException {
    throw const OutlineReplyError('the reply is not JSON');
  }
  if (payload is! Map<String, dynamic>) {
    throw const OutlineReplyError('the reply is not a JSON object');
  }
  if (!payload.containsKey('acts') && payload.length == 1) {
    final inner = payload.values.single;
    if (inner is Map<String, dynamic> && inner.containsKey('acts')) {
      payload = inner;
      repairs.add(_wrapperRemoved);
    }
  }
  final reply = payload;
  final acts = <Map<String, dynamic>>[];
  final scenes = <Map<String, dynamic>>[];
  final beats = <Map<String, dynamic>>[];
  final scenePlaces = <String, Map<String, dynamic>>{};
  try {
    for (final actReply
        in _items(reply, 'acts', 'the reply', request.actCount, repairs)) {
      final act = Act.schema.validate({
        'title': _titleText(actReply, 'title', repairs),
        'purpose': _text(actReply, 'purpose', repairs),
      }, env);
      acts.add(act);
      for (final sceneReply in _items(
          actReply, 'scenes', 'an act', request.scenesPerAct, repairs)) {
        final scene = Scene.schema.validate({
          'title': _titleText(sceneReply, 'title', repairs),
          'objective': _text(sceneReply, 'objective', repairs),
          'director_notes': _notes(sceneReply, repairs),
        }, env);
        scenes.add(scene);
        (act['scene_ids'] as List).add(scene['id']);
        if (_scenePlace(sceneReply) case final place?) {
          scenePlaces[scene['id'] as String] = place;
        }
        for (final beatReply in _items(
            sceneReply, 'beats', 'a scene', request.beatsPerScene, repairs)) {
          final notes = _notes(beatReply, repairs);
          final summary = _text(beatReply, 'player_summary', repairs);
          _checkNoLeak(notes, summary, 'a beat');
          final title = _titleText(beatReply, 'title', repairs);
          var objective = _text(beatReply, 'objective', repairs);
          if (objective is String && pyStrip(objective).isEmpty) {
            objective = title;
            repairs.add(_objectiveFromTitle);
          }
          final outcomes = [
            for (final outcome in _outcomes(beatReply, repairs))
              {
                'label': _titleText(outcome, 'label', repairs),
                'player_summary': _text(outcome, 'player_summary', repairs),
                'director_notes': _notes(outcome, repairs),
              },
          ];
          final beat = Beat.schema.validate({
            'title': title,
            'objective': objective,
            'status': BeatStatus.planned,
            'player_summary': summary,
            'director_notes': notes,
            'possible_outcomes': outcomes,
          }, env);
          for (final outcome in outcomes) {
            _checkNoLeak(outcome['director_notes'], outcome['player_summary'],
                'a possible outcome');
          }
          beats.add(beat);
          (scene['beat_ids'] as List).add(beat['id']);
        }
        scene['active_beat_id'] = (scene['beat_ids'] as List).first;
      }
    }
    final notes = reply['generation_notes'] ?? const [];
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
    return GeneratedOutline(draft, scenePlaces: scenePlaces, repairs: repairs);
  } on ValidationError catch (error) {
    // The issues name fields; their messages can quote the reply.
    throw OutlineReplyError('${error.model} has a field that is missing or '
        'not acceptable: ${error.issues.first.loc.join('.')}');
  }
}

/// The first [count] objects under [key] of [parent]. Items that are not
/// objects are dropped and extra items trimmed, recording each in
/// [repairs]; fewer than [count] objects are refused.
List<Map<String, dynamic>> _items(Map<String, dynamic> parent, String key,
    String where, int count, Set<String> repairs) {
  final items = parent[key];
  if (items is! List) {
    throw OutlineReplyError('$key of $where is not a list of objects');
  }
  final objects = items.whereType<Map<String, dynamic>>().toList();
  if (objects.length != items.length) repairs.add(_nonObjectItemsDropped);
  if (objects.length < count) {
    throw OutlineReplyError(
        '$where has ${objects.length} $key, not the $count asked for');
  }
  if (objects.length > count) {
    repairs.add(_extraItemsTrimmed);
    return objects.sublist(0, count);
  }
  return objects;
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

/// The text under [key], or '' when the model left it out. A number or
/// boolean is read as text; an object or list is passed on for the schema
/// to refuse.
Object? _text(Map<String, dynamic> item, String key, Set<String> repairs) {
  final value = item[key];
  if (value == null) return '';
  if (value is num || value is bool) {
    repairs.add(_textCoerced);
    return value.toString();
  }
  return value;
}

/// The longest title or label the models accept.
const _titleMax = 200;

/// The title or label under [key]: stripped, read as text when it is a
/// number or boolean, and cut to [_titleMax] characters. Anything else
/// that is not text, or a missing one, is passed on for the schema to
/// refuse.
Object? _titleText(Map<String, dynamic> item, String key, Set<String> repairs) {
  var value = item[key];
  if (value is num || value is bool) {
    repairs.add(_textCoerced);
    value = value.toString();
  }
  if (value is! String) return value;
  final title = pyStrip(value);
  if (title.runes.length <= _titleMax) return title;
  repairs.add(_titleShortened);
  return '${String.fromCharCodes(title.runes.take(_titleMax - 1))}…';
}

/// Director notes that only say there are none.
const _placeholderNotes = {
  'none',
  'n/a',
  'na',
  '-',
  '--',
  '—',
  'nothing',
  'null',
  'no notes',
  'tbd',
};

/// The director notes of [item], or '' when they only say there are none.
Object? _notes(Map<String, dynamic> item, Set<String> repairs) {
  final value = item['director_notes'];
  if (value is String) {
    var key = pyStrip(value).toLowerCase();
    if (key.endsWith('.')) key = key.substring(0, key.length - 1);
    if (_placeholderNotes.contains(key)) {
      repairs.add(_placeholderNotesCleared);
      return '';
    }
  }
  return _text(item, 'director_notes', repairs);
}

/// The possible outcomes of [beat] as objects. Text items become labels,
/// one object becomes a list, and anything else is dropped, recording
/// `outcomes_repaired`.
List<Map<String, dynamic>> _outcomes(
    Map<String, dynamic> beat, Set<String> repairs) {
  final value = beat['possible_outcomes'];
  if (value == null) return const [];
  if (value is Map<String, dynamic>) {
    repairs.add(_outcomesRepaired);
    return [value];
  }
  if (value is! List) {
    repairs.add(_outcomesRepaired);
    return const [];
  }
  final outcomes = <Map<String, dynamic>>[];
  for (final item in value) {
    if (item is Map<String, dynamic>) {
      outcomes.add(item);
    } else {
      repairs.add(_outcomesRepaired);
      if (item is String) outcomes.add({'label': item});
    }
  }
  return outcomes;
}

/// Refuses a part of the reply, [where], when its player [summary] repeats
/// its director [notes].
void _checkNoLeak(Object? notes, Object? summary, String where) {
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
