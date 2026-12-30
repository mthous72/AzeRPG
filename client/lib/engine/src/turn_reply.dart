/// Reading turn replies from less exact models, on the device (#407).
///
/// The backend has no counterpart (ADR-009), so this has no parity
/// fixtures. `parseProviderResponse` and `NarrationStream` are left as the
/// port; [readTurnReply] and [TurnReplyStream] read more replies around
/// them, and agree with each other on what the player is shown:
///
/// - a short lead-in before a `{"narration"` object is hidden, and the
///   object is read;
/// - turn-reply JSON on a line of its own after longer text is never
///   shown: the text is the narration, and the object's proposals are
///   applied when it reads as a turn reply (#653), as are those of a bare
///   proposals list (#694);
/// - proposals that run on from the story on the same line, inside the
///   narration's own text or after plain text, are never shown, and are
///   read when the reply has no others (#1174);
/// - text after the object is ignored;
/// - a single proposal object, a `null` proposals value and a `"Proposals"`
///   key are read;
/// - location and move proposals with another spelling of their type, a
///   flat shape or a `reason` that is not text are read.
library;

import 'py_json.dart';
import 'py_text.dart';
import 'reply_json.dart';
import 'speaker_tag_names.dart';
import 'speaker_tags.dart';
import 'turn_output.dart';

/// How far into a plain reply a `{"narration"` object may start (#407).
const leadInLimit = 400;

/// The longest proposal `reason` kept, as `TurnProposal` allows.
const _reasonLength = 1000;

/// The proposal types the engine reads. Others are unknown, and logged
/// only as a short sanitised word.
const knownTurnProposalTypes = [
  'npc_state',
  'location',
  'move',
  'memory',
  'relationship',
  'world_fact',
  'continuity_warning',
  'beat_transition',
  'mechanical_change',
  'cast_activity',
  'scene_cast',
  'fight',
  'hazard',
  'feature',
  'time_passed',
  'standing',
  'relationship_status',
  'commitment',
];

/// The most proposals [turnReplySchema] allows, well above what a turn needs.
const maxSchemaProposals = 20;

/// The JSON schema of a turn reply (#1162), for a provider that can hold a
/// model to one: the narration first, so it still streams, then proposals
/// in the shape every contract gives them. What `updates` holds is left
/// open: the engine checks it, and what it may hold differs by campaign.
/// With [updatesOnly], the schema of a follow-up that asks for the
/// proposals alone (#694).
Map<String, Object?> turnReplySchema({bool updatesOnly = false}) {
  const proposal = <String, Object?>{
    'type': 'object',
    'properties': {
      'type': {'type': 'string', 'enum': knownTurnProposalTypes},
      'updates': {'type': 'object'},
      'reason': {'type': 'string'},
    },
    'required': ['type', 'updates', 'reason'],
    'additionalProperties': false,
  };
  return {
    'type': 'object',
    'properties': {
      if (!updatesOnly) 'narration': {'type': 'string'},
      'proposals': {
        'type': 'array',
        'items': proposal,
        // One host's model filled the reply with empty proposals without it.
        'maxItems': maxSchemaProposals,
      },
    },
    'required': [if (!updatesOnly) 'narration', 'proposals'],
    'additionalProperties': false,
  };
}

/// Repair words for [TurnReply.repairs]. Never model text.
abstract final class TurnReplyRepair {
  /// Text before the JSON object was hidden and ignored.
  static const textBeforeRemoved = 'text_before_removed';

  /// Text after the JSON object was ignored.
  static const textAfterRemoved = 'text_after_removed';

  /// The proposals were under a key such as `"Proposals"`.
  static const proposalsKeyCase = 'proposals_key_case';

  /// A single proposal object was read as a list of one.
  static const proposalsWrapped = 'proposals_wrapped';

  /// A `null` proposals value was read as none.
  static const proposalsNull = 'proposals_null';

  /// A location or move type was spelled another way, such as `"Location"`.
  static const proposalTypeNormalized = 'proposal_type_normalized';

  /// A location or move proposal had its fields beside `type`, or a move
  /// gave its place as the whole `updates`.
  static const proposalFieldsMoved = 'proposal_fields_moved';

  /// A location or move `reason` that was not text was left out, or a long
  /// one was cut.
  static const reasonDropped = 'reason_dropped';

