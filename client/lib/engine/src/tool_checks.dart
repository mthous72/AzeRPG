/// Checks made with a tool (#1127, SRD 5.2.1 Equipment, Tool Proficiency):
/// proficiency with the tool adds the Proficiency Bonus, and proficiency in
/// the skill used as well gives Advantage. The model names the tool; only the
/// sheet says whether the character has it. A device-only feature (ADR-009),
/// so it has no parity fixtures.
library;

import 'character_sheet.dart';
import 'sheet_derivation.dart';
import 'srd_rules.dart';

/// The tool a lock is picked or a trap made safe with.
const thievesTools = "Thieves' Tools";

/// What tells a tool from the other things a sheet lists as proficiencies.
final _tool = RegExp(
  r'\b(tools?|kit|supplies|utensils|set|cards|instruments?|bagpipes|drum|dulcimer|flute|horn|lute|lyre|shawm|viol)\b',
  caseSensitive: false,
);

/// A choice not yet made, such as `Choose three Musical Instruments`.
final _unchosen = RegExp(
  r'^(choose|one |two |three |any )',
  caseSensitive: false,
);

/// The tools [sheet] is proficient with, by name.
List<String> toolProficiencies(CharacterSheet sheet, SrdRules rules) => [
  for (final entry in deriveSheet(sheet, rules).proficiencies)
    for (final part in entry.split(','))
      if (_tool.hasMatch(part) && !_unchosen.hasMatch(part.trim())) part.trim(),
];

String _key(String name) => name.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

/// Which of [tools] the story means by [asked], or null when none.
String? toolNamed(String asked, Iterable<String> tools) {
  final wanted = _key(asked);
  if (wanted.length < 3) return null;
  for (final tool in tools) {
    final key = _key(tool);
    if (key == wanted) return tool;
  }
  for (final tool in tools) {
    final key = _key(tool);
    if (wanted.length >= 4 && (key.contains(wanted) || wanted.contains(key))) {
      return tool;
    }
  }
  return null;
}

/// Tells the check decision which tools each of [who] has, so it can name one.
String toolRequest(List<({String name, List<String> tools})> who) =>
    'Tools the characters are proficient with:\n'
    '${[for (final one in who) '${one.name}: ${one.tools.join(', ')}\n'].join()}'
    'When the check is made using one of these, also add "tool": "<its name>" inside "check". Otherwise leave it out.';
