// Turn replies shaped the way less exact models, such as Amazon Nova Lite,
// may write them (#407). They are made up: no real Nova Lite turn reply
// was captured. Each holds one new place, The Rusty Anchor, and a move to
// it, unless its comment says otherwise.
import 'dart:convert';

/// The place each reply creates.
const rustyAnchor = 'The Rusty Anchor';

/// The narration of each reply that has one.
const novaNarration = 'Ari pushes open the door of the Rusty Anchor and '
    'steps into the warm, smoky room.';

/// The lead-in of [novaLeadInReply].
const novaLeadIn = 'Here is the response in the requested format:\n\n```json\n';

/// The text after the object in [novaTrailingTextReply].
const novaTrailingText = '\n\nLet me know what Ari does next!';

Map<String, dynamic> _anchor([Map<String, dynamic> updates = const {}]) => {
      'type': 'location',
      'updates': {
        'name': rustyAnchor,
        'kind': 'building',
        'building_type': 'tavern',
        'description': 'A smoky tavern by the docks.',
        'visibility': 'player',
        'discovery': 'visited',
        ...updates,
      },
      'reason': 'Ari walked in.',
    };

Map<String, dynamic> _move(String name) => {
      'type': 'move',
      'updates': {'name': name},
      'reason': 'Ari is inside.',
    };

String _reply(Object? proposals) =>
    jsonEncode({'narration': novaNarration, 'proposals': proposals});

/// A lead-in, then the reply indented inside a fence.
String novaLeadInReply() =>
    '$novaLeadIn${const JsonEncoder.withIndent('  ').convert({
          'narration': novaNarration,
          'proposals': [_anchor(), _move(rustyAnchor)],
        })}\n```';

/// The story text of [novaLateObjectReply]: about 1,000 characters, past
/// the lead-in limit.
final novaLateText = [
  for (var i = 0; i < 8; i++)
    'Ari pushes through the crowd at the docks, past coiled ropes and '
        'stacked crates, toward the lamplit door of the Rusty Anchor.',
].join(' ');

/// Long story text, a blank line, then the whole reply, which tells the
/// moment again (#653).
String novaLateObjectReply() =>
    '$novaLateText\n\n${_reply([_anchor(), _move(rustyAnchor)])}';

/// The reply, then a line for the player.
String novaTrailingTextReply() =>
    '${_reply([_anchor(), _move(rustyAnchor)])}$novaTrailingText';

/// A place with loose fields: another case for the type and the values, a
/// single alias and link, a blank parent and a reason inside `updates`.
/// [visibility] is the place's, and [moveTo] the place the move names.
String novaLooseFieldsReply(
        {String visibility = 'Player', String moveTo = rustyAnchor}) =>
    _reply([
      {
        'type': 'Location',
        'updates': {
          'name': rustyAnchor,
          'kind': 'Building',
          'building_type': 'Tavern',
          'aliases': 'the tavern',
          'description': 'A smoky tavern by the docks.',
          'parent': '',
          'links': {
            'to': 'Saltmarsh',
            'direction': 'north-east',
            'distance': 'Near',
          },
          'visibility': visibility,
          'discovery': 'Visited',
          'reason': 'Ari walked in.',
        },
        'reason': 'Ari walked in.',
      },
      _move(moveTo),
    ]);

/// Every optional field filled in as `null` or `""`, as a model fills in
/// the whole template. The place is hidden until the move reveals it.
String novaPlaceholderReply() => _reply([
      {
        'type': 'location',
        'updates': {
          'name': rustyAnchor,
          'aliases': null,
          'kind': '',
          'building_type': '',
          'description': null,
          'parent': '',
          'links': null,
          'visibility': null,
          'discovery': '',
        },
        'reason': '',
      },
      _move(rustyAnchor),
    ]);

/// Proposals with their fields beside `type`.
String novaFlatReply() => _reply([
      {'type': 'place', 'name': rustyAnchor, 'visibility': 'player'},
      {'type': 'Move', 'place': rustyAnchor},
    ]);

/// One location object as the proposals, not a list. It has no move.
String novaSingleProposalReply() => _reply(_anchor());

/// The contract's placeholder for the kind, copied as written.
String literalTemplateReply() => _reply([
      _anchor({
        'kind': '<region, settlement, building, room, wilderness or other>',
        'building_type': null,
      }),
      _move(rustyAnchor),
    ]);

/// Narration only, with no JSON. It creates no place.
String plainProseReply() => novaNarration;

/// [raw] cut into chunks as a stream may send it: inside the text before
/// the first `{`, at that `{`, and every [size] characters after it.
List<String> replyChunks(String raw, {int size = 7}) {
  final brace = raw.indexOf('{');
  final cuts = <int>{
    if (brace > 1) brace ~/ 2,
    if (brace > 0) brace,
    for (var at = brace < 0 ? size : brace + size; at < raw.length; at += size)
      at,
  }.toList()
    ..sort();
  final chunks = <String>[];
  var from = 0;
  for (final cut in cuts) {
    chunks.add(raw.substring(from, cut));
    from = cut;
  }
  chunks.add(raw.substring(from));
  return chunks;
}
