/// Filling a card's empty fields from what the card itself says (#1325,
/// #1350): the facts it writes under labels, then, for the story fields still
/// empty, sentences picked from its prose. No model is asked.
library;

import '../../engine/engine.dart'
    show adultAge, characterAge, cutText, isMinor, maxPronounsLength;
import '../json_coerce.dart';
import 'card_greetings.dart';
import 'card_repair.dart';
import 'character_card_editor.dart';
import 'speech_style_writer.dart';

/// The reason shown for a value copied from the card.
const cardFactReason = 'Read from the card.';

const _labels =
    'age|gender|sex|pronouns|personality traits|personality|traits|voice|'
    'speech style|speaking style|speech|backstory|background story|history|'
    'goals|goal|motivations|motivation|nicknames|nickname|aliases|'
    'background';

/// `Label(value)`, as many cards write their facts; `Label (value)` only at
/// the start of a line, where it is not prose.
final _bracketed = RegExp(
  '(?:(?<![\\w{])($_labels)|^[ \\t*_•>\\-]*($_labels)[ \\t]+)\\(',
  caseSensitive: false,
  multiLine: true,
);

/// A label alone on its line with a bulleted list under it.
final _listed = RegExp(
  '^[ \\t#*_]*($_labels)[ \\t*_]*:[ \\t*_]*\\r?\\n'
  '((?:[ \\t]*[-*•][ \\t]+.+(?:\\r?\\n|\$))+)',
  caseSensitive: false,
  multiLine: true,
);

/// A line such as `Label: value` or `- **Label:** value`.
final _lined = RegExp(
  '^[ \\t*_•>\\-\\[{]*"?($_labels)"?[ \\t*_]*[:=][ \\t*_]*(.+?)[ \\t\\]}]*\$',
  caseSensitive: false,
  multiLine: true,
);

/// What [text] states under the labels above, by lower-case label, in the
/// order written.
Map<String, List<String>> labelledFacts(String text) {
  final facts = <String, List<String>>{};
  void add(String label, String value) {
    // Some cards end each field with a semicolon: `Age: 27;`.
    var clean = value.trim().replaceFirst(RegExp(r'[;,\s]+$'), '');
    // W++ cards quote each item: Personality("kind" + "shy").
    final quoted = [
      for (final m in RegExp('"([^"]*)"').allMatches(clean)) m.group(1)!.trim(),
    ];
    if (quoted.isNotEmpty && clean.startsWith('"')) clean = quoted.join(', ');
    if (clean.isNotEmpty &&
        !RegExp(
          r'^(?:none|n/a|unknown)\.?$',
          caseSensitive: false,
        ).hasMatch(clean)) {
      facts.putIfAbsent(label.toLowerCase(), () => []).add(clean);
    }
  }

  for (final match in _bracketed.allMatches(text)) {
    var depth = 1;
    for (var i = match.end; i < text.length; i++) {
      if (text[i] == '(') depth++;
      if (text[i] == ')' && --depth == 0) {
        add(match.group(1) ?? match.group(2)!, text.substring(match.end, i));
        break;
      }
    }
  }
  for (final match in _lined.allMatches(text)) {
    add(match.group(1)!, match.group(2)!);
  }
  for (final match in _listed.allMatches(text)) {
    add(
      match.group(1)!,
      match
          .group(2)!
          .trim()
          .split('\n')
          .map((l) => l.trim().replaceFirst(RegExp(r'^[-*•]\s+'), ''))
          .join('\n'),
    );
  }
  return facts;
}

