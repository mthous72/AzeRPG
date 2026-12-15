/// How the play screen shows roleplay markup (#745): text between
/// asterisks in italics, and the player's notes to the narrator, between
/// parentheses, hidden.
///
/// Display only. The stored action and the text sent to the model keep the
/// markup as the player typed it, so Undo and a failed turn give it back
/// whole.
library;

/// A run of text and how to show it.
typedef RoleplaySpan = ({String text, bool italic, bool bold});

/// `**bold**` first, so its asterisks are not read as two italics; then
/// `*italic*`. The text inside starts and ends with something other than
/// a space, and stays on one line, so "2 * 3 * 4" is left alone.
final _emphasis = RegExp(
  r'\*\*([^\s*](?:[^*\n]*?[^\s*])?)\*\*'
  r'|\*([^\s*](?:[^*\n]*?[^\s*])?)\*',
);

/// [text] in runs: text between single asterisks is italic, between double
/// asterisks bold, both without the asterisks. An asterisk with no partner
/// is shown as typed.
List<RoleplaySpan> roleplaySpans(String text) {
  final spans = <RoleplaySpan>[];
  var at = 0;
  for (final match in _emphasis.allMatches(text)) {
    if (match.start > at) {
      spans.add((
        text: text.substring(at, match.start),
        italic: false,
        bold: false,
      ));
    }
    final bold = match.group(1);
    spans.add(
      bold != null
          ? (text: bold, italic: false, bold: true)
          : (text: match.group(2)!, italic: true, bold: false),
    );
    at = match.end;
  }
  if (at < text.length) {
    spans.add((text: text.substring(at), italic: false, bold: false));
  }
  return spans;
}

/// [text] as a screen reader should say it: the words of [roleplaySpans],
/// without the asterisks.
String roleplayPlainText(String text) =>
    roleplaySpans(text).map((span) => span.text).join();

/// The player's [action] without its notes to the narrator: everything
/// between parentheses, nested ones included, goes. A "(" that is never
/// closed is kept as typed. Where a note was taken out, the spaces and
/// blank lines it leaves are tidied. An action that was only notes gives
/// an empty string.
String withoutDirectives(String action) {
  final kept = StringBuffer();
  var depth = 0;
  var start = 0;
  var removed = false;
  for (var i = 0; i < action.length; i++) {
    final char = action[i];
    if (char == '(') {
      if (depth == 0) start = i;
      depth++;
    } else if (char == ')' && depth > 0) {
      depth--;
      if (depth == 0) removed = true;
    } else if (depth == 0) {
      kept.write(char);
    }
  }
  if (depth > 0) kept.write(action.substring(start));
  if (!removed) return action;
  return kept
      .toString()
      .split('\n')
      .map(
        (line) => line
            .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
            .replaceAllMapped(RegExp(r' +([.,!?;:])'), (match) => match[1]!)
            .trim(),
      )
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
