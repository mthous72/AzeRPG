/// A card's core traits (#1400): a few names, each with one line on how it
/// shows in play, such as "Laconic: answers a long question with one word".
/// They are kept under the card's `extensions.story`, like the story details,
/// and go in the scene context as a section of their own, so the character
/// layer stays as the backend has it; this has no parity fixtures.
library;

import 'example_dialogue.dart' show withoutMacros;
import 'py_text.dart';

/// The key of the traits in a card's `extensions.story`.
const coreTraitsKey = 'core_traits';

/// The most core traits a card gives, and the longest name and line, in
/// characters.
const maxCoreTraits = 5;
const maxCoreTraitName = 40;
const maxCoreTraitShows = 160;

/// One core trait: its [name], and how it [shows].
typedef CoreTrait = ({String name, String shows});

/// The core traits of a stored [character], each text on one line and not yet
/// cut. The card may be imported, so anything that is not a trait with both
/// texts is left out, as are those past [maxCoreTraits].
List<CoreTrait> coreTraitsOf(Map<String, dynamic>? character) {
  final extensions = character?['extensions'];
  final story = extensions is Map ? extensions['story'] : null;
  final stored = story is Map ? story[coreTraitsKey] : null;
  if (stored is! List) return const [];
  String text(Object? value) =>
      value is String ? pyPromptLine(value, value.length) : '';
  final traits = <CoreTrait>[];
  for (final item in stored) {
    if (traits.length == maxCoreTraits) break;
    if (item is! Map) continue;
    final trait = (name: text(item['name']), shows: text(item['shows']));
    if (trait.name.isNotEmpty && trait.shows.isNotEmpty) traits.add(trait);
  }
  return traits;
}

/// The section of the scene context that gives the core [traits] of each
/// character, or '' when none has any. The caller has filled the card macros;
/// any other `{{…}}` is removed. Each text is cut to its limit, on one line,
/// so it cannot read as a prompt heading.
String coreTraitsText(
  Iterable<({String name, List<CoreTrait> traits})> characters,
) {
  String line(String text, int max) => pyPromptLine(withoutMacros(text), max);
  final lines = <String>[];
  for (final (:name, :traits) in characters) {
    final kept = [
      for (final trait in traits.take(maxCoreTraits))
        if ((
              line(trait.name, maxCoreTraitName),
              line(trait.shows, maxCoreTraitShows),
            )
            case (final label, final shows)
            when label.isNotEmpty && shows.isNotEmpty)
          '$label: $shows',
    ];
    final who = line(name, name.length);
    if (who.isNotEmpty && kept.isNotEmpty) {
      lines.add('- $who: ${kept.join('; ')}');
    }
  }
  if (lines.isEmpty) return '';
  return [
    'Core traits, each with an example of how it shows:',
    ...lines,
    'These are how they tend to act. Let one show where the moment calls for '
        'it, in a way that fits the moment: not in every reply, and never as '
        'a line to recite or explain.',
  ].join('\n');
}
