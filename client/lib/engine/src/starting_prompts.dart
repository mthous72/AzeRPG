/// Random starting points for what a character does next (#834): the
/// engine deals a few from a list of its own each turn, so the model's
/// first idea is not always the obvious one. They are offered, never
/// ordered, and go in the turn-specific protected text, so the cached
/// fixed prefix does not change (#532).
library;

import 'check_decision.dart' show checkSeed;
import 'py_random.dart';

/// Whether turns are dealt starting points unless a caller says otherwise.
/// Off: the A/B playtest showed no benefit (#834, thoughts/shared/playtests).
const startingPromptsDefault = false;

/// How many starting points a turn is dealt.
const startingPromptCount = 2;

/// The starting points the engine deals from. Short, concrete and neutral
/// about tone; written for this engine.
const startingPrompts = [
  'a small comfort they want right now',
  'something they meant to do earlier and have not done',
  'a task of their own that they go back to',
  'a favour they decide to ask of someone',
  'a thing they notice that nobody else has',
  'a worry about someone who is not here',
  'a rule they quietly bend',
  'a habit that shows when they are tired',
  'a debt they remember',
  'an errand that takes them elsewhere for a moment',
  'a plan they keep to themselves',
  'a smell, sound or draught that pulls their attention away',
  'a mistake they decide to hide',
  'a mistake they decide to own',
  'a promise they are on the edge of breaking',
  'a rumour they want to check',
  'an object in reach that they pick up and use',
  'a grudge that colours how they answer',
  'a joke they keep to themselves',
  'a silence they let stand',
  'a request they turn down without explaining',
  'a request they agree to on one condition',
  'a person they decide to avoid',
  'a person they decide to seek out',
  'a memory that surfaces and changes what they do',
  'a need for food, rest, warmth or water',
  'a quarrel with someone else that resumes',
  'a thing they were told and doubt',
  'a thing they know and do not say',
  'a change of mind about something small',
  'a risk they decide to take',
  'a risk they decide to refuse',
  'a bit of news they have been holding',
  'a job that needs finishing before anything else',
  'a sudden practical problem with what they carry or wear',
  'a decision they have put off too long',
];

/// The starting points for the turn [turnId]: [count] different ones from
/// [startingPrompts], the same for the same turn. A regenerated turn has a
/// new ID, so it is dealt new ones.
List<String> dealStartingPrompts(
  String turnId, {
  int count = startingPromptCount,
}) {
  final random = PyRandom(checkSeed('$turnId:starting-prompts'));
  final pool = [...startingPrompts];
  final dealt = <String>[];
  for (var i = 0; i < count && pool.isNotEmpty; i++) {
    dealt.add(pool.removeAt(random.randint(0, pool.length - 1)));
  }
  return dealt;
}

/// The turn text that offers [dealt], or '' when there are none. It names
/// no player: a game master story shares it.
String startingPromptsText(List<String> dealt) => dealt.isEmpty
    ? ''
    : 'Starting points for what an NPC might do next, dealt at random this turn:\n'
          '${[for (final item in dealt) '- $item'].join('\n')}\n'
          'They are optional. Use one only when it fits the scene, ignore them when it does not, '
          'and never mention them or list them.';