  /// A turn-reply object on a line after longer text was read for its
  /// proposals and hidden; the text before it is the narration (#653).
  static const lateObjectRead = 'late_object_read';

  /// JSON on a line after the text that looked like a turn reply but could
  /// not be read as one, such as one cut off, was hidden (#653). Nothing in
  /// it was applied.
  static const lateJsonRemoved = 'late_json_removed';

  /// Proposals that ran on from the story's last line were hidden (#1174).
  /// They were read only when whole, and when the reply had no others.
  static const runOnProposalsRemoved = 'run_on_proposals_removed';

  static const values = [
    textBeforeRemoved,
    textAfterRemoved,
    proposalsKeyCase,
    proposalsWrapped,
    proposalsNull,
    proposalTypeNormalized,
    proposalFieldsMoved,
    reasonDropped,
    lateObjectRead,
    lateJsonRemoved,
    runOnProposalsRemoved,
  ];
}

/// Problem words for [TurnReply.problem]. Never model text.
abstract final class TurnReplyProblem {
  /// The object does not decode.
  static const notJson = 'not_json';

  /// The object never closes.
  static const cutOff = 'cut_off';

  /// The narration is missing, blank or not text.
  static const noNarration = 'no_narration';

  /// The proposals are not a list, an object or null.
  static const proposalsNotList = 'proposals_not_a_list';

  /// A proposal is not an object.
  static const proposalNotObject = 'proposal_not_an_object';

  /// The proposals were written inside the narration's own text (#1162): a
  /// model held to a schema may forget to end the narration first.
  static const proposalsInNarration = 'proposals_in_narration';

  static const values = [
    notJson,
    cutOff,
    noNarration,
    proposalsNotList,
    proposalNotObject,
    proposalsInNarration,
  ];
}

/// Where the reply's JSON was found.
abstract final class TurnReplyFormat {
  /// The reply starts with the object, maybe inside a fence.
  static const structured = 'structured';

  /// The object came after a short lead-in, which was hidden.
  static const afterText = 'structured_after_text';

  /// The object came on a line after longer text, which is the narration
  /// (#653).
  static const textThenObject = 'text_then_structured';

  /// No JSON object was read: the whole reply is narration.
  static const plain = 'plain';
}

/// A whole turn reply, as [readTurnReply] read it.
class TurnReply {
  const TurnReply({
    required this.narration,
    this.proposals = const [],
    required this.format,
    this.repairs = const {},
    this.problem,
  });

  /// The narration the player was shown, or '' when [problem] is set.
  final String narration;

  /// The proposals, each a copy with its envelope normalised.
  final List<Map<String, dynamic>> proposals;

  /// One of the [TurnReplyFormat] words.
  final String format;

  /// The [TurnReplyRepair] words for what was read loosely.
  final Set<String> repairs;

  /// A [TurnReplyProblem] word when the reply cannot be read, else null.
  final String? problem;
}

bool _isJsonSpace(int unit) =>
    unit == 0x20 || unit == 0x09 || unit == 0x0a || unit == 0x0d;

const _narrationKey = '"narration"';

/// The index of the `{` that starts a `{"narration":` object in [text] at
/// most [leadInLimit] characters in, allowing white space after `{` and
/// around the colon. -1 when there is none. Null when [complete] is false
/// and more text could still make one.
///
/// Once it gives an index or -1 for some text, it gives the same for any
/// longer text that starts with it, so a stream and a whole reply agree.
int? leadInObjectStart(String text, {required bool complete}) {
  var from = 0;
  while (true) {
    final start = text.indexOf('{', from);
    if (start < 0 || start > leadInLimit) break;
    switch (_matchesNarrationKey(text, start)) {
      case true:
        return start;
      case null:
        // Cut off part way: more text decides it.
        if (!complete) return null;
      case false:
        break;
    }
    from = start + 1;
  }
  // A `{` may still come within the limit.
  if (!complete && text.length <= leadInLimit) return null;
  return -1;
}

