/// Outlines written by a model: what the model is asked for, and reading
/// its reply into an [OutlineDraft].
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'dart:convert';

import 'campaign_type.dart';
import 'content_limits.dart';
import 'errors.dart';
import 'locations.dart';
import 'models.dart';
import 'outline.dart';
import 'py_text.dart';
import 'relationship_status.dart';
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
    'Give exactly the acts, scenes per act and beats per scene asked for in this message.\n'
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

/// The JSON schema of a reply holding one act of [request]'s outline, the
/// shape of [outlineOutputContract], for a provider that can hold a model to
/// one: small and mid-size models otherwise lose brackets in the nesting.
/// Every property is required and no other is allowed, as strict mode asks;
/// an empty string or list says there is nothing to give.
///
/// With [directed], every beat also gives its `relationship_direction`
/// ([relationshipDirectionInstructions]).
Map<String, Object?> outlineReplySchema(
  OutlineParameters request, {
  bool directed = false,
}) {
  const text = <String, Object?>{'type': 'string'};
  Map<String, Object?> object(Map<String, Object?> properties) => {
    'type': 'object',
    'properties': properties,
    'required': properties.keys.toList(),
    'additionalProperties': false,
  };
  Map<String, Object?> list(Map<String, Object?> items, [int? count]) => {
    'type': 'array',
    'items': items,
    'minItems': ?count,
    'maxItems': ?count,
  };
  final outcome = object({
    'label': text,
    'player_summary': text,
    'director_notes': text,
  });
  final beat = object({
    'title': text,
    'objective': text,
    'player_summary': text,
    'director_notes': text,
    'possible_outcomes': list(outcome),
    if (directed)
      'relationship_direction': {
        'type': 'string',
        'enum': BeatDirection.values,
      },
  });
  final location = object({
    'name': text,
    'kind': {'type': 'string', 'enum': LocationKind.values},
    'building_type': {
      'type': 'string',
      'enum': ['', ...BuildingType.values],
    },
    'description': text,
  });
  final scene = object({
    'title': text,
    'objective': text,
    'director_notes': text,
    'location': location,
    'beats': list(beat, request.beatsPerScene),
  });
  final act = object({
    'title': text,
    'purpose': text,
    'scenes': list(scene, request.scenesPerAct),
  });
  return object({'acts': list(act, 1), 'generation_notes': list(text)});
}

/// The code of an [OutlineReplyError].
const outlineInvalidReply = 'outline_invalid_reply';

