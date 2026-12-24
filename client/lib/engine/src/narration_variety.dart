/// Keeps the narration from settling into the model's likeliest wording.
///
/// Two parts, both under one campaign setting:
///
/// - An opening is not left to the model's first idea. A small call asks for
///   several different ones and the engine draws one, each as likely as the
///   next: the same premise otherwise opens on the same sentence again and
///   again (`docs/research/narration-variety.md`).
/// - What the last replies overused (phrases, first words, gestures, a kind
///   of ending) is counted here, in code, and the model is told to leave it
///   out of this reply. It makes no request.
///
/// A device-only feature (ADR-009), so it has no parity fixtures.
library;

import 'dart:convert';

import 'check_decision.dart' show checkSeed;
import 'content_limits.dart' show withAdultsOnlyRule;
import 'context.dart' show ChatMessage;
import 'py_random.dart';
import 'py_text.dart' show cutText;
import 'speaker_tags.dart' show stripSpeakerTags;

/// How many openings are asked for, and the fewest a draw needs.
const openingIdeaCount = 5;
const minOpeningIdeas = 3;

/// The longest opening idea, in characters.
const maxOpeningIdeaLength = 300;

/// How many of the latest replies are read for what they overuse, and the
/// fewest that can show a habit.
const varietyWindow = 8;
const minVarietyReplies = 3;

/// The most phrases named in one turn.
const maxOverusedPhrases = 6;

/// The messages that ask for different ways to open a story with [premise].
/// [cast] are its characters, one line each; [player] is the player
/// character's name, or null in a game master story.
List<ChatMessage> openingIdeaMessages({
  required String premise,
  required List<String> cast,
  String? player,
  String tone = '',
}) {
  final system =
      'You plan how a story opens. You do not write the story. '
      'Reply with one JSON object and nothing else:\n'
      '{"openings": ["<where it opens, what is already happening and the first thing noticed, one or two sentences>"]}\n'
      'Rules:\n'
      '- Give exactly $openingIdeaCount openings that all fit the premise and what is known of the characters.\n'
      '- Make them truly different: another spot, another moment, another thing going on. '
      'Leave out the first one that comes to mind.\n'
      '- Each starts in the middle of something specific to this story: an act, an object, a line someone says, a small trouble.\n'
      '- None starts with the weather, the wind, a smell, the light or a view of the place.\n'
      '${player == null ? '' : '- Never decide what $player does, thinks or feels.\n'}'
      '- Each leads straight into the premise: its main task or trouble is already at stake, still to be done, and one of the characters listed is there.\n'
      '- Everyone acts as their description says. Do not contradict the premise, resolve it or make it impossible.';
  final user = [
    if (premise.trim().isNotEmpty) 'Premise: ${premise.trim()}',
    if (tone.trim().isNotEmpty) 'Tone: ${tone.trim()}',
    for (final line in cast) 'Character: $line',
  ].join('\n');
  return [
    ChatMessage('system', withAdultsOnlyRule(system)),
    ChatMessage('user', user),
  ];
}

/// The openings [text] holds, or none when it cannot be read or holds fewer
/// than [minOpeningIdeas]. Never throws.
List<String> readOpeningIdeas(String text) {
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end < start) return const [];
  final Object? json;
  try {
    json = jsonDecode(text.substring(start, end + 1));
  } on FormatException {
    return const [];
  }
  final given = json is Map ? json['openings'] : null;
  if (given is! List) return const [];
  final ideas = <String>{
    for (final item in given)
      if (item is String && item.trim().isNotEmpty)
        cutText(
          item.replaceAll(RegExp(r'\s+'), ' ').trim(),
          maxOpeningIdeaLength,
        ).trimRight(),
  }.take(openingIdeaCount).toList();
  return ideas.length < minOpeningIdeas ? const [] : ideas;
}

/// The opening drawn from [ideas] for turn [turnId], each as likely as the
/// next: the same for the same turn, so one tried again keeps it.
String? drawOpeningIdea(List<String> ideas, String turnId) => ideas.isEmpty
    ? null
    : ideas[PyRandom(checkSeed('$turnId:opening-idea'))
          .randint(0, ideas.length - 1)];

/// The turn text that gives the narration its opening.
String openingIdeaText(String? idea) => idea == null
    ? ''
    : 'How the story opens, chosen by the engine:\n- $idea\n'
          'Open there, in the middle of it, in your own words, and let the '
          'premise come through it before the reply ends. Do not begin '
          'with the weather, the wind, a smell or a view of the place, and '
          'never mention that the engine chose it.';

/// A stock gesture and the words that show it.
final _gestures = <(String, RegExp)>[
  (
    'any mention of eyes, a gaze or a glance',
    RegExp(r'\b(?:eyes?|gazes?|glanc(?:e|es|ed|ing))\b'),
  ),
  (
    'any mention of a hand, fingers, a thumb, knuckles or a palm',
    RegExp(r'\b(?:hands?|fingers?|thumbs?|knuckles?|palms?)\b'),
  ),
  (
    'a jaw or mouth that is set or tightens',
    RegExp(r'\bjaws?\b|\bmouth (?:set|tight)'),
  ),
  (
    'a low, soft or quiet voice, or "quietly"',
    RegExp(r'\bquietly\b|\bvoice (?:is |was )?(?:low|quiet|drop|soft)'),
  ),
  (
    'a pause, a silence or "a moment"',
    RegExp(r'\bsilence\b|\bpaus(?:e|es|ed)\b|\b(?:long|for a) moment\b'),
  ),
  (
    'a breath or a sigh',
    RegExp(r'\bbreath(?:e|es|ed)?\b|\bexhal|\bsigh(?:s|ed)?\b'),
  ),
  ('shoulders or a shrug', RegExp(r'\bshoulders?\b|\bshrug')),
];