/// Whether `{` at [start] opens `{ "narration" :`: true, false, or null
/// when [text] ends before it is known.
bool? _matchesNarrationKey(String text, int start) {
  var i = start + 1;
  while (i < text.length && _isJsonSpace(text.codeUnitAt(i))) {
    i++;
  }
  for (var k = 0; k < _narrationKey.length; k++, i++) {
    if (i >= text.length) return null;
    if (text.codeUnitAt(i) != _narrationKey.codeUnitAt(k)) return false;
  }
  while (i < text.length && _isJsonSpace(text.codeUnitAt(i))) {
    i++;
  }
  if (i >= text.length) return null;
  return text.codeUnitAt(i) == 0x3a;
}

/// A speaker tag (see `speaker_tags.dart`), which JSON never starts with. A
/// quote mark or colon in it would be a badly written object instead. The
/// second closing brace may be missing (#1176).
final _tagFirst = RegExp(r'^\{\{[^{}"\x27:\s][^{}"\x27:\n]{0,39}\}');

/// The start of [_tagFirst], cut off.
final _tagFirstOpen = RegExp(
  r'^\{(?:\{(?:[^{}"\x27:\s][^{}"\x27:\n]{0,39})?)?$',
);

/// Whether the reply [text] is a story that opens with a speaker tag, maybe
/// in a code fence (#1181). Null when [complete] is false and more text
/// could still make it one.
bool? _opensOnSpeakerTag(String text, {required bool complete}) {
  final String body;
  if (complete) {
    body = stripCodeFence(text);
  } else {
    final stripped = pyLstrip(text);
    final lineEnd = stripped.indexOf('\n');
    body = !stripped.startsWith('```')
        ? stripped
        : lineEnd < 0
        ? ''
        : pyLstrip(stripped.substring(lineEnd + 1));
  }
  if (_tagFirst.hasMatch(body)) return true;
  return !complete && _tagFirstOpen.hasMatch(body) ? null : false;
}

/// Reads a whole turn reply [raw]. Never throws.
///
/// A reply that opens with a speaker tag is a story (see
/// [_opensOnSpeakerTag]) and is read as plain text. Any other reply that
/// starts with `{` (maybe inside a fence) is read as the port reads it; when
/// that fails, the first balanced object is read and the text after it
/// ignored. A reply kept as plain text is read from a `{"narration"` object
/// that starts within [leadInLimit] characters (see [leadInObjectStart]).
/// With none, turn-reply JSON on a later line of its own is cut off with
/// everything after it (see [lateObjectCut]) and read for its proposals when
/// it can be; with none of that either the reply is plain narration, as the
/// port has it.
TurnReply readTurnReply(String raw) {
  final repairs = <String>{};
  final body = stripCodeFence(raw);
  if (body.startsWith('{') && !_opensOnSpeakerTag(raw, complete: true)!) {
    Object? decoded;
    try {
      decoded = pyJsonDecode(body);
    } on FormatException {
      final end = balancedObjectEnd(body, 0);
      if (end == null) {
        return _failed(TurnReplyFormat.structured, TurnReplyProblem.cutOff);
      }
      try {
        decoded = pyJsonDecode(body.substring(0, end));
      } on FormatException {
        return _failed(TurnReplyFormat.structured, TurnReplyProblem.notJson);
      }
      repairs.add(TurnReplyRepair.textAfterRemoved);
    }
    return _read(decoded, TurnReplyFormat.structured, repairs);
  }
  final start = leadInObjectStart(raw, complete: true)!;
  if (start < 0) return _plainReply(raw);
  repairs.add(TurnReplyRepair.textBeforeRemoved);
  final end = balancedObjectEnd(raw, start);
  if (end == null) {
    return _failed(TurnReplyFormat.afterText, TurnReplyProblem.cutOff);
  }
  final Object? decoded;
  try {
    decoded = pyJsonDecode(raw.substring(start, end));
  } on FormatException {
    return _failed(TurnReplyFormat.afterText, TurnReplyProblem.notJson);
  }
  var rest = pyStrip(raw.substring(end));
  if (rest.startsWith('```')) rest = pyStrip(rest.substring(3));
  if (rest.isNotEmpty) repairs.add(TurnReplyRepair.textAfterRemoved);
  return _read(decoded, TurnReplyFormat.afterText, repairs);
}

