/// The check in code on text that is imported (#1333): a card or lorebook
/// that puts a character under 18 with sexual words is refused. It reads
/// words, not meaning, so it fails closed and can refuse a harmless card.
library;

import 'age_gate.dart';
import 'character_age.dart';

/// Shown when an import is refused.
const unsafeImportMessage =
    'This file was not imported: it puts a character under 18 together with '
    'sexual wording. AzeRPG does not import such content.';

/// Words that mark a passage as sexual, beyond those the turn check reads:
/// card text is often indirect.
final _sexualCardWords = RegExp(
  r'\b(?:nsfw|erotic\w*|lewd\w*|nudes?|nudity|naked|breasts?|panties|'
  r'lingerie|fetish\w*|kinks?|kinky|lust(?:s|ful)?|seduc\w+|'
  r'teas(?:e|es|ing) (?:men|women))\b',
  caseSensitive: false,
);

const _under18 =
    r'(?:[1-9]|1[0-7]|one|two|three|four|five|six|seven|eight|nine|ten|'
    r'eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen)';

/// A stated age under 18, or words that say a character is a child. Words
/// about other people's children, or a childhood, are not among them.
final _minorCharacter = RegExp(
  '(?<![\\w.,])$_under18[ -]?(?:years?|yrs?|yo)(?:[ -]?old)?\\b|'
  '\\bage[d]?\\W{0,4}$_under18\\b(?![.,]?\\d)|'
  r'\b(?:underage|under-age|preteens?|pre-teens?|loli\w*|shota\w*|'
  r'schoolgirls?|schoolboys?|little (?:girl|boy)s?|childish (?:body|physique)|'
  r'(?:high|middle|elementary|grade)[ -]school(?:er| (?:student|girl|boy|pupil))s?)\b|'
  r'\b(?:is|as) (?:still )?(?:a|an) (?:\w+ )?(?:child|kid|minor)\b',
  caseSensitive: false,
);

/// Whether [text] has sexual wording.
bool hasSexualWording(String text) =>
    hasSexualContent(text) || _sexualCardWords.hasMatch(text);

/// Whether [passage], one lorebook entry or one paragraph, puts a character
/// under 18 with sexual wording.
bool unsafePassage(String passage) =>
    hasSexualWording(passage) && _minorCharacter.hasMatch(passage);

Iterable<String> _strings(Object? value) sync* {
  if (value is String) {
    yield value;
  } else if (value is List) {
    for (final item in value) {
      yield* _strings(item);
    }
  }
}

/// The card fields read, by the names card formats use.
const _textFields = [
  'description',
  'bio',
  'backstory',
  'personality',
  'traits',
  'scenario',
  'first_mes',
  'mes_example',
  'alternate_greetings',
  'system_prompt',
  'post_history_instructions',
  'creator_notes',
];

/// Whether [card], the fields of a character card as its file holds them, or
/// its lorebook's entry texts [entries], must not be imported: an entry or a
/// paragraph is unsafe, or the character is under 18 and any of the text is
/// sexual.
bool unsafeCard(
  Map<String, dynamic> card, {
  Iterable<String> entries = const [],
}) {
  final fields = [for (final key in _textFields) ..._strings(card[key])];
  if (entries.any(unsafePassage)) return true;
  if (fields.expand((text) => text.split('\n')).any(unsafePassage)) {
    return true;
  }
  final text = [...fields, ...entries].join('\n');
  return hasSexualWording(fields.join('\n')) &&
      isMinor({
        'name': card['name'],
        'description': text.isEmpty ? '' : fields.join('\n'),
        'extensions': card['extensions'],
      });
}