/// Words that carry no wording of their own: a phrase of these alone is
/// grammar, not a habit.
const _plain = {
  'a', 'an', 'and', 'are', 'as', 'at', 'be', 'been', 'but', 'by', 'for', //
  'from', 'had', 'has', 'have', 'he', 'her', 'him', 'his', 'in', 'into',
  'is', 'it', 'its', 'not', 'of', 'on', 'one', 'or', 'out', 'she', 'that',
  'the', 'their', 'them', 'then', 'there', 'they', 'this', 'to', 'up', 'was',
  'were', 'what', 'who', 'with', 'you', 'your', //
};

final _word = RegExp(r"[\p{L}\p{N}]+(?:['’][\p{L}]+)*", unicode: true);

List<String> _words(String text) => [
  for (final match in _word.allMatches(text.toLowerCase()))
    match[0]!.replaceAll('’', "'"),
];

/// What the latest of [narrations] (oldest first) overuse.
class OverusedWording {
  const OverusedWording({
    this.phrases = const [],
    this.starts = const [],
    this.gestures = const [],
    this.endsOnSpeech = false,
  });

  /// Wordings of four words or more that at least three replies share.
  final List<String> phrases;

  /// First words that at least three of the last five replies share.
  final List<String> starts;

  /// Stock gestures in at least four of the last five replies (or in every
  /// one, when there are fewer).
  final List<String> gestures;

  /// Whether nearly every recent reply ended on a spoken line.
  final bool endsOnSpeech;

  int get count =>
      phrases.length + starts.length + gestures.length + (endsOnSpeech ? 1 : 0);
}

/// Reads [narrations] (oldest first) for what they overuse. [names], the
/// characters' and places' names, are not wording: a phrase that is a name
/// and plain words is left out.
OverusedWording overusedWording(
  List<String> narrations, {
  Iterable<String> names = const [],
}) {
  final told = [
    for (final text in narrations)
      if (stripSpeakerTags(text).trim() case final plain when plain.isNotEmpty)
        plain,
  ];
  if (told.length < minVarietyReplies) return const OverusedWording();
  final recent = told.length <= varietyWindow
      ? told
      : told.sublist(told.length - varietyWindow);
  final last = recent.length <= 5 ? recent : recent.sublist(recent.length - 5);
  final known = {
    ..._plain,
    for (final name in names)
      for (final word in _words(name)) ...[word, "$word's"],
  };

  // Each phrase counts once a reply, so one reply cannot make a habit.
  final replies = <String, int>{};
  for (final text in recent) {
    final words = _words(text);
    final here = <String>{};
    for (var size = 4; size <= 6; size++) {
      for (var i = 0; i + size <= words.length; i++) {
        final phrase = words.sublist(i, i + size);
        if (phrase.where((word) => !known.contains(word)).length < 2) continue;
        here.add(phrase.join(' '));
      }
    }
    for (final phrase in here) {
      replies[phrase] = (replies[phrase] ?? 0) + 1;
    }
  }
  final shared =
      [
        for (final MapEntry(:key, :value) in replies.entries)
          if (value >= minVarietyReplies) (key, value),
      ]..sort((a, b) {
        final most = b.$2.compareTo(a.$2);
        if (most != 0) return most;
        final longest = b.$1.length.compareTo(a.$1.length);
        return longest != 0 ? longest : a.$1.compareTo(b.$1);
      });
  final phrases = <String>[];
  for (final (phrase, _) in shared) {
    if (phrases.length == maxOverusedPhrases) break;
    // Overlapping cuts of one wording are named once.
    if (phrases.any((kept) => _overlap(kept, phrase))) continue;
    phrases.add(phrase);
  }

  final starts = <String, int>{};
  for (final text in last) {
    final first = _words(text).firstOrNull;
    if (first != null) starts[first] = (starts[first] ?? 0) + 1;
  }
  final habit = last.length < 5 ? last.length : 4;
  return OverusedWording(
    phrases: phrases,
    starts: [
      for (final MapEntry(:key, :value) in starts.entries)
        if (value >= minVarietyReplies) key,
    ],
    gestures: [
      for (final (name, words) in _gestures)
        if (last.where((text) => words.hasMatch(text.toLowerCase())).length >=
            habit)
          name,
    ],
    endsOnSpeech:
        last.where((text) => RegExp('["”]\\s*\$').hasMatch(text)).length >=
        habit,
  );
}

/// Whether [a] and [b] share three words in a row.
bool _overlap(String a, String b) {
  final words = b.split(' ');
  for (var i = 0; i + 3 <= words.length; i++) {
    if (' $a '.contains(' ${words.sublist(i, i + 3).join(' ')} ')) return true;
  }
  return false;
}

/// The note that says what [wording] to leave out, or '' for none. It goes
/// last in the prompt, after the player's action: in the per-turn protected
/// text, thousands of tokens earlier, Claude Haiku 5.5 did not follow it
/// (`docs/research/narration-variety.md`). It only asks for other wording, so
/// it needs none of the protected text's authority.
String overusedWordingText(OverusedWording wording) {
  if (wording.count == 0) return '';
  return [
    'Note to the narrator about wording, not part of the story. Your last '
        'replies keep using the same things. This reply must not have:',
    for (final start in wording.starts) '- "$start" as its first word',
    for (final phrase in wording.phrases) '- the words "$phrase"',
    for (final gesture in wording.gestures) '- $gesture',
    if (wording.endsOnSpeech) '- a spoken line at its end',
    'Do not swap one for a near copy: show something else, particular to '
        'this moment. What the player just asked about or named may still be '
        'said. Never mention this note. Reply in the same format as always.',
  ].join('\n');
}
