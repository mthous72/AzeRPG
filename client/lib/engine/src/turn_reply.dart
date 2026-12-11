/// Reading turn replies from less exact models, on the device (#407).
///
/// The backend has no counterpart (ADR-009), so this has no parity
/// fixtures. `parseProviderResponse` and `NarrationStream` are left as the
/// port; [readTurnReply] and [TurnReplyStream] read more replies around
/// them, and agree with each other on what the player is shown:
///
/// - a short lead-in before a `{"narration"` object is hidden, and the
///   object is read;
/// - text after the object is ignored;
/// - a single proposal object, a `null` proposals value and a `"Proposals"`
///   key are read;
/// - location and move proposals with another spelling of their type, a
///   flat shape or a `reason` that is not text are read.
library;

import 'py_json.dart';
import 'py_text.dart';
import 'reply_json.dart';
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
];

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

  static const values = [
    textBeforeRemoved,
    textAfterRemoved,
    proposalsKeyCase,
    proposalsWrapped,
    proposalsNull,
    proposalTypeNormalized,
    proposalFieldsMoved,
    reasonDropped,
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

  static const values = [
    notJson,
    cutOff,
    noNarration,
    proposalsNotList,
    proposalNotObject,
  ];
}

/// Where the reply's JSON was found.
abstract final class TurnReplyFormat {
  /// The reply starts with the object, maybe inside a fence.
  static const structured = 'structured';

  /// The object came after a short lead-in, which was hidden.
  static const afterText = 'structured_after_text';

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

/// Reads a whole turn reply [raw]. Never throws.
///
/// A reply that starts with `{` (maybe inside a fence) is read as the port
/// reads it; when that fails, the first balanced object is read and the
/// text after it ignored. A reply the port keeps as plain text is read
/// from a `{"narration"` object that starts within [leadInLimit]
/// characters (see [leadInObjectStart]); with none it is plain narration,
/// as the port has it.
TurnReply readTurnReply(String raw) {
  final repairs = <String>{};
  final body = stripCodeFence(raw);
  if (body.startsWith('{')) {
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
  if (start < 0) {
    return TurnReply(narration: raw, format: TurnReplyFormat.plain);
  }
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

TurnReply _failed(String format, String problem) =>
    TurnReply(narration: '', format: format, problem: problem);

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
  final narration = decoded['narration'];
  if (narration is! String || pyStrip(narration).isEmpty) {
    return failed(TurnReplyProblem.noNarration);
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
  final canonical = _typeSynonyms[
      pyStrip(type).toLowerCase().replaceAll(_spacesOrHyphens, '_')];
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
/// whole reply is.
class TurnReplyStream {
  final _first = NarrationStream();
  NarrationStream? _object;
  var _held = '';

  /// Whether the first stream decided its format.
  var _firstDecided = false;

  /// Whether the reply is plain and passes straight through.
  var _plain = false;

  /// Everything given out so far.
  String get emitted => _emitted;
  var _emitted = '';

  /// Whether the reply turned out to hold a JSON object.
  bool get structured => _first.structured || (_object?.structured ?? false);

  /// Adds [chunk] and returns the new text for the player, which may be
  /// empty.
  String feed(String chunk) {
    if (_object case final object?) return _out(object.feed(chunk));
    if (_plain) return _out(chunk);
    if (_first.structured) return _out(_first.feed(chunk));
    if (_firstDecided) {
      // Plain per the port, waiting on the lead-in.
      _held += chunk;
      return _leadIn(complete: false);
    }
    _held += chunk;
    final delta = _first.feed(chunk);
    if (_first.structured) {
      _firstDecided = true;
      return _out(delta);
    }
    if (delta.isEmpty) return '';
    // The port calls it plain.
    _firstDecided = true;
    return _leadIn(complete: false);
  }

  /// Gives out anything held back.
  String finish() {
    if (_object case final object?) return _out(object.finish());
    if (_plain) return '';
    if (_firstDecided && _first.structured) return _out(_first.finish());
    return _leadIn(complete: true);
  }

  String _leadIn({required bool complete}) {
    final start = leadInObjectStart(_held, complete: complete);
    if (start == null) return '';
    if (start < 0) {
      _plain = true;
      return _out(_held);
    }
    final object = _object = NarrationStream();
    final text = object.feed(_held.substring(start));
    return _out(complete ? text + object.finish() : text);
  }

  String _out(String text) {
    _emitted += text;
    return text;
  }
}
