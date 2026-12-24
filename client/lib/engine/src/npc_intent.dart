/// What the NPCs do this turn, chosen by a weighted draw before the
/// narration (#835).
///
/// The narration model decides what each NPC does while it writes the reply,
/// so it usually takes the most obvious move. With this option on, a small
/// call before the narration asks the model for 3 to 5 candidate actions for
/// each NPC that is due to act, with a goal and a weight each. The engine
/// reads them, checks the rules the prompt gave, and draws one candidate per
/// NPC with the seeded `PyRandom`. Only the winner goes to the narration.
///
/// This is the split `decideCheck` already makes for checks: the model
/// proposes, the engine rolls. A device-only feature (ADR-009), so it has no
/// parity fixtures.
library;

import 'dart:convert';

import 'check_decision.dart' show checkSeed;
import 'content_limits.dart' show withAdultsOnlyRule;
import 'context.dart' show ChatMessage;
import 'py_random.dart';
import 'py_text.dart' show cutText;

/// The proposal kind of the outcome that records a turn's draw.
const npcIntentOutcomeKind = 'npc_intent';

/// The most candidates one NPC may have; any more are left out.
const maxIntentCandidates = 5;

/// The fewest candidates an NPC needs for a draw to mean something.
const minIntentCandidates = 3;

/// The most NPCs one turn draws for.
const maxIntentNpcs = 4;

/// The longest candidate action and goal, in characters.
const maxIntentActionLength = 240;
const maxIntentGoalLength = 60;

/// One thing an NPC might do.
class NpcCandidate {
  const NpcCandidate({
    required this.action,
    required this.goal,
    required this.weight,
    required this.addressesPlayer,
    required this.asksPlayer,
  });

  final String action;

  /// What the action serves, a few words. Candidates with the same goal
  /// (without regard to case) share the goal's chance.
  final String goal;

  /// How likely the model thinks it is, 1 to 10.
  final int weight;

  /// Whether the action is aimed at the player character.
  final bool addressesPlayer;

  /// Whether the action asks the player character for something.
  final bool asksPlayer;

  String get goalKey => goal.toLowerCase();
}

/// The candidates for one NPC.
class NpcIntent {
  const NpcIntent(this.name, this.candidates);

  final String name;
  final List<NpcCandidate> candidates;
}

/// What a reply gave: the NPCs with usable candidates, and whether the reply
/// as a whole was sound.
class NpcIntentReading {
  const NpcIntentReading(this.intents, {required this.sound});

  final List<NpcIntent> intents;

  /// False when the reply could not be read, or an NPC it listed with
  /// candidates broke a rule. Worth asking again.
  final bool sound;
}

/// Words that show the player speaking to somebody.
final _speech = RegExp(
  r'["“”?]|\b(?:ask|tell|say|answer|repl(?:y|ies)|whisper|shout|call|greet|'
  r'thank|beg|plead|demand|warn|offer|promise|speak|talk)s?\b',
  caseSensitive: false,
);

/// Whether [playerInput] is aimed at the NPC [name]: it has a word of the
/// name, or, when that NPC is the [only] one present, the player speaks.
///
/// Such an NPC gets no draw and just responds. The candidates are partly
/// ones that ignore the player, so a draw made an NPC who was asked
/// something walk off (`docs/research/narration-variety.md`).
bool playerAddressesNpc(String playerInput, String name, {required bool only}) {
  Set<String> words(String text) => {
    for (final word in RegExp(
      r'[\p{L}\p{N}]+',
      unicode: true,
    ).allMatches(text.toLowerCase()))
      word[0]!,
  };
  final named = words(name)..removeAll(const {'the', 'of', 'a', 'an', 'and'});
  return words(playerInput).any(named.contains) ||
      (only && _speech.hasMatch(playerInput));
}

/// The candidates asked for each NPC, as the model's JSON.
const _shape =
    '{"npcs": [{"name": "<an NPC listed below>", "candidates": ['
    '{"action": "<what happens, one sentence>", "goal": "<what it serves, a few words>", '
    '"weight": <whole number 1 to 10>, "addresses_player": true or false, '
    '"asks_player": true or false}]}]}';