/// The model's reply is not an outline that can be used. Asking again can
/// succeed. The message never quotes the reply.
class OutlineReplyError extends EngineError {
  const OutlineReplyError(this.problem)
    : super(
        'The model returned an outline that could not be used. '
        'Try again, or try another model.',
      );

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
/// follows the arc of a relationship ([relationshipOutlineInstructions]),
/// planned from [relationshipStart], the band it starts in
/// ([relationshipOutlineStart], #648). A game master story's
/// [relationshipPair], the names of its two NPCs, plans the arc between
/// them instead (#783).
/// [places] (see `outlinePlacesText`), when not empty, follows the
/// instructions, and [cast] (see `outlineCastText`), when not empty,
/// follows the places, and [story] (see `outlineStoryText`), when not empty,
/// follows the cast, then [naming] (see `stockNameRule`, #1442), all before
/// the safety part.
String outlineSystemPrompt(
  Campaign campaign, {
  bool relationship = false,
  String relationshipStart = RelationshipBand.uncertain,
  (String, String)? relationshipPair,
  bool chapter = false,
  String contentLimits = '',
  String places = '',
  String cast = '',
  String story = '',
  String naming = '',
}) {
  final start = relationship ? relationshipOutlineStart(relationshipStart) : '';
  final arc = relationshipPair == null
      ? relationshipOutlineInstructions
      : gameMasterRelationshipOutlineInstructions(
          relationshipPair.$1,
          relationshipPair.$2,
        );
  final planned = relationship
      ? start.isEmpty
            ? '$outlineInstructions\n\n$arc'
            : '$outlineInstructions\n\n$arc\n\n$start'
      : outlineInstructions;
  final chaptered = relationship && chapter
      ? '$planned\n\n$relationshipChapterInstructions'
      : planned;
  final directed = relationship && relationshipPair == null
      ? '$chaptered\n\n$relationshipDirectionInstructions'
      : chaptered;
  final placed = places.isEmpty ? directed : '$directed\n\n$places';
  final peopled = cast.isEmpty ? placed : '$placed\n\n$cast';
  final storied = story.isEmpty ? peopled : '$peopled\n\n$story';
  final instructions = naming.isEmpty ? storied : '$storied\n\n$naming';
  final safety = withContentLimits(
    campaign.promptSettings.contentBoundaries,
    contentLimits,
  );
  return pyStrip(safety).isEmpty
      ? instructions
      : '$instructions\n\n[safety]\n$safety';
}

/// The output tokens each act of a model's outline may use (#412). An
/// outline is written one act at a time, so each request gets this much
/// room whatever the outline's size or the campaign's limit for a turn.
const outlineActOutputTokens = 10000;

/// The user message asking for act [act] (from 1) of [request]'s outline:
/// [prompt] (see `OutlineGenerator.buildPrompt`), then what this reply
/// holds, then the acts already [written], so the model continues them and
/// reuses their places' names (#412).
String outlineActPrompt(
  String prompt,
  OutlineParameters request,
  int act,
  List<GeneratedOutline> written,
) {
  final total = request.actCount;
  final buffer = StringBuffer(prompt)
    ..write(
      '\n\nThe outline is written one act at a time. Write act $act of '
      '$total now: reply with {"acts": [...]} holding only that act, with '
      '${request.scenesPerAct} scenes of ${request.beatsPerScene} beats each.',
    );
  if (written.isNotEmpty) {
    buffer
      ..write(
        '\nThe acts already written follow. Continue the story from '
        'them and do not repeat them. A scene at a place they name gives '
        'that place\'s name.\n',
      )
      ..write(outlineActsText(written));
  }
  if (act == total && total > 1) {
    buffer.write('\nThis is the last act: bring the campaign to its end.');
  }
  return buffer.toString();
}

/// The acts already [written], as compact JSON in the contract's shape
/// (#412): titles, purposes, objectives, notes, player summaries and each
/// scene's place name and kind. IDs, links, statuses, possible outcomes
/// and place descriptions are left out.
String outlineActsText(List<GeneratedOutline> written) {
  final acts = <Map<String, Object?>>[];
  for (final part in written) {
    final draft = part.draft;
    final scenes = {for (final scene in draft.scenes) scene.id: scene};
    final beats = {for (final beat in draft.beats) beat.id: beat};
    for (final act in draft.acts) {
      acts.add({
        'title': act.title,
        'purpose': act.purpose,
        'scenes': [
          for (final sceneId in act.sceneIds)
            if (scenes[sceneId] case final scene?)
              {
                'title': scene.title,
                'objective': scene.objective,
                'director_notes': scene.directorNotes,
                'location': ?_placeSummary(part.scenePlaces[scene.id]),
                'beats': [
                  for (final beatId in scene.beatIds)
                    if (beats[beatId] case final beat?)
                      {
                        'title': beat.title,
                        'objective': beat.objective,
                        'player_summary': beat.playerSummary,
                        'director_notes': beat.directorNotes,
                      },
                ],
              },
        ],
      });
    }
  }
  return jsonEncode({'acts': acts});
}

/// A scene's [place] as shown to the model in a later act: its name, and
/// its kind when it has one. Null when it has no name.
Map<String, Object?>? _placeSummary(Map<String, dynamic>? place) {
  final name = place?['name'];
  if (name is! String || pyStrip(name).isEmpty) return null;
  final kind = place?['kind'];
  return {
    'name': name,
    if (kind is String && pyStrip(kind).isNotEmpty) 'kind': kind,
  };
}

/// One outline for [request] from [parts], each a one-act outline read
/// with [readOutlineReply], in act order (#412). Acts, scenes, beats and
/// generation notes keep their order; the scenes' places and the repairs
/// are combined.
GeneratedOutline mergeOutlineActs(
  List<GeneratedOutline> parts,
  OutlineRequest request, {
  EngineEnv env = const EngineEnv(),
}) {
  final campaignId = request.campaignId;
  if (campaignId == null) {
    throw const InvalidInputError('campaign id is required');
  }
  try {
    final draft = OutlineDraft.validate({
      'campaign_id': campaignId,
      'version': 1,
      'mode': request.mode,
      'brief': request.brief,
      'acts': [
        for (final part in parts)
          for (final act in part.draft.acts) act.json,
      ],
      'scenes': [
        for (final part in parts)
          for (final scene in part.draft.scenes) scene.json,
      ],
      'beats': [
        for (final part in parts)
          for (final beat in part.draft.beats) beat.json,
      ],
      'generation_notes': [
        for (final part in parts) ...part.draft.generationNotes,
      ],
    }, env);
    return GeneratedOutline(
      draft,
      scenePlaces: {for (final part in parts) ...part.scenePlaces},
      repairs: {for (final part in parts) ...part.repairs},
    );
  } on ValidationError catch (error) {
    throw OutlineReplyError(
      '${error.model} has a field that is missing or '
      'not acceptable: ${error.issues.first.loc.join('.')}',
    );
  }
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
  _placeholderTextCleared,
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
const _placeholderTextCleared = 'placeholder_text_cleared';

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
/// leaves a title, objective or label as the template's placeholder, or
/// repeats director notes in a player summary.
OutlineDraft parseOutlineReply(
  String raw,
  OutlineRequest request, {
  EngineEnv env = const EngineEnv(),
}) => readOutlineReply(raw, request, env: env).draft;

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
///  - `placeholder_text_cleared`: a purpose, player summary, director notes,
///    place field or generation note that only copied its placeholder from
///    [outlineOutputContract] was taken as empty (#1038);
///  - `outcomes_repaired`: `possible_outcomes` was not a list of objects;
///    text items became labels, one object became a list and anything else
///    was dropped.
///
/// It never repairs JSON syntax, invents titles or accepts fewer items
/// than asked for, and real director notes are never let into a player
/// summary. A title, objective or label that only copies its placeholder
/// refuses the outline.
///
/// [clean] changes the decoded reply before it is read, such as to swap
/// stock names (#1442).
GeneratedOutline readOutlineReply(
  String raw,
  OutlineRequest request, {
  EngineEnv env = const EngineEnv(),
  Object? Function(Object? reply)? clean,
}) {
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
  if (clean != null) payload = clean(payload);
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
    for (final actReply in _items(
      reply,
      'acts',
      'the reply',
      request.actCount,
      repairs,
    )) {
      final act = Act.schema.validate({
        'title': _written(_titleText(actReply, 'title', repairs), 'an act'),
        'purpose': _cleared(_text(actReply, 'purpose', repairs), repairs),
      }, env);
      acts.add(act);
      for (final sceneReply in _items(
        actReply,
        'scenes',
        'an act',
        request.scenesPerAct,
        repairs,
      )) {
        final scene = Scene.schema.validate({
          'title': _written(
            _titleText(sceneReply, 'title', repairs),
            'a scene',
          ),
          'objective': _written(
            _text(sceneReply, 'objective', repairs),
            'a scene',
          ),
          'director_notes': _notes(sceneReply, repairs),
        }, env);
        scenes.add(scene);
        (act['scene_ids'] as List).add(scene['id']);
        if (_scenePlace(sceneReply, repairs) case final place?) {
          scenePlaces[scene['id'] as String] = place;
        }
        for (final beatReply in _items(
          sceneReply,
          'beats',
          'a scene',
          request.beatsPerScene,
          repairs,
        )) {
          final notes = _notes(beatReply, repairs);
          final summary = _cleared(
            _text(beatReply, 'player_summary', repairs),
            repairs,
          );
          _checkNoLeak(notes, summary, 'a beat');
          final title = _written(
            _titleText(beatReply, 'title', repairs),
            'a beat',
          );
          var objective = _written(
            _text(beatReply, 'objective', repairs),
            'a beat',
          );
          if (objective is String && pyStrip(objective).isEmpty) {
            objective = title;
            repairs.add(_objectiveFromTitle);
          }
          final outcomes = [
            for (final outcome in _outcomes(beatReply, repairs))
              {
                'label': _written(
                  _titleText(outcome, 'label', repairs),
                  'a possible outcome',
                ),
                'player_summary': _cleared(
                  _text(outcome, 'player_summary', repairs),
                  repairs,
                ),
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
            // Read leniently: a beat without one is judged turn by turn.
            'relationship_direction': ?_direction(beatReply),
          }, env);
          for (final outcome in outcomes) {
            _checkNoLeak(
              outcome['director_notes'],
              outcome['player_summary'],
              'a possible outcome',
            );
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
            if (note is String && pyStrip(note).isNotEmpty)
              if (_cleared(note, repairs) != '') note,
      ],
    }, env);
    return GeneratedOutline(draft, scenePlaces: scenePlaces, repairs: repairs);
  } on ValidationError catch (error) {
    // The issues name fields; their messages can quote the reply.
    throw OutlineReplyError(
      '${error.model} has a field that is missing or '
      'not acceptable: ${error.issues.first.loc.join('.')}',
    );
  }
}

/// The first [count] objects under [key] of [parent]. Items that are not
/// objects are dropped and extra items trimmed, recording each in
/// [repairs]; fewer than [count] objects are refused.
List<Map<String, dynamic>> _items(
  Map<String, dynamic> parent,
  String key,
  String where,
  int count,
  Set<String> repairs,
) {
  final items = parent[key];
  if (items is! List) {
    throw OutlineReplyError('$key of $where is not a list of objects');
  }
  final objects = items.whereType<Map<String, dynamic>>().toList();
  if (objects.length != items.length) repairs.add(_nonObjectItemsDropped);
  if (objects.length < count) {
    throw OutlineReplyError(
      '$where has ${objects.length} $key, not the $count asked for',
    );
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
/// Null when it names no place; this never throws. A name or field that
/// only copies its placeholder is left out, recording that in [repairs].
Map<String, dynamic>? _scenePlace(
  Map<String, dynamic> scene,
  Set<String> repairs,
) {
  final location = scene['location'];
  if (location is String) {
    if (pyStrip(location).isEmpty) return null;
    return _cleared(location, repairs) == '' ? null : {'name': location};
  }
  if (location is! Map) return null;
  final name = location['name'];
  if (name is! String || pyStrip(name).isEmpty) return null;
  if (_cleared(name, repairs) == '') return null;
  return {
    'name': name,
    for (final key in _scenePlaceFields)
      if (location.containsKey(key))
        if (location[key] != '' && _cleared(location[key], repairs) != '')
          key: location[key],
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

/// The placeholders of [outlineOutputContract], lower-cased.
final _templatePlaceholders = {
  for (final match in RegExp('<[^<>]+>').allMatches(outlineOutputContract))
    match[0]!.toLowerCase(),
};

/// Whether [value] is nothing but one of the template's placeholders. Text
/// that only contains `<` or `>` is not.
bool _isPlaceholder(Object? value) {
  if (value is! String) return false;
  var key = pyStrip(value).toLowerCase();
  if (key.endsWith('.')) key = key.substring(0, key.length - 1);
  return _templatePlaceholders.contains(key);
}

/// [value], a title, objective or label of [where], refused when the model
/// did not write it.
Object? _written(Object? value, String where) {
  if (_isPlaceholder(value)) {
    throw OutlineReplyError('$where copies the reply template');
  }
  return value;
}

/// [value], or '' when it only copies a placeholder.
Object? _cleared(Object? value, Set<String> repairs) {
  if (!_isPlaceholder(value)) return value;
  repairs.add(_placeholderTextCleared);
  return '';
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
  return _cleared(_text(item, 'director_notes', repairs), repairs);
}

/// The `relationship_direction` of [beat], or null when it gives none of
/// [BeatDirection.values].
String? _direction(Map<String, dynamic> beat) {
  final value = beat['relationship_direction'];
  final word = value is String ? pyStrip(value).toLowerCase() : '';
  return BeatDirection.values.contains(word) ? word : null;
}

/// The possible outcomes of [beat] as objects. Text items become labels,
/// one object becomes a list, and anything else is dropped, recording
/// `outcomes_repaired`.
List<Map<String, dynamic>> _outcomes(
  Map<String, dynamic> beat,
  Set<String> repairs,
) {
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
      'the player summary of $where repeats its director notes',
    );
  }
}

/// Called before act [act] of [total] is asked for (#412).
typedef OutlineActProgress = void Function(int act, int total);

/// Writes outlines with a model, one act at a time (#412): each act is one
/// prompt sent through [complete] (see [outlineActPrompt]) and read with
/// [readOutlineReply]; the acts are merged with [mergeOutlineActs]. Any
/// act that fails fails the outline.
class ModelOutlineProvider implements OutlineProvider {
  const ModelOutlineProvider(
    this.complete, {
    this.env = const EngineEnv(),
    this.onAct,
    this.clean,
  });

  /// Sends one act's prompt to the model and returns its whole reply.
  /// [request] asks for one act.
  final Future<String> Function(String prompt, OutlineRequest request) complete;
  final EngineEnv env;

  /// Called before each act is asked for.
  final OutlineActProgress? onAct;

  /// Changes each act's decoded reply before it is read (see
  /// [readOutlineReply]), so the next act is written from the changed one.
  final Object? Function(Object? reply)? clean;

  @override
  Future<GeneratedOutline> generate(
    String prompt,
    OutlineRequest request,
  ) async {
    final one = request.copyWith({'act_count': 1});
    final written = <GeneratedOutline>[];
    for (var act = 1; act <= request.actCount; act++) {
      onAct?.call(act, request.actCount);
      final raw = await complete(
        outlineActPrompt(prompt, request, act, written),
        one,
      );
      written.add(readOutlineReply(raw, one, env: env, clean: clean));
    }
    return mergeOutlineActs(written, request, env: env);
  }
}