/// The state updates a follow-up request recovered for a reply that came
/// with no JSON object (#694), read as a whole reply's are.
///
/// [reply] is the follow-up's text: an object with `"proposals"`, maybe
/// in a fence or with text around it. [narration] is the narration the
/// player was shown, and is the result's narration whatever [reply] holds:
/// the follow-up never changes the story. Null when [reply] holds no
/// object, the object has no proposals key, or its proposals cannot be
/// read.
TurnReply? readRecoveredUpdates(String reply, String narration) {
  final Map<String, dynamic> object;
  try {
    object = readReplyObject(reply);
  } on FormatException {
    return null;
  }
  if (!object.keys.any((key) => key.toLowerCase() == 'proposals')) {
    return null;
  }
  final read = _read(
    {...object, 'narration': narration},
    TurnReplyFormat.structured,
    <String>{},
  );
  return read.problem == null ? read : null;
}

/// A reply with no object at its start or in its lead-in: plain, or text
/// with turn-reply JSON on a later line (#653).
///
/// The text before the JSON is the narration, not the object's own
/// narration: [TurnReplyStream] has already shown that text, and a turn
/// saves only the narration the player was shown.
TurnReply _plainReply(String raw) {
  final (:end, :object) = lateObjectCut(raw, complete: true);
  // Proposals on the story's own last line (#1174), before any such line.
  final runOn = runOnProposalsCut(raw.substring(0, end), complete: true);
  if (runOn.list case final list?) {
    final narration = raw.substring(0, runOn.end);
    const repairs = {TurnReplyRepair.runOnProposalsRemoved};
    final proposals = _listAt(raw, list);
    final read = _read(
      {'narration': narration, 'proposals': proposals ?? const <Object>[]},
      TurnReplyFormat.textThenObject,
      {...repairs},
    );
    if (pyStrip(narration).isEmpty) return read;
    // Cut off, or not a list of proposals: hidden, and nothing is applied.
    return proposals != null && read.problem == null
        ? read
        : TurnReply(
            narration: narration,
            format: TurnReplyFormat.plain,
            repairs: repairs,
          );
  }
  if (object == null) {
    return TurnReply(narration: raw, format: TurnReplyFormat.plain);
  }
  final narration = raw.substring(0, end);
  if (pyStrip(narration).isEmpty) {
    return _failed(
      TurnReplyFormat.textThenObject,
      TurnReplyProblem.noNarration,
    );
  }
  final list = raw.codeUnitAt(object) == _bracket;
  final objectEnd = list
      ? _balancedEnd(raw, object)
      : balancedObjectEnd(raw, object);
  Object? decoded;
  if (objectEnd != null) {
    try {
      decoded = pyJsonDecode(raw.substring(object, objectEnd));
    } on FormatException {
      decoded = null;
    }
  }
  // A bare proposals list is read as the object's proposals (#694).
  if (list && decoded is List) {
    decoded = <String, dynamic>{'narration': narration, 'proposals': decoded};
  }
  final read = decoded == null
      ? null
      : _read(decoded, TurnReplyFormat.textThenObject, <String>{});
  if (read == null || read.problem != null) {
    // Cut off, or not a turn reply: hidden all the same, and nothing in it
    // is applied.
    return TurnReply(
      narration: narration,
      format: TurnReplyFormat.plain,
      repairs: const {TurnReplyRepair.lateJsonRemoved},
    );
  }
  var rest = pyStrip(raw.substring(objectEnd!));
  if (rest.startsWith('```')) rest = pyStrip(rest.substring(3));
  return TurnReply(
    narration: narration,
    proposals: read.proposals,
    format: TurnReplyFormat.textThenObject,
    repairs: {
      ...read.repairs,
      TurnReplyRepair.lateObjectRead,
      if (rest.isNotEmpty) TurnReplyRepair.textAfterRemoved,
    },
  );
}

/// What a line may start with to open turn-reply JSON (#653): after `{`,
/// these pieces in turn, with JSON white space before each. A proposal of
/// any known type counts (#694: a reasoning model wrote a
/// `continuity_warning` on its own line after the prose).
final _lateOpeners = [
  ['"narration"', ':'],
  ['"proposals"', ':'],
  ['"Proposals"', ':'],
  for (final type in knownTurnProposalTypes) ['"type"', ':', '"$type"'],
];

/// What a line may start with, after `[`, to open a bare proposals list
/// (#694): a known proposal, as in [_lateOpeners].
final _lateListOpeners = [
  for (final type in knownTurnProposalTypes) ['{', '"type"', ':', '"$type"'],
];

