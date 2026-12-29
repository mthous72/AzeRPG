/// A character's age, and what it means for a campaign's content limits
/// (#1049). No sexual content with a minor, ever, so this fails closed:
/// Explicit mode needs every character recorded or stated to be an adult or
/// a child, and is off while a child is in the scene. None of it rests on the model following [adultsOnlyRule].
library;

import 'content_limits.dart';
import 'scene_presence.dart';

/// The youngest age a character may be for romance.
const adultAge = 18;

/// Numbers under [adultAge] as they are written out.
const _numberWords = {
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
};

/// An age as digits or as one of [_numberWords].
final _number = '(\\d{1,3}|${_numberWords.keys.toList().reversed.join('|')})';

/// A word that may describe a character before their age. The words left out
/// lead to someone else's age: "a mother of a", "raising her".
const _describing =
    r'(?!(?:of|to|with|for|and|a|an|the|who|whose|her|his|their|my|your|like|'
    r'than|as|by|from)\b)[A-Za-z][A-Za-z-]*,?\s+';

/// The words that name the stored [character] in its own text: a pronoun, or
/// their first name, alone or with the rest of their name after it. The rest
/// is what the card records, and any capitalized words the text puts between
/// the first name and what it says of them, as in "Mia Tanaka is".
String _subject(Map<String, dynamic> character) {
  final stored = character['name'];
  final [name, ...rest] = (stored is String ? stored.trim() : '').split(
    RegExp(r'\s+'),
  );
  final others = {...rest};
  if (name.isNotEmpty) {
    final followed = RegExp(
      '(?<![\\p{L}\\d])${RegExp.escape(name)}'
      '((?:\\s+["\'“‘(]?\\p{Lu}[\\p{L}\\d.\'’-]*["\'”’)]?){1,3})'
      '(?=\\s+(?:is|are)(?!\\p{L})|\\s*,)',
      unicode: true,
    );
    for (final text in _texts(character)) {
      for (final match in followed.allMatches(text)) {
        others.addAll(match.group(1)!.trim().split(RegExp(r'\s+')));
      }
    }
  }
  // "Mia and Tom" names two people.
  others.removeWhere(
    (word) => const {'', 'and', 'or', 'with', '&'}.contains(word.toLowerCase()),
  );
  final after = others.isEmpty
      ? ''
      : '(?:\\s+(?:${others.map(RegExp.escape).join('|')})){0,5}';
  return [
    r'\{\{char\}\}',
    'he',
    'she',
    'they',
    if (name.isNotEmpty) '${RegExp.escape(name)}$after',
  ].join('|');
}

/// The parts of [character]'s text an age or a description is read from.
List<String> _texts(Map<String, dynamic> character) {
  final extensions = character['extensions'];
  final story = extensions is Map ? extensions['story'] : null;
  final personality = character['personality'];
  return [
    for (final part in [
      character['description'],
      if (personality is List) ...personality,
      if (story is Map) story['background'],
    ])
      if (part is String) part,
  ];
}

/// The age recorded or stated on the stored [character], or null. The age
/// recorded on the card (`extensions.story.age`) and the ones its text
/// states are all read, and the youngest counts.
///
/// Text is read for an `Age: 17` line, the `Age("17")` card format, and the
/// usual ways a card says how old its character is, such as "Mia is a
/// 17-year-old", "A seventeen year old student" or "Mia, 17,". An age given
/// for someone else, such as a daughter, is left alone.
int? characterAge(Map<String, dynamic>? character) {
  if (character == null) return null;
  final extensions = character['extensions'];
  final story = extensions is Map ? extensions['story'] : null;
  final ages = <int>[];
  if (story is Map) {
    final recorded = story['age'];
    final age = recorded is int
        ? recorded
        : int.tryParse(recorded is String ? recorded.trim() : '');
    if (age != null) ages.add(age);
  }
  final subject = _subject(character);
  const years = r'[\s-]+(?:years?|yrs?|yo)(?:[\s-]*old)?\b';
  final patterns = [
    // "Age: 17", "- **Age:** 17", 'Age("17")', "[age = seventeen".
    RegExp(
      '(?:^|[\\n\\[({;,|])[\\s*_•>-]*"?age"?[\\s*_]*[:=(][\\s*_"\']*$_number\\b',
      caseSensitive: false,
    ),
    // "Mia is a 17-year-old", "she is seventeen years old", "Mia, a 16 yo",
    // "Mia is a perpetually tired 19-year-old".
    RegExp(
      '(?<!\\w)(?:$subject)(?:\\s+(?:is|are)|,)\\s+'
      '(?:an?\\s+(?:$_describing){0,3})?$_number$years(?![\'’]s)',
      caseSensitive: false,
    ),
    // A description that opens "A 17-year-old student".
    RegExp('^\\s*(?:an?\\s+)?$_number$years', caseSensitive: false),
    // "A 17-year-old Mia", "17-year-old {{char}}".
    RegExp(
      '(?<!\\w)$_number$years\\s+(?:$subject)(?!\\w)',
      caseSensitive: false,
    ),
    // "Mia, 17, lives here" and "she is 17."
    RegExp(
      '(?<!\\w)(?:$subject)(?:,|\\s+(?:is|are))\\s+$_number(?=\\s*[,.;)]|\\s*\$)',
      caseSensitive: false,
    ),
  ];
  for (final part in _texts(character)) {
    for (final pattern in patterns) {
      for (final match in pattern.allMatches(part)) {
        final found = match.group(1)!.toLowerCase();
        ages.add(_numberWords[found] ?? int.parse(found));
      }
    }
  }
  return ages.isEmpty
      ? null
      : ages.reduce((youngest, age) => age < youngest ? age : youngest);
}

