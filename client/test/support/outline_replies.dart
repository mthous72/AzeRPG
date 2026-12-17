// Outline replies shaped the way less exact models write them (#408): the
// default outline of one act, two scenes and three beats, each scene at a
// place and each beat with two outcomes.
import 'dart:convert';

/// The default outline's size, as `OutlineService.generate` parameters.
const defaultOutlineSize = <String, dynamic>{
  'act_count': 1,
  'scenes_per_act': 2,
  'beats_per_scene': 3,
};

/// The places the scenes of [outlineReply] are set at, in turn.
const outlineReplyPlaces = ['The Drowned Lantern', 'The Harbour Gate'];

Map<String, dynamic> _outcome(String label, String summary, String notes) => {
  'label': label,
  'player_summary': summary,
  'director_notes': notes,
};

Map<String, dynamic> _beat(int scene, int beat, {String? notes}) => {
  'title': 'Whispers at the Quay $scene.$beat',
  'objective':
      'Learn who has been paying the harbour watch to look '
      'away when the night boats come in without lanterns.',
  'player_summary':
      'A nervous dockhand offers to talk if you buy him a '
      'drink and keep your voice low near the watch.',
  'director_notes':
      notes ??
      'The dockhand works for Captain Varro and will report the '
          'conversation before dawn.',
  'possible_outcomes': [
    _outcome(
      'Buy the drink',
      'He talks, and names a warehouse.',
      'The warehouse is a trap set by Varro.',
    ),
    _outcome(
      'Walk away',
      'He shrugs and drifts back into the crowd.',
      'Varro hears that someone asked questions.',
    ),
  ],
};

/// The default outline as a model in the contract's shape writes it.
/// [notes] replaces every beat's director notes, when given.
Map<String, dynamic> outlineReply({int beatsInFirstScene = 3, String? notes}) =>
    {
      'acts': [
        {
          'title': 'Lanterns Over Saltmarsh',
          'purpose':
              'Uncover who controls the smuggling at the harbour '
              'before the storm season closes the port.',
          'scenes': [
            for (var s = 1; s <= 2; s++)
              {
                'title': 'The Night Market $s',
                'objective':
                    'Find a contact willing to speak about the '
                    'boats that land without lanterns.',
                'director_notes':
                    'Varro already knows the party is in '
                    'town and has paid two of the stall keepers.',
                'location': {
                  'name': outlineReplyPlaces[s - 1],
                  'kind': s == 1 ? 'building' : 'other',
                  if (s == 1) 'building_type': 'tavern',
                  'description':
                      'Lantern light, salt air and the noise of '
                      'a busy waterfront.',
                },
                'beats': [
                  for (var b = 1; b <= (s == 1 ? beatsInFirstScene : 3); b++)
                    _beat(s, b, notes: notes),
                ],
              },
          ],
        },
      ],
      'generation_notes': ['Kept to one act, as asked.'],
    };

String _indented(Object? json) =>
    const JsonEncoder.withIndent('  ').convert(json);

/// Indented JSON after a line of prose.
String novaStyleReply() =>
    'Here is the campaign outline you requested:\n\n${_indented(outlineReply())}';

/// JSON in a fence, followed by prose.
String fencedWithTrailingProse() =>
    '```json\n${_indented(outlineReply())}\n```'
    "\n\nLet me know if you'd like any changes!";

/// The contract's `kind` and `building_type` placeholders copied literally.
String literalKindReply() {
  final reply = outlineReply();
  for (final scene in reply['acts'][0]['scenes'] as List) {
    final location = scene['location'] as Map<String, dynamic>;
    location['kind'] =
        '<region, settlement, building, room, wilderness or '
        'other>';
    location['building_type'] =
        '<castle, manor, house, inn or tavern; only for a building>';
  }
  return _indented(reply);
}

/// Beats whose director notes are "None", with player summaries that say
/// "none".
String placeholderNotesReply() {
  final reply = outlineReply(notes: 'None');
  for (final scene in reply['acts'][0]['scenes'] as List) {
    for (final beat in scene['beats'] as List) {
      beat['player_summary'] =
          'None of the dockhands will meet your eye tonight.';
    }
  }
  return _indented(reply);
}

/// The first scene has four beats where three were asked for.
String extraBeatReply() => _indented(outlineReply(beatsInFirstScene: 4));

/// One beat has no objective.
String noObjectiveReply() {
  final reply = outlineReply();
  (reply['acts'][0]['scenes'][0]['beats'][1] as Map).remove('objective');
  return _indented(reply);
}

/// The outline inside a wrapper object.
String wrappedReply() => _indented({'campaign_outline': outlineReply()});