const _units = [
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];
const _tens = [
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

/// The age [value] states when that is all it says, in digits or words
/// ("21", "twenty one", "21 years old"); null for anything else, such as
/// "300, looks sixteen".
int? statedAge(String value) {
  final text = value
      .toLowerCase()
      .replaceFirst(RegExp(r'[\s-]*(?:years?|yrs?|yo)(?:[\s-]*old)?\b'), '')
      .replaceFirst(RegExp(r'\.$'), '')
      .trim();
  if (RegExp(r'^\d{1,4}$').hasMatch(text)) return int.parse(text);
  final words = text.split(RegExp(r'[\s-]+'));
  if (words.length == 1) {
    final unit = _units.indexOf(words.single);
    if (unit >= 0) return unit + 1;
    final ten = _tens.indexOf(words.single);
    return ten < 0 ? null : (ten + 2) * 10;
  }
  if (words.length != 2) return null;
  final ten = _tens.indexOf(words.first);
  final unit = _units.indexOf(words.last);
  return ten < 0 || unit < 0 || unit > 8 ? null : (ten + 2) * 10 + unit + 1;
}

/// The age to record for [character]: the youngest of what the card records
/// or states. Null when it says none, and, failing closed, when an adult age
/// would come with an age label that says something else too or with text
/// that calls the character a child (#1049).
int? _ageOf(Map<String, dynamic> character, List<String> labelled) {
  final ages = <int>[?characterAge(character)];
  var unclear = false;
  for (final value in labelled) {
    final age = statedAge(value);
    if (age == null) {
      unclear = true;
    } else {
      ages.add(age);
    }
  }
  if (ages.isEmpty) return null;
  final youngest = ages.reduce((a, b) => a < b ? a : b);
  if (youngest >= adultAge && (unclear || isMinor(character))) return null;
  return youngest;
}

/// [character] with [age], from the form or the card, recorded on it, so the
/// age rules see it.
Map<String, dynamic> withRecordedAge(
  Map<String, dynamic> character,
  String age,
) {
  final extensions = jsonMap(character['extensions']);
  return {
    ...character,
    'extensions': {
      ...extensions,
      'story': {...jsonMap(extensions['story']), 'age': age},
    },
  };
}

String _cutToSentence(String text, int length) {
  if (text.length <= length) return text;
  final cut = cutText(text, length);
  final sentence = cut.lastIndexOf('. ');
  return sentence > 0 ? cut.substring(0, sentence + 1) : cut.trimRight();
}

List<String> _items(List<String>? values, Pattern separator) => {
  for (final value in values ?? const <String>[])
    for (final item in value.split(separator))
      if (item.trim().isNotEmpty) item.trim(),
}.toList();

/// The card's prose as whole sentences: labelled blocks, label lines, list
/// marks, markup and sentences about the player are left out.
List<String> _sentences(String text, String name) {
  var plain = text.replaceAll('\r', '');
  // `Label(...)` blocks are read as labels, not as prose.
  plain = plain.replaceAll(
    RegExp(r'[A-Za-z][\w ]{0,30}\((?:[^()]|\([^()]*\))*\)'),
    '\n',
  );
  if (name.isNotEmpty) plain = plain.replaceAll('{{char}}', name);
  final sentences = <String>[];
  for (var line in plain.split('\n')) {
    if (line.toLowerCase().contains('{{user}}')) {
      line = line
          .split(RegExp(r'(?<=[.!?])\s+'))
          .where((s) => !s.toLowerCase().contains('{{user}}'))
          .join(' ');
    }
    line = line
        .replaceAll(RegExp(r'[*_#\[\]{}"]+'), '')
        .replaceFirst(RegExp(r'^[\s>•-]+'), '')
        // A short label before prose: `Background: She grew up...`.
        .replaceFirst(RegExp(r'^[A-Za-z][A-Za-z ]{0,30}:\s*'), '')
        .trim();
    for (final sentence in line.split(RegExp(r'(?<=[.!?])\s+'))) {
      final clean = sentence.trim();
      if (clean.split(RegExp(r'\s+')).length >= 4 &&
          RegExp(r'^[A-Z].*[.!?]$').hasMatch(clean)) {
        sentences.add(clean);
      }
    }
  }
  return sentences;
}

final _goalWords = RegExp(
  r'\b(?:want(?:s|ed)? to|wish(?:es)? to|hopes? (?:to|for|of)|'
  r'dreams? (?:of|about)|aims? to|longs? (?:to|for)|seeks? to|'
  r'determined to|goal is|trying to|tries to|striv(?:es|ing) to|'
  r'aspires? to|yearns? (?:to|for))\b',
  caseSensitive: false,
);

final _pastWords = RegExp(
  r'\b(?:grew up|was born|born (?:in|to|into|on)|was raised|'
  r'raised (?:in|by|on)|childhood|as a child|years ago|used to|'
  r'once (?:a|an|was|worked|served)|orphan(?:ed|age)?|'
  r'(?:her|his|their) parents|joined|moved to|left home|'
  r'worked (?:as|at|in)|served (?:as|in))\b',
  caseSensitive: false,
);

final _speechWords = RegExp(
  r'\b(?:speaks?|speaking|talks?|talking|voice|accent|stutters?|stammers?|'
  r'mutters?|tone|dialect|slang|curses|swears)\b',
  caseSensitive: false,
);

/// Words that name a trait, looked for where the card describes the
/// character.
const _traitWords = {
  'adventurous',
  'aggressive',
  'aloof',
  'ambitious',
  'anxious',
  'arrogant',
  'awkward',
  'blunt',
  'bold',
  'brave',
  'bubbly',
  'calm',
  'caring',
  'cautious',
  'charming',
  'cheerful',
  'clever',
  'clumsy',
  'cold',
  'compassionate',
  'competitive',
  'confident',
  'cunning',
  'curious',
  'cynical',
  'determined',
  'devoted',
  'diligent',
  'disciplined',
  'dutiful',
  'eager',
  'easygoing',
  'emotional',
  'energetic',
  'fearless',
  'fierce',
  'friendly',
  'generous',
  'gentle',
  'gloomy',
  'greedy',
  'gruff',
  'gullible',
  'hardworking',
  'honest',
  'hopeful',
  'humble',
  'impulsive',
  'independent',
  'insecure',
  'intelligent',
  'kind',
  'lazy',
  'lively',
  'lonely',
  'loyal',
  'mischievous',
  'modest',
  'mysterious',
  'naive',
  'nervous',
  'optimistic',
  'outgoing',
  'passionate',
  'patient',
  'perceptive',
  'playful',
  'polite',
  'practical',
  'proud',
  'protective',
  'quiet',
  'rebellious',
  'reckless',
  'reserved',
  'resourceful',
  'responsible',
  'rude',
  'ruthless',
  'sarcastic',
  'selfless',
  'sensitive',
  'serious',
  'shy',
  'sincere',
  'sly',
  'stoic',
  'strict',
  'stubborn',
  'sweet',
  'timid',
  'trusting',
  'warm',
  'wary',
  'wise',
  'witty',
};

/// The trait words in [sentences], in the order written, without those the
/// sentence denies.
List<String> _traits(Iterable<String> sentences) {
  final found = <String>{};
  for (final sentence in sentences) {
    final words = sentence.toLowerCase().split(RegExp('[^a-z]+'));
    for (var i = 0; i < words.length; i++) {
      final denied = words
          .sublist(i < 3 ? 0 : i - 3, i)
          .any(const {'not', 'never', 'no', 'isn', 'hardly'}.contains);
      if (_traitWords.contains(words[i]) && !denied) found.add(words[i]);
    }
  }
  return found.take(8).toList();
}

/// How the character talks, from habits seen in the example messages.
String _speechHabits(Map<String, dynamic> character) {
  final lines = [
    for (final line in cardExampleDialogue(character).split('\n'))
      if (line.trimLeft().startsWith('{{char}}:'))
        line
            .trimLeft()
            .substring('{{char}}:'.length)
            .replaceAll(RegExp(r'\*[^*]*\*'), ' ')
            .replaceAll('"', '')
            .trim(),
  ]..removeWhere((l) => l.isEmpty);
  final said = lines.join(' ');
  int count(String pattern) => RegExp(pattern).allMatches(said).length;
  final sentences = said
      .split(RegExp('[.!?…]+'))
      .where((s) => s.trim().isNotEmpty)
      .length;
  if (sentences == 0) return '';
  final words = said.split(RegExp(r'\s+')).length / sentences;
  return [
    if (words <= 7) 'Speaks in short sentences.',
    if (words >= 18) 'Speaks in long sentences.',
    if (count(r'\b([A-Za-z])-\1') >= 2) 'Stutters.',
    if (count(r'\.\.\.|…') * 3 >= sentences) 'Often trails off.',
    if (count('!') * 3 >= sentences) 'Exclaims often.',
  ].join(' ');
}

/// The pronouns the card's prose uses for the character, "he/him" or
/// "she/her", or null when that is not clear. Every sentence that opens with
/// one must agree, and the text must use it at least twice, and three times
/// as often as the other: a card also writes of a mother or a rival. "They"
/// is left alone, as it is mostly several people.
String? _prosePronouns(Map<String, dynamic> character, String name) {
  const he = {'he', 'him', 'his', 'himself'};
  const she = {'she', 'her', 'hers', 'herself'};
  final sentences = [
    for (final text in [
      jsonText(character['description']),
      ...jsonStrings(character['personality']),
    ])
      ..._sentences(text, name),
  ];
  var (hes, shes, heOpens, sheOpens) = (0, 0, false, false);
  for (final sentence in sentences) {
    final words = sentence
        .toLowerCase()
        .split(RegExp('[^a-z]+'))
        .where((word) => word.isNotEmpty)
        .toList();
    hes += words.where(he.contains).length;
    shes += words.where(she.contains).length;
    heOpens |= he.contains(words.firstOrNull);
    sheOpens |= she.contains(words.firstOrNull);
  }
  if (heOpens && !sheOpens && hes >= 2 && hes >= shes * 3) return 'he/him';
  if (sheOpens && !heOpens && shes >= 2 && shes >= hes * 3) return 'she/her';
  return null;
}

/// Story fields picked from the card's prose, for a card with no labels for
/// them. A field the prose says nothing about is left out.
Map<CardField, String> _fromProse(Map<String, dynamic> character, String name) {
  final sentences = _sentences(jsonText(character['description']), name);
  final found = <CardField, String>{};

  // Only sentences about the character say what they are like.
  final subjects = {
    'she',
    'he',
    'they',
    ...name.toLowerCase().split(RegExp('[^a-z]+')),
  }..remove('');
  final traits = _traits([
    ...jsonStrings(character['personality']),
    for (final sentence in sentences)
      if (subjects.contains(
        sentence.toLowerCase().split(RegExp('[^a-z]+')).first,
      ))
        sentence,
  ]);
  if (traits.length >= 2) found[CardField.personality] = traits.join('\n');

  String picked(RegExp words, int most, String separator) =>
      sentences.where(words.hasMatch).take(most).join(separator);

  final goals = picked(_goalWords, 3, '\n');
  if (goals.isNotEmpty) found[CardField.goals] = goals;
  final past = picked(_pastWords, 5, ' ');
  if (past.isNotEmpty) found[CardField.background] = past;
  var speech = picked(_speechWords, 2, ' ');
  if (speech.isEmpty) speech = _speechHabits(character);
  if (speech.isNotEmpty) found[CardField.speechStyle] = speech;
  return found;
}

/// Suggestions for the fields of [character] that are empty in [current],
/// read from the labels in its description and personality, else picked from
/// its prose. No model is asked.
List<CardRepairSuggestion> cardFactSuggestions(
  Map<String, dynamic> character,
  Map<CardField, String> current,
) {
  final name = jsonText(character['name']).trim();
  final facts = labelledFacts(
    [
      jsonText(character['description']),
      jsonStrings(character['personality']).join('\n'),
    ].join('\n'),
  );
  String named(String text) =>
      name.isEmpty ? text : text.replaceAll('{{char}}', name);
  List<String> of(List<String> labels) => [
    for (final label in labels) ...?facts[label],
  ];

  final found = <CardField, String>{};

  final age = _ageOf(character, of(['age']));
  if (age != null) found[CardField.age] = '$age';

  String? plain(List<String> labels) =>
      of(labels).firstOrNull?.replaceFirst(RegExp(r'\.$'), '').trim();
  final pronouns = plain(['pronouns']);
  final gender = plain(['gender', 'sex'])?.toLowerCase();
  if (pronouns != null && pronouns.length <= maxPronounsLength) {
    found[CardField.pronouns] = pronouns;
  } else if (const ['female', 'woman', 'girl'].contains(gender)) {
    found[CardField.pronouns] = 'she/her';
  } else if (const ['male', 'man', 'boy'].contains(gender)) {
    found[CardField.pronouns] = 'he/him';
  } else if (pronouns == null && gender == null) {
    // A gender the app does not know is not overruled by a guess.
    if (_prosePronouns(character, name) case final used?) {
      found[CardField.pronouns] = used;
    }
  }

  final traits = _items(
    of(['personality', 'personality traits', 'traits']),
    RegExp(r'[,;\n+]'),
  );
  // Prose cut at its commas reads as nonsense: that is left for the model.
  if (traits.isNotEmpty &&
      traits.every((t) => t.split(RegExp(r'\s+')).length <= 6)) {
    found[CardField.personality] = named(traits.join('\n'));
  }

  String sentence(String text) =>
      RegExp(r'[.!?]$').hasMatch(text) ? text : '$text.';
  final speech = [
    for (final voice in of(['voice'])) 'Voice: ${sentence(voice)}',
    for (final way in of(['speech', 'speech style', 'speaking style']))
      sentence(way),
  ].join(' ');
  if (speech.isNotEmpty) found[CardField.speechStyle] = named(speech);

  final story = [
    ...of(['backstory', 'background story', 'history']),
    // A short "Background" names a D&D background, not a story.
    ...of(['background']).where((v) => v.length > 60),
  ].join('\n');
  if (story.isNotEmpty) found[CardField.background] = named(story);

  final goals = _items(
    of(['goals', 'goal', 'motivations', 'motivation']),
    RegExp(r'[;\n]'),
  );
  if (goals.isNotEmpty) found[CardField.goals] = named(goals.join('\n'));

  final aliases = _items(
    of(['nickname', 'nicknames', 'aliases']),
    RegExp(r'[,;\n]'),
  );
  if (aliases.isNotEmpty) found[CardField.aliases] = aliases.join(', ');

  for (final MapEntry(key: field, value: value) in _fromProse(
    character,
    name,
  ).entries) {
    found.putIfAbsent(field, () => value);
  }

  final aged = withRecordedAge(character, found[CardField.age] ?? '');
  return [
    for (final MapEntry(key: field, value: value) in found.entries)
      if ((current[field] ?? '').trim().isEmpty &&
          speechTextAllowed(value, aged))
        CardRepairSuggestion(
          field,
          _cutToSentence(value, CardField.maxStoryLength),
          reason: cardFactReason,
        ),
  ];
}