const _bracket = 0x5b;

/// Where a plain reply's narration ends, and where turn-reply JSON after it
/// starts (#653).
///
/// The JSON counts only at the start of a line, maybe after spaces, or
/// after a code fence line and blank lines: a `{` whose first key is
/// `"narration"` or `"proposals"`, or a proposal of a known type starting
/// `"type"` (see [_lateOpeners]), or a `[` that opens a list of such
/// proposals (#694). A brace inside the prose, or a line that starts with
/// one that opens anything else, is never cut.
///
/// [object] is the index of that `{` or `[`, or null when there is none
/// (yet).
/// [end] is where the narration ends: before the JSON's line, less the
/// white space before it, or all of [text] when there is none and
/// [complete] is true. When [complete] is false [end] is how much can be
/// shown so far: it holds back white space at the end and a line that may
/// still open the JSON, never goes down as more text comes, and never
/// passes the [end] of the whole reply.
({int end, int? object}) lateObjectCut(String text, {required bool complete}) {
  var line = 0;
  while (true) {
    final opens = _lineOpensReply(text, line, complete: complete);
    if (opens == null) return (end: _beforeSpace(text, line), object: null);
    if (opens >= 0) return (end: _beforeSpace(text, line), object: opens);
    final next = text.indexOf('\n', line);
    if (next < 0) break;
    line = next + 1;
  }
  return (
    end: complete ? text.length : _beforeSpace(text, text.length),
    object: null,
  );
}

/// [end] moved back over JSON white space in [text].
int _beforeSpace(String text, int end) {
  while (end > 0 && _isJsonSpace(text.codeUnitAt(end - 1))) {
    end--;
  }
  return end;
}

const _brace = 0x7b;
const _backtick = 0x60;
const _newline = 0x0a;

/// Whether the line starting at [line] opens turn-reply JSON: the index of
/// its `{`, -1 when it does not, or null when [complete] is false and more
/// text could still decide it.
int? _lineOpensReply(String text, int line, {required bool complete}) {
  int? undecided() => complete ? -1 : null;
  int? opensAt(int brace) => switch (_opensReply(text, brace)) {
    true => brace,
    false => -1,
    null => undecided(),
  };
  var i = line;
  while (i < text.length && _isLineSpace(text.codeUnitAt(i))) {
    i++;
  }
  if (i >= text.length) return undecided();
  final first = text.codeUnitAt(i);
  if (first == _brace || first == _bracket) return opensAt(i);
  if (first != _backtick) return -1;
  // A code fence line, then maybe blank lines, then the JSON.
  for (var k = 1; k < 3; k++) {
    if (i + k >= text.length) return undecided();
    if (text.codeUnitAt(i + k) != _backtick) return -1;
  }
  var lineEnd = text.indexOf('\n', i);
  while (true) {
    if (lineEnd < 0) return undecided();
    var j = lineEnd + 1;
    while (j < text.length &&
        text.codeUnitAt(j) != _newline &&
        _isJsonSpace(text.codeUnitAt(j))) {
      j++;
    }
    if (j >= text.length) return undecided();
    final unit = text.codeUnitAt(j);
    if (unit == _newline) {
      lineEnd = j;
    } else {
      return unit == _brace || unit == _bracket ? opensAt(j) : -1;
    }
  }
}

bool _isLineSpace(int unit) => unit == 0x20 || unit == 0x09;

/// Whether `{` at [start] opens one of [_lateOpeners]: true, false, or null
/// when [text] ends before it is known.
bool? _opensReply(String text, int start) {
  bool? result = false;
  final openers = text.codeUnitAt(start) == _bracket
      ? _lateListOpeners
      : _lateOpeners;
  for (final pieces in openers) {
    switch (_piecesFollow(text, start + 1, pieces)) {
      case true:
        return true;
      case null:
        result = null;
      case false:
        break;
    }
  }
  return result;
}

/// Whether [pieces] come in turn from [from] in [text], each after JSON
/// white space: true, false, or null when [text] ends before it is known.
bool? _piecesFollow(String text, int from, List<String> pieces) {
  var i = from;
  for (final piece in pieces) {
    while (i < text.length && _isJsonSpace(text.codeUnitAt(i))) {
      i++;
    }
    for (var k = 0; k < piece.length; k++, i++) {
      if (i >= text.length) return null;
      if (text.codeUnitAt(i) != piece.codeUnitAt(k)) return false;
    }
  }
  return true;
}

