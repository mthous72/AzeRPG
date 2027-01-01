/// The memory note beside the player's action (#1481): when the action calls
/// on something from earlier in the story, the stored line that fits it best
/// is put in front of the narrator.
library;

import 'memory_search.dart' show StoredLine;

/// A line this close to the action is meant, whether or not the action says
/// that it looks back. Set on the 24 questions of #1481's first test.
const strongMatchWords = 5;
const strongMatchCoverage = 0.4;

/// Words that call on the past: remembering, or something said, promised,
/// owed, hidden or named earlier.
final _past = RegExp(
  r'\b(?:remember\w*|recall\w*|remind\w*|forg[eo]t\w*|go over in my head|'
  r'promised|told me|owe[sd]?|'
  r'(?:where|what|who|how much|the one) (?:I|he|she|they) '
  r'(?:hid|left|put|said|told|gave|owe|promised|swore|called|stashed)|'
  r'what was (?:his|her|the) name|say (?:his|her|their) name)\b',
  caseSensitive: false,
);

/// The player's own notes to the narrator (#745), which are not the action.
final _ownNote = RegExp(r'\([^()]*\)');

/// Whether [action] calls on something from earlier in the story.
bool callsOnPast(String action) =>
    _past.hasMatch(action.replaceAll(_ownNote, ' '));

/// The line of [matches], best first, that [action] calls for, or null: the
/// best one, when the action calls on the past or the match is strong.
String? calledFor(String action, List<StoredLine> matches) {
  final best = matches.firstOrNull;
  if (best == null) return null;
  final strong =
      best.shared >= strongMatchWords && best.coverage >= strongMatchCoverage;
  return strong || callsOnPast(action) ? best.text : null;
}
