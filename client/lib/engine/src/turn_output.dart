/// The turn output contract, and parsing of what the model returns: a port
/// of `backend/app/engine/turn_output.py`.
///
/// [structuredOutputContract] tells the model how to reply;
/// [parseProviderResponse] reads the whole reply and [NarrationStream]
/// picks the player-visible narration out of it while it streams.
library;

import 'errors.dart';
import 'py_json.dart';
import 'py_text.dart';

// The fields a proposal may update. `NpcStateUpdates.fieldDescriptions`
// holds the same text, and a test checks the two agree.
const _updateFields =
    '- "emotions": an object mapping a name to a number from -1.0 to 1.0\n'
    '- "relationships": an object mapping a name to a number from -1.0 to 1.0\n'
    '- "goals": a list of non-empty strings\n'
    '- "knowledge": a list of non-empty strings\n'
    '- "private_notes": a list of non-empty strings';

/// Added to every turn prompt so models know how to return state proposals.
const structuredOutputContract =
    'Respond with exactly one JSON object and nothing else: no Markdown and no code fences.\n'
    'Put "narration" first. It is the only text the player sees.\n'
    '{"narration": "<player-visible narration>", "proposals": [<zero or more proposals>]}\n'
    "Each proposal changes the primary NPC's state and is checked by the backend before it is applied:\n"
    '{"type": "npc_state", "updates": {...}, "reason": "<why the scene justifies it>"}\n'
    'Allowed "updates" fields, each optional:\n'
    '$_updateFields\n'
    'Never put director-only information in "narration". Use "proposals": [] when nothing changes.';

/// [structuredOutputContract] for a game master story (#780): there is no
/// player, so the narration is for the reader. The visibility value
/// "player" is the stored name of what the reader may know, and stays.
final gameMasterStructuredOutputContract = structuredOutputContract
    .replaceAll(
      'the only text the player sees',
      'the only text the reader sees',
    )
    .replaceAll('<player-visible narration>', '<narration>');

const invalidOutput = 'model_invalid_output';
const invalidOutputMessage =
    'The model returned a reply that could not be read. Try again.';

const _fence = '```';

TurnGenerationError _unreadable() =>
    const TurnGenerationError(invalidOutputMessage, code: invalidOutput);

/// [text] without the Markdown code fence a model may wrap around its
/// whole reply, and without surrounding white space.
String stripCodeFence(String text) => _stripCodeFence(text);

/// The text of a check decision in [reply]: without a code fence, and, when
/// the model reasoned in prose first (#1212), the object the reply ends
/// with. It is left as it is when there is no such object.
String decisionText(String reply) {
  final text = _stripCodeFence(reply);
  var end = text.trimRight();
  if (end.endsWith('```')) end = end.substring(0, end.length - 3).trimRight();
  if (!end.endsWith('}')) return text;
  // The first brace whose object runs to the end is the outermost.
  for (
    var start = end.indexOf('{');
    start >= 0;
    start = end.indexOf('{', start + 1)
  ) {
    final candidate = end.substring(start);
    try {
      final value = pyJsonDecode(candidate);
      if (value is Map && value.containsKey('check')) return candidate;
    } on FormatException {
      // Not the start of the object.
    }
  }
  return text;
}

/// Removes one Markdown code fence wrapped around the whole response.
String _stripCodeFence(String text) {
  final stripped = pyStrip(text);
  if (!stripped.startsWith(_fence)) return stripped;
  final lineEnd = stripped.indexOf('\n');
  var body = lineEnd < 0 ? '' : pyRstrip(stripped.substring(lineEnd + 1));
  if (body.endsWith(_fence)) {
    body = body.substring(0, body.length - _fence.length);
  }
  return pyStrip(body);
}

/// The narration and structured proposals in a model's whole reply.
///
/// A reply whose first character that is not a space is `{` (optionally
/// inside a code fence) is structured: an object with a required
/// `narration` string and an optional `proposals` list. Anything else,
/// including JSON that is not an object, is plain narration and is kept
/// exactly as received, so the saved narration always matches what was
/// streamed to the player.
///
/// Throws a [TurnGenerationError] with the code [invalidOutput] for a
/// structured reply that cannot be read.
(String narration, List<Map<String, dynamic>> proposals) parseProviderResponse(
  String raw,
) {
  final body = _stripCodeFence(raw);
  if (!body.startsWith('{')) return (raw, const []);
  final Object? payload;
  try {
    payload = pyJsonDecode(body);
  } on FormatException {
    throw _unreadable();
  }
  if (payload is! Map<String, dynamic>) throw _unreadable();
  final narration = payload['narration'];
  final proposals = payload.containsKey('proposals')
      ? payload['proposals']
      : const [];
  if (narration is! String ||
      pyStrip(narration).isEmpty ||
      proposals is! List ||
      !proposals.every((item) => item is Map<String, dynamic>)) {
    // No narration, or proposals that are not objects.
    throw _unreadable();
  }
  return (narration, proposals.cast<Map<String, dynamic>>());
}

/// Where the scan is relative to the top-level `narration` key.
enum _KeyState {
  /// Not reading a top-level key.
  other,

  /// The next top-level string is a key.
  key,

  /// Just read the key "narration"; a colon is next.
  narrationKey,

  /// After "narration": the next string is the narration.
  narrationValue,
}