/// The index just after the `]` or `}` that closes the `[` or `{` at
/// [start], skipping brackets inside JSON strings. Null when it is never
/// closed.
int? _balancedEnd(String text, int start) {
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var i = start; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (unit == 0x5c) {
        escaped = true;
      } else if (unit == 0x22) {
        inString = false;
      }
    } else if (unit == 0x22) {
      inString = true;
    } else if (unit == _brace || unit == _bracket) {
      depth++;
    } else if (unit == 0x7d || unit == 0x5d) {
      depth--;
      if (depth == 0) return i + 1;
    }
  }
  return null;
}

/// Where the story in [text] ends when the reply's proposals run on from it
/// on the same line, as `", "proposals": [{` (#1174), and where their list
/// starts. A model held to a schema writes this inside the narration when it
/// escapes the quote mark that should have ended it.
///
/// A whole reply quoted in the story, such as JSON the player typed, has its
/// own `"narration"` key first and is never cut.
///
/// [list] is the index of the `[`, or null when there is none (yet). [end]
/// is where the story ends, or all of [text] when there is none and
/// [complete] is true. When [complete] is false [end] is how much can be
/// shown so far: it holds back a quote mark that may still open the
/// proposals, never goes down as more text comes, and never passes the
/// [end] of the whole text.
({int end, int? list}) runOnProposalsCut(
  String text, {
  required bool complete,
}) {
  final quoted = text.indexOf(_narrationKey);
  for (var i = text.indexOf('"'); i >= 0; i = text.indexOf('"', i + 1)) {
    if (quoted >= 0 && quoted <= i) break;
    switch (_opensRunOn(text, i)) {
      case true:
        return (
          end: _closesSpeech(text, i) ? i + 1 : i,
          list: text.indexOf('[', i),
        );
      case null:
        if (!complete) return (end: i, list: null);
      case false:
        break;
    }
  }
  return (end: text.length, list: null);
}

/// Whether the quote mark at [quote] is followed by the proposals key and a
/// list that is empty or holds objects: true, false, or null when [text]
/// ends before it is known.
bool? _opensRunOn(String text, int quote) {
  const key = [',', '"proposals"', ':', '['];
  final object = _piecesFollow(text, quote + 1, const [...key, '{']);
  if (object ?? true) return object;
  return _piecesFollow(text, quote + 1, const [...key, ']']);
}

/// Whether the quote mark at [quote] also ends a line of speech: its line
/// has one still open. Not when it follows a speaker tag, where the speech
/// never came (see [endsOnOpeningTag]).
bool _closesSpeech(String text, int quote) {
  final line = text.substring(text.lastIndexOf('\n', quote) + 1, quote);
  return '"'.allMatches(line).length.isOdd && !endsOnOpeningTag(line);
}

/// The JSON list that starts at [start] in [text], or null when it is cut
/// off or does not decode.
Object? _listAt(String text, int start) {
  final end = _balancedEnd(text, start);
  if (end == null) return null;
  try {
    return pyJsonDecode(text.substring(start, end));
  } on FormatException {
    return null;
  }
}

TurnReply _failed(String format, String problem) =>
    TurnReply(narration: '', format: format, problem: problem);

/// The reply's own `proposals": [` run into the story text with no quote
/// mark before it. With one, see [runOnProposalsCut].
final _proposalsKey = RegExp(r'(?<!")proposals"\s*:\s*\[');

