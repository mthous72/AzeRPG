/// Narration as a voice should read it (#769): without the markup the
/// play screen shows as styling, cut into pieces a speech engine accepts.
library;

import '../../engine/engine.dart' show cutText, stripSpeakerTags;
import '../conversation/roleplay_markup.dart';

final _heading = RegExp(r'^[ \t]{0,3}#{1,6}[ \t]+', multiLine: true);
final _rule = RegExp(r'^[ \t]*([-*_])([ \t]*\1){2,}[ \t]*$', multiLine: true);
final _quote = RegExp(r'^[ \t]*>[ \t]?', multiLine: true);
final _bullet = RegExp(r'^[ \t]*(?:[-*+]|\d{1,3}[.)])[ \t]+', multiLine: true);
final _link = RegExp(r'!?\[([^\]\n]*)\]\([^)\n]*\)');
final _code = RegExp('`+');
final _underscores = RegExp(
  r'(^|[^\w])__([^\s_](?:[^_\n]*?[^\s_])?)__(?!\w)'
  r'|(^|[^\w])_([^\s_](?:[^_\n]*?[^\s_])?)_(?!\w)',
);

/// [narration] without markdown and the asterisks of its roleplay markup
/// (#745): heading marks, rules, quote marks, list bullets and numbers,
/// links (their text is kept), backticks and `_emphasis_` go. Dialogue
/// quotes and parentheses stay: in narration they are prose.
String speechText(String narration) {
  var text = stripSpeakerTags(narration).replaceAll('\r\n', '\n');
  text = text
      .replaceAll(_rule, '')
      .replaceAll(_heading, '')
      .replaceAll(_quote, '')
      .replaceAll(_bullet, '')
      .replaceAllMapped(_link, (match) => match[1]!)
      .replaceAll(_code, '')
      .replaceAllMapped(
        _underscores,
        (match) => match[1] != null
            ? '${match[1]}${match[2]}'
            : '${match[3]}${match[4]}',
      );
  text = roleplayPlainText(text);
  return text
      .split('\n')
      .map((line) => line.trim())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

/// Words a sentence does not end after.
const _abbreviations = {
  'mr',
  'mrs',
  'ms',
  'dr',
  'st',
  'mt',
  'vs',
  'etc',
  'e.g',
  'i.e',
  'sr',
  'jr',
  'prof',
  'capt',
  'sgt',
  'lt',
  'col',
  'gen',
  'no',
};

/// Where a sentence may end: after `.`, `!`, `?` or `…` and any closing
/// quotes or brackets, before white space; or at a paragraph break.
final _sentenceEnd = RegExp('([.!?…]+["\'”’)\\]]*)(\\s+)|\\n\\s*\\n');

/// [text] in pieces of at most [max] characters, cut between sentences so
/// a voice reads them as one passage. A sentence longer than [max] is cut
/// at its last space before [max], or at [max] when it has none. Blank
/// text gives no pieces.
List<String> speechChunks(String text, {int max = 3500}) =>
    _pieces(text, max, joinSentences: true);

/// [text] as one piece per sentence, for a speech server that is asked one
/// sentence at a time (#815). A sentence longer than [max] is cut as
/// [speechChunks] cuts it. Blank text gives no pieces.
List<String> speechSentences(String text, {int max = 500}) =>
    _pieces(text, max, joinSentences: false);

List<String> _pieces(String text, int max, {required bool joinSentences}) {
  assert(max > 0);
  final sentences = <String>[];
  var start = 0;
  for (final match in _sentenceEnd.allMatches(text)) {
    final end = match[1] == null ? match.start : match.start + match[1]!.length;
    if (match[1] != null && _isAbbreviation(text, match.start, match[1]!)) {
      continue;
    }
    final sentence = text.substring(start, end).trim();
    if (sentence.isNotEmpty) sentences.add(sentence);
    start = match.end;
  }
  final last = text.substring(start).trim();
  if (last.isNotEmpty) sentences.add(last);

  final chunks = <String>[];
  var current = StringBuffer();
  void flush() {
    if (current.isNotEmpty) chunks.add(current.toString());
    current = StringBuffer();
  }

  for (var sentence in sentences) {
    while (sentence.length > max) {
      flush();
      // At the last space that fits; with none, at [max] without splitting
      // a surrogate pair (#529).
      final space = sentence.lastIndexOf(' ', max);
      final head = space > 0
          ? sentence.substring(0, space)
          : cutText(sentence, max);
      chunks.add(head.trim());
      sentence = sentence.substring(head.length).trim();
    }
    if (sentence.isEmpty) continue;
    final joined = current.isEmpty ? 0 : current.length + 1;
    if (!joinSentences || joined + sentence.length > max) flush();
    if (current.isNotEmpty) current.write(' ');
    current.write(sentence);
  }
  flush();
  return chunks;
}

/// Whether the `.` at [at] ends an abbreviation such as "Mr." rather than
/// a sentence. Only a single full stop counts.
bool _isAbbreviation(String text, int at, String marks) {
  if (!marks.startsWith('.') || marks.startsWith('..')) return false;
  final before = text.substring(0, at);
  final word = RegExp(r'([\w.]+)$').firstMatch(before)?[1];
  if (word == null) return false;
  final lower = word.toLowerCase();
  // A single capital letter is an initial ("J. R. Tolkien").
  return _abbreviations.contains(lower) || RegExp(r'^[A-Z]$').hasMatch(word);
}

/// [piece] cut in two when it is longer than [max], so the first request to
/// a slow server is short and playback starts sooner (#816). The cut is at
/// the last comma, semicolon or colon before [max] (and after 40
/// characters), otherwise at the last space. A short piece, or one with no
/// place to cut, comes back whole.
List<String> splitFirstPiece(String piece, {required int max}) {
  assert(max > 0);
  if (piece.length <= max) return [piece];
  var space = -1;
  for (final mark in const [',', ';', ':']) {
    final at = piece.lastIndexOf('$mark ', max);
    if (at >= 40 && at + 1 > space) space = at + 1;
  }
  if (space < 0) space = piece.lastIndexOf(' ', max);
  if (space <= 0) return [piece];
  final head = piece.substring(0, space).trim();
  final tail = piece.substring(space).trim();
  return head.isEmpty || tail.isEmpty ? [piece] : [head, tail];
}