/// The messages of the intent call (#835): what to ask, and the scene.
///
/// [npcs] are the NPCs that may act; an NPC with an [activity] may be left
/// out by the model when it is only carrying on with it. [player] is the
/// player character's name, or null in a game master story.
List<ChatMessage> npcIntentMessages({
  required List<({String name, String description, String? activity})> npcs,
  required String playerInput,
  String? player,
  String sceneContext = '',
  String lastNarration = '',
}) {
  final who = player ?? 'the player character';
  final system =
      'You decide what characters in a story do next. You do not write the story. '
      'Reply with one JSON object and nothing else:\n$_shape\n'
      'Rules:\n'
      '- Give $minIntentCandidates to $maxIntentCandidates candidates for each NPC listed.\n'
      '- Leave "candidates" empty for an NPC who is only carrying on with the activity listed for them and has not been interrupted.\n'
      '- The candidates must differ in what actually happens, not only in why.\n'
      '- At most one candidate may ask $who for something.\n'
      '- At least two candidates must not address $who at all.\n'
      '- The weight says how likely the candidate is. Give an unusual but fitting candidate a higher weight than a generic one.\n'
      '- Never decide what $who does, thinks or feels.';
  final user = [
    if (sceneContext.isNotEmpty) sceneContext,
    for (final npc in npcs)
      'NPC ${npc.name}: ${npc.description}'
          '${npc.activity == null ? '' : ' Right now they are ${npc.activity}.'}',
    if (lastNarration.isNotEmpty) 'Last narration: $lastNarration',
    player == null
        ? "The game master's direction: $playerInput"
        : "$player's action: $playerInput",
  ].join('\n');
  return [
    ChatMessage('system', withAdultsOnlyRule(system)),
    ChatMessage('user', user),
  ];
}

/// What [text] holds, for the NPCs named in [names] (any other name is
/// left out). Never throws: a reply that cannot be read gives no intents and
/// is not sound.
///
/// An NPC's candidates are used only when there are 3 to 5 valid ones and at
/// least two do not address the player; at most one asks the player, and the
/// rest of the askers are dropped. An empty list leaves the NPC out and is
/// sound: it is how a model says an NPC carries on.
NpcIntentReading readNpcIntents(String text, {required List<String> names}) {
  final Object? json;
  try {
    json = jsonDecode(_withoutFence(text));
  } on FormatException {
    return const NpcIntentReading([], sound: false);
  }
  final listed = json is Map ? json['npcs'] : null;
  if (listed is! List) return const NpcIntentReading([], sound: false);
  final byName = {for (final name in names) name.toLowerCase(): name};
  final intents = <NpcIntent>[];
  var sound = true;
  final seen = <String>{};
  for (final entry in listed) {
    if (entry is! Map) {
      sound = false;
      continue;
    }
    final name = entry['name'] is String
        ? byName[(entry['name'] as String).trim().toLowerCase()]
        : null;
    if (name == null || !seen.add(name)) continue;
    final given = entry['candidates'];
    if (given is! List) {
      sound = false;
      continue;
    }
    if (given.isEmpty) continue;
    final candidates = _candidates(given);
    if (candidates == null) {
      sound = false;
      continue;
    }
    intents.add(NpcIntent(name, candidates));
  }
  if (intents.length > maxIntentNpcs) {
    intents.removeRange(maxIntentNpcs, intents.length);
  }
  return NpcIntentReading(intents, sound: sound);
}

List<NpcCandidate>? _candidates(List<Object?> given) {
  var valid = <NpcCandidate>[];
  for (final item in given.take(maxIntentCandidates)) {
    if (item is! Map) continue;
    final action = _line(item['action'], maxIntentActionLength);
    final goal = _line(item['goal'], maxIntentGoalLength);
    final weight = item['weight'];
    final whole = weight is int
        ? weight
        : weight is double && weight == weight.roundToDouble()
        ? weight.toInt()
        : null;
    if (action == null || goal == null || whole == null) continue;
    if (whole < 1 || whole > 10) continue;
    valid.add(
      NpcCandidate(
        action: action,
        goal: goal,
        weight: whole,
        // A missing flag is the cautious reading: aimed at the player, and
        // not asking.
        addressesPlayer: item['addresses_player'] != false,
        asksPlayer: item['asks_player'] == true,
      ),
    );
  }
  // At most one candidate asks the player: keep the heaviest asker.
  final askers = valid.where((c) => c.asksPlayer).toList();
  if (askers.length > 1) {
    askers.sort((a, b) => b.weight.compareTo(a.weight));
    final keep = askers.first;
    valid = [
      for (final c in valid)
        if (!c.asksPlayer || identical(c, keep)) c,
    ];
  }
  if (valid.length < minIntentCandidates) return null;
  if (valid.where((c) => !c.addressesPlayer).length < 2) return null;
  return valid;
}

/// [value] as one line of at most [max] characters, or null when it is not
/// text or is empty.
String? _line(Object? value, int max) {
  if (value is! String) return null;
  final line = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (line.isEmpty) return null;
  return cutText(line, max).trimRight();
}

String _withoutFence(String text) {
  final trimmed = text.trim();
  if (!trimmed.startsWith('```')) return trimmed;
  return trimmed
      .split('\n')
      .skip(1)
      .takeWhile((line) => !line.trim().startsWith('```'))
      .join('\n')
      .trim();
}