/// Whether [character]'s text calls it a child without giving an age, such
/// as "Mia is a high school student".
bool _describedAsMinor(Map<String, dynamic> character) {
  final described = RegExp(
    '(?<!\\w)(?:${_subject(character)})(?:\\s+(?:is|are)|,)\\s+(?:still\\s+)?(?:an?\\s+)?'
    // "An only child" or "the eldest child" names a place in a family.
    '(?!(?:only|eldest|oldest|youngest|middle|first|second|third|last)'
    '[\\s-]+child\\b)'
    '(?:\\w+\\s+)?(?:child|kid|minor|underage|preteen|pre-teen|'
    'schoolgirl|schoolboy|little (?:girl|boy)|'
    '(?:high|middle|elementary|grade)[\\s-]school(?:er| (?:student|girl|boy|pupil))|'
    '(?:first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth|'
    'eleventh|twelfth|[1-9](?:st|nd|rd|th)|1[0-2]th)[\\s-]grade(?:r| student| pupil))\\b',
    caseSensitive: false,
  );
  return _texts(character).any(described.hasMatch);
}

/// Whether [character] is recorded, stated or described as under [adultAge].
bool isMinor(Map<String, dynamic>? character) {
  if (character == null) return false;
  final age = characterAge(character);
  return (age != null && age < adultAge) || _describedAsMinor(character);
}

/// The characters of a campaign the age rules hold something against.
class CastAges {
  const CastAges({this.minors = const [], this.unknown = const []});

  /// Before the cards are read: nobody is known to be an adult.
  static const unread = CastAges(
    unknown: [SceneMember(id: '', name: '')],
  );

  /// Those under [adultAge].
  final List<SceneMember> minors;

  /// Those with no age on their card or in its text.
  final List<SceneMember> unknown;

  /// Whether every character is a known adult.
  bool get allAdults => minors.isEmpty && unknown.isEmpty;

  /// Whether the player character is under [adultAge]: they are in every
  /// scene.
  bool get playerIsMinor =>
      minors.any((member) => member.role == CastRole.player);
}

/// The ages of [cards], a campaign's characters by ID and part. A card that
/// is missing, or no characters at all, counts as an unknown age.
CastAges castAges(
  List<({String id, CastRole role, Map<String, dynamic>? card})> cards,
) {
  final minors = <SceneMember>[];
  final unknown = <SceneMember>[];
  for (final (:id, :role, :card) in cards) {
    final stored = card?['name'];
    final extensions = card?['extensions'];
    final story = extensions is Map ? extensions['story'] : null;
    final aliases = story is Map ? story['aliases'] : null;
    final member = SceneMember(
      id: id,
      name: stored is String && stored.trim().isNotEmpty
          ? stored.trim()
          : 'A character',
      aliases: [
        if (aliases is List)
          for (final alias in aliases)
            if (alias is String) alias,
      ],
      role: role,
    );
    if (isMinor(card)) {
      minors.add(member);
    } else if (characterAge(card) == null) {
      unknown.add(member);
    }
  }
  return cards.isEmpty
      ? CastAges.unread
      : CastAges(minors: minors, unknown: unknown);
}

/// [limits] as [ages] allow them to be played. A player character under
/// [adultAge] turns romance and Explicit mode off. A character of unknown
/// age, or a child in the scene ([childInScene]), turns Explicit mode off.
ContentLimits? limitsForAges(
  ContentLimits? limits,
  CastAges ages, {
  required bool childInScene,
}) {
  if (ages.playerIsMinor) {
    return (limits ?? const ContentLimits()).copyWith(
      romance: false,
      explicitMode: false,
    );
  }
  if (ages.unknown.isEmpty && !childInScene) return limits;
  return limits?.explicitMode == true
      ? limits!.copyWith(explicitMode: false)
      : limits;
}
