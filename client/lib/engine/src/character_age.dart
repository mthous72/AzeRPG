/// A character's age, and what it means for a campaign's content limits
/// (#1049). No sexual content with a minor, ever, so this fails closed: a
/// character under [adultAge] keeps romance and Explicit mode off, and
/// Explicit mode also needs every character recorded or stated to be an
/// adult. None of it rests on the model following [adultsOnlyRule].
library;

import 'content_limits.dart';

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

/// The words that name the stored [character] in its own text.
String _subject(Map<String, dynamic> character) {
  final stored = character['name'];
  final name = stored is String
      ? stored.trim().split(RegExp(r'\s+')).first
      : '';
  return [
    r'\{\{char\}\}',
    'he',
    'she',
    'they',
    if (name.isNotEmpty) RegExp.escape(name),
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
    // "Mia is a 17-year-old", "she is seventeen years old", "Mia, a 16 yo".
    RegExp(
      '(?<!\\w)(?:$subject)(?:\\s+(?:is|are)|,)\\s+(?:an?\\s+)?$_number$years',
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
    '(?:\\w+\\s+)?(?:child|kid|minor|underage|preteen|pre-teen|'
    'schoolgirl|schoolboy|little (?:girl|boy)|'
    '(?:high|middle|elementary|grade)[\\s-]school(?:er| (?:student|girl|boy|pupil)))\\b',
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

/// What is known of the ages of a campaign's characters.
enum CampaignAges {
  /// Every character is recorded or stated to be an adult.
  adults,

  /// No character is known to be a minor, but not all are known adults.
  unknown,

  /// A character is under [adultAge].
  minor,
}

/// The ages of [characters], a campaign's stored characters. One that is not
/// stored (null) has no known age.
CampaignAges campaignAges(Iterable<Map<String, dynamic>?> characters) {
  var ages = CampaignAges.adults;
  var any = false;
  for (final character in characters) {
    any = true;
    if (isMinor(character)) return CampaignAges.minor;
    if (characterAge(character) == null) ages = CampaignAges.unknown;
  }
  return any ? ages : CampaignAges.unknown;
}

/// [limits] as a campaign with [ages] may play them. With a minor, romance
/// and Explicit mode are off. With an age unknown, Explicit mode is off.
/// The themes to avoid and how a limit is handled are kept.
ContentLimits? limitsForAges(ContentLimits? limits, CampaignAges ages) {
  final restricted =
      ages == CampaignAges.minor ||
      (ages == CampaignAges.unknown && (limits?.explicitMode ?? false));
  if (!restricted) return limits;
  return ContentLimits(
    romance: ages != CampaignAges.minor && (limits?.romance ?? true),
    avoidedThemes: limits?.avoidedThemes ?? const [],
    handling: limits?.handling ?? LimitHandling.steer,
  );
}
