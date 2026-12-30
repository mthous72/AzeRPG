/// The primary NPC's personality and goals as their card has them, as a story
/// turn sends them (#1399).
///
/// The character layer stays as the backend has it (parity), so these go in
/// the scene context, like the story details; this has no parity fixtures.
/// The text is from an imported card, so it is untrusted: each value is on
/// one line behind a label, and cannot read as a prompt heading.
library;

import 'example_dialogue.dart' show withoutMacros;
import 'py_text.dart';

/// The longest personality, and the longest list of goals, given to the
/// model, in characters. The other NPCs' limit for one item is 240 (see
/// `castText`), and some cards list many short traits.
const maxCardNatureLength = 500;

/// The section of the scene context that gives [name]'s card [personality]
/// and [goals], or '' when they hold no text. The caller has filled the card
/// macros; any other `{{…}}` is removed, as in the example lines.
///
/// With [liveGoals], play has given the NPC goals of their own, and [goals] is
/// left out: sent beside those, it drew the model away from them. With
/// [livePursuit] only, the section says that the pursuit wins.
String cardNatureText(
  String name, {
  List<String> personality = const [],
  List<String> goals = const [],
  bool liveGoals = false,
  bool livePursuit = false,
}) {
  final npc = pyPromptLine(withoutMacros(name), name.length);
  final traits = _line(personality);
  final wants = liveGoals ? '' : _line(goals);
  if (npc.isEmpty || (traits.isEmpty && wants.isEmpty)) return '';
  return [
    if (traits.isNotEmpty) "$npc's personality: $traits",
    if (wants.isNotEmpty) ...[
      'What $npc wanted when the story began: $wants',
      if (livePursuit)
        "Where these differ from $npc's current pursuit, that is newer and "
            'wins.',
    ],
    "Let these show in what $npc does and says, where the moment calls for "
        'it. Do not list, explain or repeat them.',
  ].join('\n');
}

String _line(List<String> items) => pyPromptLine(
  [
    for (final item in items)
      if (pyStrip(withoutMacros(item)) case final text when text.isNotEmpty)
        text,
  ].join('; '),
  maxCardNatureLength,
);