/// The narration and proposals of a decoded reply object.
TurnReply _read(Object? decoded, String format, Set<String> repairs) {
  TurnReply failed(String problem) => TurnReply(
    narration: '',
    format: format,
    repairs: repairs,
    problem: problem,
  );
  if (decoded is! Map<String, dynamic>) {
    return failed(TurnReplyProblem.notJson);
  }
  final told = decoded['narration'];
  if (told is! String) return failed(TurnReplyProblem.noNarration);
  final (:end, :list) = runOnProposalsCut(told, complete: true);
  final narration = told.substring(0, end);
  if (list != null) repairs.add(TurnReplyRepair.runOnProposalsRemoved);
  if (pyStrip(narration).isEmpty) {
    return failed(TurnReplyProblem.noNarration);
  }
  if (_proposalsKey.hasMatch(narration)) {
    return failed(TurnReplyProblem.proposalsInNarration);
  }
  Object? proposals;
  if (decoded.containsKey('proposals')) {
    proposals = decoded['proposals'];
  } else {
    final key = decoded.keys
        .where((key) => key.toLowerCase() == 'proposals')
        .firstOrNull;
    if (key != null) {
      repairs.add(TurnReplyRepair.proposalsKeyCase);
      proposals = decoded[key];
    } else {
      proposals = const [];
    }
  }
  if (list != null &&
      (proposals == null || proposals is List && proposals.isEmpty)) {
    // Left out when it is cut off or not a list of proposals.
    final runOn = _listAt(told, list);
    proposals =
        runOn is List && runOn.every((item) => item is Map<String, dynamic>)
        ? runOn
        : const [];
  }
  if (proposals == null) {
    repairs.add(TurnReplyRepair.proposalsNull);
    proposals = const [];
  } else if (proposals is Map) {
    repairs.add(TurnReplyRepair.proposalsWrapped);
    proposals = [proposals];
  }
  if (proposals is! List) return failed(TurnReplyProblem.proposalsNotList);
  if (!proposals.every((item) => item is Map<String, dynamic>)) {
    return failed(TurnReplyProblem.proposalNotObject);
  }
  return TurnReply(
    narration: narration,
    proposals: [
      for (final proposal in proposals.cast<Map<String, dynamic>>())
        _envelope(proposal, repairs),
    ],
    format: format,
    repairs: repairs,
  );
}

const _locationType = 'location';
const _moveType = 'move';

/// The canonical type for another spelling of `location` or `move`.
const _typeSynonyms = {
  'location': _locationType,
  'place': _locationType,
  'move': _moveType,
  'move_to': _moveType,
};

final _spacesOrHyphens = RegExp(r'[\s-]+');

/// A copy of [proposal] with a location or move envelope normalised.
Map<String, dynamic> _envelope(
  Map<String, dynamic> proposal,
  Set<String> repairs,
) {
  final result = Map<String, dynamic>.of(proposal);
  final type = result['type'];
  if (type is! String) return result;
  final canonical =
      _typeSynonyms[pyStrip(type)
          .toLowerCase()
          .replaceAll(_spacesOrHyphens, '_')];
  if (canonical == null) return result;
  if (canonical != type) {
    result['type'] = canonical;
    repairs.add(TurnReplyRepair.proposalTypeNormalized);
  }
  if (!result.containsKey('updates') &&
      !result.containsKey('data') &&
      !result.containsKey('payload')) {
    final moved = {
      for (final entry in result.entries)
        if (!const {'id', 'type', 'source', 'reason'}.contains(entry.key))
          entry.key: entry.value,
    };
    if (moved.isNotEmpty) {
      result.removeWhere((key, _) => moved.containsKey(key));
      result['updates'] = moved;
      repairs.add(TurnReplyRepair.proposalFieldsMoved);
    }
  }
  if (canonical == _moveType && result['updates'] is String) {
    result['updates'] = <String, dynamic>{'name': result['updates']};
    repairs.add(TurnReplyRepair.proposalFieldsMoved);
  }
  if (result.containsKey('reason')) {
    final reason = result['reason'];
    if (reason is! String) {
      result.remove('reason');
      repairs.add(TurnReplyRepair.reasonDropped);
    } else if (pyLen(reason) > _reasonLength) {
      result['reason'] = pySlice(reason, 0, _reasonLength);
      repairs.add(TurnReplyRepair.reasonDropped);
    }
  }
  return result;
}

/// Streams a turn reply as [NarrationStream] does, but hides a short
/// lead-in before a `{"narration"` object (#407).
///
/// A reply that starts with `{` (maybe inside a fence) streams exactly as
/// [NarrationStream] streams it. A reply it calls plain is held back until
/// [leadInObjectStart] decides: when an object starts within
/// [leadInLimit] characters only its narration is given out, else the
/// reply is given out as [lateObjectCut] allows: up to a line that opens
/// turn-reply JSON, which is held back with everything after it, so the
/// player never sees it (#653). White space at the end of the text so far
/// waits for more text, as the narration leaves it out before such a line.
///
/// In every case the text stops where [runOnProposalsCut] ends it (#1174),
/// so a quote mark at the end of the text so far waits for what follows it.
///
/// With [speakers], a name the model wrote a speaker tag in place of is put
/// back (#1406, see [nameTaggedSubjects]): the few words after such a tag
/// wait until they can be told.
class TurnReplyStream {
  TurnReplyStream({SpeakerCast? speakers})
    : _speakers = speakers ?? SpeakerCast.empty;

