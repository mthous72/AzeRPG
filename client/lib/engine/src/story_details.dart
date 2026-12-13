/// The story details a character card keeps beyond the engine's character:
/// a background and a speech style, under the card's `extensions.story`.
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
  String cut(String text) => text.length <= maxStoryDetailLength
      ? text
      : '${cutText(text, maxStoryDetailLength)}...';
  final lines = [
    for (final character in characters)
      if (character != null)
        '- ${character.name}: ${[
          if (character.background.isNotEmpty)
            'background: ${cut(character.background)}',
          if (character.speechStyle.isNotEmpty)
            'speech style: ${cut(character.speechStyle)}',
        ].join('; ')}',
  ];
  return lines.isEmpty ? '' : 'Character details:\n${lines.join('\n')}';
}
