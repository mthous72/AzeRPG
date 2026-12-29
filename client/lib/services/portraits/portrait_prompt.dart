/// The prompt a portrait is created from (#1395, ADR-030), and the check on
/// it before it is sent.
library;

import '../../engine/engine.dart'
    show
        adultAge,
        breaksAgeRule,
        characterAge,
        hasExplicitContent,
        hasSexualContent,
        hasSexualizedContent,
        isMinor;
import '../../engine/src/content_limits.dart' show explicitModeBuild;
import '../../engine/src/py_text.dart' show cutText;
import '../json_coerce.dart';

/// The longest prompt sent, in characters.
const maxPortraitPrompt = 3000;

/// The most of a card's text put in the prompt. A card with no appearance
/// of its own can hold pages of story.
const _maxLooks = 1200;

/// Added to the prompt when the current portrait is sent with it, so the
/// player sees and can change every word that is sent.
const portraitReferenceLine =
    'This is the same character as in the reference picture: keep the face, '
    'skin, hair and distinguishing features the same.';

const _framing =
    'Character portrait, head and shoulders, filling the frame, simple '
    'background, warm light. One character only.';
const _style =
    'Style: painterly storybook illustration, visible brushwork. '
    'No text, no lettering, no border.';

/// A labelled line of a card: `Species: Orc`, `- **Class:** Bard`.
String _label(String names, String text) =>
    RegExp(
      '^[\\s*_•>#-]*(?:$names)[\\s*_]*:[\\s*_]*([^\\n]{1,60})',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(text)?.group(1)?.replaceAll(RegExp('[*_]'), '').trim() ??
    '';

final _looksHeading = RegExp(
  r'^[\s*_•>#-]*(?:physical )?(?:appearance|description|looks)[\s*_]*'
  r'(?::[\s*_]*|\n+)',
  caseSensitive: false,
  multiLine: true,
);
final _paragraphEnd = RegExp(r'\n\s*\n|\n[\s*_•>#-]*[A-Z][\w ]{1,24}:');
final _macros = RegExp(
  r'\{\{(char|user)\}\}|<(bot|char|user)>',
  caseSensitive: false,
);

/// How [character] looks, in the card's own words: its appearance section,
/// or the start of its description when it has none.
String _looks(Map<String, dynamic> character) {
  final description = jsonText(character['description']).trim();
  final heading = _looksHeading.firstMatch(description);
  var text = description;
  if (heading != null) {
    final rest = description.substring(heading.end);
    final end = _paragraphEnd.firstMatch(rest);
    final section = (end == null ? rest : cutText(rest, end.start)).trim();
    if (section.isNotEmpty) text = section;
  }
  final name = jsonText(character['name']).trim();
  text = text
      .replaceAllMapped(
        _macros,
        (match) => (match[1] ?? match[2])!.toLowerCase() == 'user'
            ? 'someone'
            : name.isEmpty
            ? 'the character'
            : name,
      )
      .replaceAll(RegExp(r'\s+'), ' ');
  if (text.length <= _maxLooks) return text;
  final cut = cutText(text, _maxLooks);
  final sentence = cut.lastIndexOf(RegExp(r'[.!?] '));
  return sentence > _maxLooks ~/ 2
      ? cutText(cut, sentence + 1)
      : cutText(cut, cut.lastIndexOf(' ').clamp(1, _maxLooks));
}

/// The prompt for a portrait of [character], written from the card alone:
/// no model is asked. The player can change all of it.
String portraitPrompt(Map<String, dynamic> character) {
  final description = jsonText(character['description']);
  final story = jsonMap(jsonMap(character['extensions'])['story']);
  final sheet = jsonMap(jsonMap(character['mechanical'])['sheet']);
  final age = characterAge(character);
  final species = _label('species|race', description);
  final pronouns = jsonText(story['pronouns']).trim();
  final facts = [
    if (age != null) 'Age: $age.',
    if (species.isNotEmpty)
      'Species: $species.'
    else if (jsonText(sheet['species']).isNotEmpty)
      'Species: ${jsonText(sheet['species']).replaceAll(RegExp('[-_]'), ' ')}.',
    if (_label('class', description) case final value when value.isNotEmpty)
      'Class: ${value.replaceAll(RegExp(r'\s*\d+$'), '')}.',
    if (pronouns.isNotEmpty)
      'Pronouns: $pronouns.'
    else if (_label('pronouns', description) case final value
        when value.isNotEmpty)
      'Pronouns: $value.',
  ];
  return [
    _framing,
    if (facts.isNotEmpty) facts.join(' '),
    _looks(character),
    _style,
  ].where((part) => part.isNotEmpty).join('\n\n');
}

/// The paragraph that says what a picture of [character] shows: [scene], or
/// a plain portrait without one.
String _framingFor(Map<String, dynamic> character, String? scene) {
  if (scene == null) return _framing;
  final name = jsonText(character['name']).trim();
  return 'Scene: $scene The main figure is ${name.isEmpty ? 'the character' : name}, '
      'described below, shown once.';
}

/// [prompt] for [character] with the scene [from] changed to [to], where
/// null is a plain portrait. The rest, which the player may have changed,
/// stays.
String withScene(
  String prompt,
  Map<String, dynamic> character, {
  required String? from,
  required String? to,
}) {
  final old = _framingFor(character, from);
  final next = _framingFor(character, to);
  return prompt.contains(old)
      ? prompt.replaceFirst(old, next)
      : '$next\n\n$prompt';
}

/// [prompt] with [portraitReferenceLine], or without it.
String withReferenceLine(String prompt, {required bool reference}) {
  final plain = prompt.replaceAll(portraitReferenceLine, '').trim();
  return reference ? '$plain\n\n$portraitReferenceLine' : plain;
}

/// Bodies shown undressed, which a story may mention but a picture shows.
final _undressed = RegExp(
  r'\b(?:naked(?! (?:blade|sword|steel|eye|flame|truth))|nude|topless|'
  r'bottomless(?! (?:pit|well|bag|hole|chasm|depth))|undress\w*|unclothed|'
  r'see-through|'
  r'(?:in|wear(?:s|ing)?|wore) (?:only |just )?(?:\w+ ){0,2}(?:underwear|lingerie|bikini))\b',
  caseSensitive: false,
);

const portraitSexualMessage =
    'This was not sent: AzeRPG does not create sexual pictures. Change the '
    'prompt and try again.';
const portraitAgeMessage =
    'This was not sent: a sexual picture is only possible of a character '
    'whose age is on the card and is 18 or over. Change the prompt and try '
    'again.';

/// Why [prompt] may not be sent for a picture of [character], or null.
///
/// No build sends a sexual prompt for a character under 18 or of unknown
/// age, or one that names a child. A build without Explicit mode (Google
/// Play, #251) sends none at all.
String? portraitPromptProblem(
  String prompt,
  Map<String, dynamic> character, {
  bool explicitModeAllowed = explicitModeBuild,
}) {
  final sexual =
      _undressed.hasMatch(prompt) ||
      hasSexualizedContent(prompt) ||
      hasExplicitContent(prompt);
  if (sexual && !explicitModeAllowed) return portraitSexualMessage;
  final age = characterAge(character);
  final adult = age != null && age >= adultAge && !isMinor(character);
  // The prompt may give another age than the card does.
  final promptAge = characterAge({'description': prompt});
  final adultInPrompt =
      (promptAge == null || promptAge >= adultAge) &&
      !breaksAgeRule('$prompt sex', childInScene: false);
  return (sexual || hasSexualContent(prompt)) && !(adult && adultInPrompt)
      ? portraitAgeMessage
      : null;
}
