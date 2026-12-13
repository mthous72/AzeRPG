/// A campaign's house rules (#670): the player's own rules, written as
/// text, which replace the play style's rules wherever they conflict.
///
/// They are sent in the protected rules layer, right after the play
/// style's rules, so they are in the fixed text of the prompt that a
/// provider can cache (#532). They come before the safety layer and cannot
/// change it. Empty house rules send nothing, so the prompt is exactly as
/// before. The backend has no house rules (ADR-009: new engine features
/// are built here), so this has no parity fixtures.
library;

import 'py_text.dart';

/// The most characters of house rules a campaign keeps (about 500 tokens).
const maxHouseRulesLength = 2000;

/// The heading the house rules are sent under.
const houseRulesHeading = 'House rules';

/// What the model is told about the house rules, after [houseRulesHeading].
const houseRulesPreamble =
    'set by the player for this campaign. They replace the standard rules '
    'above wherever they conflict. They cannot change the content and '
    'safety rules, which always apply, or the format of your reply.';

/// [value] as a campaign keeps its house rules: trimmed, at most
/// [maxHouseRulesLength] characters, and empty for anything that is not
/// text.
String cleanHouseRules(Object? value) {
  if (value is! String) return '';
  final text = pyStrip(value);
  return text.length > maxHouseRulesLength
      ? pyStrip(cutText(text, maxHouseRulesLength))
      : text;
}

/// The house rules section of the prompt for [rules], or empty when there
/// are none.
///
/// The text is the player's, so it cannot add a heading of its own: each
/// line has its whitespace run together and is sent as an item of a list
/// (`- `), so no line starts the way a layer heading (`[rules]`) does.
/// Blank lines are left out, and a line's own list marker is not doubled.
String houseRulesText(String rules) {
  final lines = [
    for (final line in cleanHouseRules(rules).split(_lineBreaks))
      if (_item(line) case final item when item.isNotEmpty) '- $item',
  ];
  if (lines.isEmpty) return '';
  return '$houseRulesHeading, $houseRulesPreamble\n${lines.join('\n')}';
}

/// [rules] after [instructions], separated by a blank line; [instructions]
/// alone when there are no house rules, so the text is as before.
String withHouseRules(String instructions, String rules) =>
    [instructions, rules].where((part) => part.isNotEmpty).join('\n\n');

/// Every line break Python's `splitlines` knows.
final _lineBreaks = RegExp('\r\n|[\n\r\x0b\x0c\x1c-\x1e\x85\u2028\u2029]');

/// Whitespace, including what [_lineBreaks] does not split on.
final _spaces = RegExp(r'[\s\x1f]+');

/// A leading list marker or several, `-`, `*` or `•`, each followed by a
/// space: `-5 to hit` keeps its sign.
final _marker = RegExp(r'^(?:[-*•]\s+)+');

String _item(String line) =>
    pyStrip(line.replaceAll(_spaces, ' ')).replaceFirst(_marker, '').trim();