/// One NPC's draw: the candidates, the chance each had, and the winner.
class NpcIntentDraw {
  const NpcIntentDraw({
    required this.name,
    required this.candidates,
    required this.chances,
    required this.chosen,
  });

  final String name;
  final List<NpcCandidate> candidates;

  /// Each candidate's chance, in the order of [candidates], adding to 1.
  final List<double> chances;

  /// The index in [candidates] of the winner.
  final int chosen;

  NpcCandidate get winner => candidates[chosen];

  /// The draw as stored with the turn.
  Map<String, dynamic> get json => {
    'name': name,
    'chosen': chosen,
    'candidates': [
      for (final (i, c) in candidates.indexed)
        {
          'action': c.action,
          'goal': c.goal,
          'weight': c.weight,
          'addresses_player': c.addressesPlayer,
          'asks_player': c.asksPlayer,
          'chance': double.parse(chances[i].toStringAsFixed(4)),
        },
    ],
  };
}

/// The chance of each of [candidates] (#835).
///
/// Each goal gets a share, which its methods divide in proportion to their
/// weights. A goal's share is the weight of its heaviest method, so
/// splitting a goal into more methods does not raise its total chance: the
/// methods share it. The chances add to 1.
List<double> intentChances(List<NpcCandidate> candidates) {
  final share = <String, int>{};
  final total = <String, int>{};
  for (final c in candidates) {
    final best = share[c.goalKey];
    if (best == null || c.weight > best) share[c.goalKey] = c.weight;
    total[c.goalKey] = (total[c.goalKey] ?? 0) + c.weight;
  }
  final effective = [
    for (final c in candidates)
      share[c.goalKey]! * c.weight / total[c.goalKey]!,
  ];
  final sum = effective.fold(0.0, (a, b) => a + b);
  return [for (final e in effective) e / sum];
}

/// The draw for [intent] on turn [turnId]: the same for the same turn, so a
/// turn tried again keeps its draw, and different for the new turn that
/// Regenerate plays.
NpcIntentDraw drawNpcIntent(NpcIntent intent, String turnId) {
  final chances = intentChances(intent.candidates);
  final random = PyRandom(checkSeed('$turnId:npc-intent:${intent.name}'));
  // A whole number out of a million, so the draw is exact on every platform.
  final point = random.randint(0, 999999) / 1000000;
  var cumulative = 0.0;
  var chosen = chances.length - 1;
  for (final (i, chance) in chances.indexed) {
    cumulative += chance;
    if (point < cumulative) {
      chosen = i;
      break;
    }
  }
  return NpcIntentDraw(
    name: intent.name,
    candidates: intent.candidates,
    chances: chances,
    chosen: chosen,
  );
}

/// The draws for [intents] on turn [turnId].
List<NpcIntentDraw> drawNpcIntents(List<NpcIntent> intents, String turnId) => [
  for (final intent in intents) drawNpcIntent(intent, turnId),
];

/// The turn text that gives the narration the winners, or '' for none. It
/// goes in the engine's per-turn protected text.
String npcIntentText(List<NpcIntentDraw> draws) => draws.isEmpty
    ? ''
    : 'What the NPCs do this turn, chosen by the engine:\n'
          '${[for (final draw in draws) '- ${draw.name} does: ${draw.winner.action}'].join('\n')}\n'
          'Write each of these as part of the narration. Do not give those characters other new actions this turn, '
          'and never mention that the engine chose them.';

/// The outcome that stores [draws] with the turn: not authoritative, and
/// for the director only.
Map<String, dynamic> npcIntentOutcomePayload(List<NpcIntentDraw> draws) => {
  'npcs': [for (final draw in draws) draw.json],
};

/// The draws stored in [outcomes] (a turn's `outcomes`), as one line each:
/// `Edrin: <winner>`, for a director-only view. Anything unreadable is left
/// out.
List<String> savedNpcIntentLines(Object? outcomes) {
  if (outcomes is! List) return const [];
  final lines = <String>[];
  for (final outcome in outcomes) {
    if (outcome is! Map || outcome['kind'] != npcIntentOutcomeKind) continue;
    final payload = outcome['payload'];
    final npcs = payload is Map ? payload['npcs'] : null;
    if (npcs is! List) continue;
    for (final npc in npcs) {
      if (npc is! Map) continue;
      final candidates = npc['candidates'];
      final chosen = npc['chosen'];
      if (candidates is! List || chosen is! int) continue;
      final parts = <String>[];
      for (final (i, c) in candidates.indexed) {
        if (c is! Map) continue;
        final percent = ((c['chance'] as num? ?? 0) * 100).round();
        parts.add(
          '${i == chosen ? '>> ' : ''}${c['action']} '
          '(${c['goal']}, weight ${c['weight']}, $percent%)',
        );
      }
      lines.add('${npc['name']}: ${parts.join(' | ')}');
    }
  }
  return lines;
}
