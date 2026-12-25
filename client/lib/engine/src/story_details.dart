/// The story details a character card keeps beyond the engine's character:
/// a background, a speech style and pronouns (#1177), under the card's
/// `extensions.story`.
///
/// The engine's character, and the prompt's character layer, must stay as
/// the backend has them (parity), so these go in the scene context as a
/// section of their own. The backend has no counterpart (ADR-009), so this
/// has no parity fixtures.
library;

import 'py_text.dart';

/// The longest detail given to the model, in characters.
const maxStoryDetailLength = 500;

/// One character's story details.
typedef StoryDetails = ({String name, String background, String speechStyle});

/// [character]'s story details from its stored row, or null when it has
/// none.
StoryDetails? storyDetailsOf(Map<String, dynamic>? character) {
  if (character == null) return null;
  final extensions = character['extensions'];
  final story = extensions is Map ? extensions['story'] : null;
  if (story is! Map) return null;
  String text(Object? value) => value is String ? value.trim() : '';
  final background = text(story['background']);
  final speechStyle = text(story['speech_style']);
  final name = text(character['name']);
  if (name.isEmpty || (background.isEmpty && speechStyle.isEmpty)) return null;
  return (name: name, background: background, speechStyle: speechStyle);
}

/// The section of the scene context that gives [characters]' story
/// details, or '' when none has any.
String storyDetailsText(Iterable<StoryDetails?> characters) {
  final lines = [
    for (final character in characters)
      if (character != null)
        '- ${pyPromptLine(character.name, character.name.length)}: ${[if (character.background.isNotEmpty) 'background: ${pyPromptLine(character.background, maxStoryDetailLength)}', if (character.speechStyle.isNotEmpty) 'speech style: ${pyPromptLine(character.speechStyle, maxStoryDetailLength)}'].join('; ')}',
  ];
  return lines.isEmpty ? '' : 'Character details:\n${lines.join('\n')}';
}

/// The longest pronouns given to the model, in characters.
const maxPronounsLength = 50;

/// The section of the scene context that gives the pronouns of the stored
/// [characters] (#1177), or '' when there are none. Those whose card has no
/// pronouns are named with a rule not to guess: a model otherwise picks a
/// gender for them.
String pronounsText(Iterable<Map<String, dynamic>?> characters) {
  final given = <String>[];
  final missing = <String>[];
  for (final character in characters) {
    final stored = character?['name'];
    if (stored is! String || stored.trim().isEmpty) continue;
    // As a stored name is cut (#529), so an emoji at the end is not halved.
    final name = pyPromptLine(cutText(stored.trim(), 200), 200);
    final extensions = character!['extensions'];
    final story = extensions is Map ? extensions['story'] : null;
    final value = story is Map ? story['pronouns'] : null;
    if (value is String && value.trim().isNotEmpty) {
      given.add('- $name: ${pyPromptLine(value.trim(), maxPronounsLength)}');
    } else {
      missing.add(name);
    }
  }
  if (given.isEmpty && missing.isEmpty) return '';
  return [
    'Pronouns:',
    ...given,
    if (missing.isNotEmpty)
      '- Not given for ${missing.join(', ')}: use the pronouns their own '
          'description uses. If it uses none, use their name or "they", and '
          'never guess a gender from a name, a role or a look.',
  ].join('\n');
}
