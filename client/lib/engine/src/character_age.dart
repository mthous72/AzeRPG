/// A character's age, and what it means for a campaign's content limits
/// (#1049). A character under [adultAge] keeps romance and Explicit mode off,
/// whatever the campaign's limits say, so this does not rest on the model
/// following [adultsOnlyRule] alone. Characters with no age recorded or
/// stated are left to that rule.
library;

import 'content_limits.dart';

/// The youngest age a character may be for romance.
const adultAge = 18;

/// The age recorded or stated on the stored [character], or null. The age
/// recorded on the card (`extensions.story.age`) and the ones its text
/// states are all read, and the youngest counts.
///
/// Text is read for an `Age: 17` line, the `Age("17")` card format, and
/// "`<name>` is a 17-year-old" or "she is 17 years old". Other numbers are
/// left alone, so a mention of someone else's age does not count.
int? characterAge(Map<String, dynamic>? character) {
  if (character == null) return null;
  final extensions = character['extensions'];
  final story = extensions is Map ? extensions['story'] : null;
  final ages = <int>[];
  String text(Object? value) => value is String ? value : '';
  if (story is Map) {
    final recorded = story['age'];
    final age = recorded is int
        ? recorded
        : int.tryParse(text(recorded).trim());
    if (age != null) ages.add(age);
  }
  final personality = character['personality'];
  final name = text(character['name']).trim().split(RegExp(r'\s+')).first;
  final subject = [
    r'\{\{char\}\}',
    'he',
    'she',
    'they',
    if (name.isNotEmpty) RegExp.escape(name),
  ].join('|');
  final patterns = [
    // "Age: 17", "- **Age:** 17", 'Age("17")', "[age = 17".
    RegExp(
      r'''(?:^|[\n\[({;,|])[\s*_•>-]*"?age"?[\s*_]*[:=(][\s*_"']*(\d{1,3})\b''',
      caseSensitive: false,
    ),
    RegExp(
      '(?<![\\w])(?:$subject)\\s+(?:is|are)\\s+(?:an?\\s+)?'
      '(\\d{1,3})[\\s-]+years?[\\s-]+old\\b',
      caseSensitive: false,
    ),
  ];
  for (final part in [
    text(character['description']),
    if (personality is List) ...personality.map(text),
    if (story is Map) text(story['background']),
  ]) {
    for (final pattern in patterns) {
      for (final match in pattern.allMatches(part)) {
        ages.add(int.parse(match.group(1)!));
      }
    }
  }
  return ages.isEmpty
      ? null
      : ages.reduce((youngest, age) => age < youngest ? age : youngest);
}

/// Whether [character] is recorded or stated to be under [adultAge].
bool isMinor(Map<String, dynamic>? character) {
  final age = characterAge(character);
  return age != null && age < adultAge;
}

/// [limits] as a campaign may play them: with [minor] true, when one of its
/// characters is under [adultAge], romance and Explicit mode are off, and
/// only the themes to avoid and how a limit is handled are kept.
ContentLimits? limitsForAges(ContentLimits? limits, {required bool minor}) =>
    minor
    ? ContentLimits(
        romance: false,
        avoidedThemes: limits?.avoidedThemes ?? const [],
        handling: limits?.handling ?? LimitHandling.steer,
      )
    : limits;