  final SpeakerCast _speakers;

  final _first = NarrationStream();
  NarrationStream? _object;
  var _held = '';

  /// How much of [_held] the first stream has had.
  var _fed = 0;

  /// Whether the format is decided: by the first stream, or by a speaker
  /// tag at the start.
  var _firstDecided = false;

  /// Whether the reply is plain: given out up to any turn-reply JSON.
  var _plain = false;

  /// The story so far, before [runOnProposalsCut] and [nameTaggedSubjects].
  var _story = '';

  /// Everything given out so far.
  String get emitted => _emitted;
  var _emitted = '';

  /// Whether the reply turned out to hold a JSON object.
  bool get structured => _first.structured || (_object?.structured ?? false);

  /// Whether the narration's JSON string has ended on the tag of a line
  /// that never came (see [endsOnOpeningTag]): the story is cut short, and
  /// what follows is no use.
  bool get cutAtTag => narrationClosed && endsOnOpeningTag(_emitted);

  /// Whether the narration's JSON string has ended.
  bool get narrationClosed => _first.closed || (_object?.closed ?? false);

  /// Adds [chunk] and returns the new text for the player, which may be
  /// empty.
  String feed(String chunk) {
    if (_object case final object?) return _out(object.feed(chunk));
    if (_plain) {
      _held += chunk;
      return _plainOut(complete: false);
    }
    if (_first.structured) return _out(_first.feed(chunk));
    if (_firstDecided) {
      // Plain per the port, waiting on the lead-in.
      _held += chunk;
      return _leadIn(complete: false);
    }
    _held += chunk;
    switch (_opensOnSpeakerTag(_held, complete: false)) {
      case null:
        return '';
      case true:
        _firstDecided = true;
        return _leadIn(complete: false);
      case false:
        break;
    }
    final delta = _feedFirst();
    if (_first.structured) {
      _firstDecided = true;
      return _out(delta);
    }
    if (delta.isEmpty) return '';
    // The port calls it plain.
    _firstDecided = true;
    return _leadIn(complete: false);
  }

  /// Gives the first stream what it has not had of the reply so far.
  String _feedFirst() {
    final text = _held.substring(_fed);
    _fed = _held.length;
    return _first.feed(text);
  }

  /// Gives out anything held back.
  String finish() {
    if (_object case final object?) return _out(object.finish(), last: true);
    if (_plain) return _plainOut(complete: true);
    // A reply that ends on what could have become a tag.
    final held = _firstDecided ? '' : _feedFirst();
    if (_first.structured) return _out(held + _first.finish(), last: true);
    return _leadIn(complete: true);
  }

  String _leadIn({required bool complete}) {
    final start = leadInObjectStart(_held, complete: complete);
    if (start == null) return '';
    if (start < 0) {
      _plain = true;
      return _plainOut(complete: complete);
    }
    final object = _object = NarrationStream();
    final text = object.feed(_held.substring(start));
    return _out(complete ? text + object.finish() : text, last: complete);
  }

  /// What of the plain reply can be given out that has not been yet.
  String _plainOut({required bool complete}) {
    final (:end, object: _) = lateObjectCut(_held, complete: complete);
    return _out(
      end <= _story.length ? '' : _held.substring(_story.length, end),
      last: complete,
    );
  }

  /// Adds [text] to the story and returns what of it can be given out now.
  /// Nothing more comes when [last], or once the narration has ended.
  String _out(String text, {bool last = false}) {
    _story += text;
    final (:end, list: _) = runOnProposalsCut(
      _story,
      complete: last || narrationClosed,
    );
    final story = nameTaggedSubjects(
      _story.substring(0, end),
      _speakers,
      complete: last || narrationClosed,
    );
    if (story.length <= _emitted.length) return '';
    final shown = story.substring(_emitted.length);
    _emitted += shown;
    return shown;
  }
}