/// Turns provider chunks into player-visible text as they arrive.
///
/// Plain-text replies pass through unchanged. For a structured reply only
/// the decoded value of the top-level `narration` string is given out;
/// proposals and any other fields are never sent to the player.
class NarrationStream {
  /// The longest escape that can be cut off where a chunk ends: all but
  /// the last character of a surrogate pair, `\uD83D\uDE0`.
  static const _maxPartialEscape = 11;

  var _buffer = '';
  bool? _structured;
  var _scan = 0;
  var _depth = 0;
  var _inString = false;
  var _escape = false;
  var _stringStart = 0;
  var _key = _KeyState.other;
  int? _valueStart;
  var _closed = false;

  /// Everything given out so far.
  String emitted = '';

  /// Whether the narration's JSON string has ended.
  bool get closed => _closed;

  /// Whether the reply turned out to be a JSON object.
  bool get structured => _structured ?? false;

  /// Adds [chunk] and returns the new text for the player, which may be
  /// empty.
  String feed(String chunk) {
    _buffer += chunk;
    if (_structured == null) {
      _decideMode();
      if (_structured == null) return '';
      if (_structured == false) return _emitPlain(_buffer);
    } else if (_structured == false) {
      return _emitPlain(chunk);
    }
    return _advance();
  }

  /// Gives out anything held back while the reply's format was undecided.
  String finish() {
    if (_structured != null) return '';
    _structured = false;
    return _emitPlain(_buffer);
  }

  String _emitPlain(String text) {
    emitted += text;
    return text;
  }

  void _decideMode() {
    final stripped = pyLstrip(_buffer);
    if (stripped.isEmpty) return;
    if (stripped.startsWith('{')) {
      _startStructured(_buffer.length - stripped.length);
    } else if (stripped.startsWith(_fence) || _fence.startsWith(stripped)) {
      final lineEnd = stripped.indexOf('\n');
      // Wait for the whole fence line.
      if (stripped.length < _fence.length || lineEnd < 0) return;
      final body = pyLstrip(stripped.substring(lineEnd + 1));
      if (body.isEmpty) return;
      if (body.startsWith('{')) {
        _startStructured(_buffer.length - body.length);
      } else {
        _structured = false;
      }
    } else {
      _structured = false;
    }
  }

  void _startStructured(int index) {
    _structured = true;
    _scan = index;
  }

  String _advance() {
    final buffer = _buffer;
    var index = _scan;
    while (index < buffer.length && !_closed) {
      final unit = buffer.codeUnitAt(index);
      if (_valueStart != null) {
        if (_stringCloses(unit)) {
          _closed = true;
          _scan = index;
          return _emitNarration(
            buffer.substring(_valueStart!, index),
            isFinal: true,
          );
        }
      } else if (_inString) {
        if (_stringCloses(unit)) {
          _inString = false;
          _endString(buffer.substring(_stringStart, index));
        }
      } else {
        _structureStep(unit, index);
      }
      index++;
    }
    _scan = index;
    if (_valueStart != null && !_closed) {
      return _emitNarration(
        buffer.substring(_valueStart!, index),
        isFinal: false,
      );
    }
    return '';
  }

  /// Steps through one character inside a string; true if it ends the
  /// string.
  bool _stringCloses(int unit) {
    if (_escape) {
      _escape = false;
      return false;
    }
    if (unit == 0x5c) {
      _escape = true;
      return false;
    }
    return unit == 0x22;
  }

  void _endString(String text) {
    if (_depth == 1 && _key == _KeyState.key) {
      _key = text == 'narration' ? _KeyState.narrationKey : _KeyState.other;
    }
  }

  void _openString(int start) {
    if (_key == _KeyState.narrationValue) {
      _valueStart = start;
      return;
    }
    _inString = true;
    _stringStart = start;
    if (_key == _KeyState.narrationKey) _key = _KeyState.other;
  }

  /// Steps through one character outside any string.
  void _structureStep(int unit, int index) {
    if (unit == 0x22) {
      _openString(index + 1);
    } else if (unit == 0x3a) {
      if (_key == _KeyState.narrationKey) _key = _KeyState.narrationValue;
    } else if (!isPySpace(unit)) {
      if (_key == _KeyState.narrationKey || _key == _KeyState.narrationValue) {
        _key = _KeyState.other;
      }
      if (unit == 0x7b || unit == 0x5b) {
        _depth++;
        _key = unit == 0x7b && _depth == 1 ? _KeyState.key : _KeyState.other;
      } else if (unit == 0x7d || unit == 0x5d) {
        _depth--;
      } else if (unit == 0x2c && _depth == 1) {
        _key = _KeyState.key;
      }
    }
  }

  String _emitNarration(String raw, {required bool isFinal}) {
    // A chunk can end inside an escape sequence: decode the longest prefix
    // that is complete. Invalid escapes are left for the final parse to
    // reject.
    String? decoded;
    final length = pyLen(raw);
    for (var cut = 0; cut < (isFinal ? 1 : _maxPartialEscape + 1); cut++) {
      if (cut > length) break;
      try {
        decoded = pyJsonDecode('"${pySlice(raw, 0, length - cut)}"') as String;
        break;
      } on FormatException {
        continue;
      }
    }
    if (decoded == null) return '';
    if (!isFinal && decoded.isNotEmpty) {
      final last = decoded.codeUnitAt(decoded.length - 1);
      if (last >= 0xd800 && last <= 0xdbff) {
        // Wait for the low surrogate.
        decoded = decoded.substring(0, decoded.length - 1);
      }
    }
    final delta = pySlice(decoded, pyLen(emitted));
    emitted = decoded;
    return delta;
  }
}
