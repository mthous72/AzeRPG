/// The SRD 5.2.1 conditions (#876): what each one is, and one parser that
/// finds it in the free text of `MechanicalState.conditions`.
///
/// The table holds a key, a name and flags only, no rules text (ADR-012
/// point 2). It is the bundled rules data's `conditions` list, kept here so a
/// turn needs no rules data (the same pattern as `stealthDisadvantageArmor`);
/// a test checks it against the data, which `tools/srd/convert_srd.py`
/// generates.
library;

import 'py_text.dart';

/// The highest exhaustion level.
const maxExhaustionLevel = 6;

/// One SRD condition, as flags. See `tools/srd/convert_srd.py` for what each
/// flag means.
class SrdConditionRule {
  const SrdConditionRule(
    this.key,
    this.name, {
    this.disadvantageOnChecks = false,
    this.disadvantageOnAttacksOnly = false,
    this.autoFailSaves = const [],
    this.speedZero = false,
    this.implies = const [],
    this.hasLevels = false,
  });

  /// The lower-case key, such as `poisoned`.
  final String key;

  /// The name, such as `Poisoned`.
  final String name;

  /// It gives disadvantage on ability checks.
  final bool disadvantageOnChecks;

  /// It gives disadvantage on the creature's own attack rolls, and not on
  /// checks.
  final bool disadvantageOnAttacksOnly;

  /// The abilities whose saving throws it fails automatically.
  final List<String> autoFailSaves;

  /// It makes the creature's Speed 0.
  final bool speedZero;

  /// The keys of the conditions it includes.
  final List<String> implies;

  /// It has levels (Exhaustion).
  final bool hasLevels;
}

/// The 15 SRD 5.2.1 conditions, in key order.
const srdConditions = <SrdConditionRule>[
  SrdConditionRule('blinded', 'Blinded', disadvantageOnAttacksOnly: true),
  SrdConditionRule('charmed', 'Charmed'),
  SrdConditionRule('deafened', 'Deafened'),
  SrdConditionRule('exhaustion', 'Exhaustion', hasLevels: true),
  SrdConditionRule('frightened', 'Frightened', disadvantageOnChecks: true),
  SrdConditionRule('grappled', 'Grappled', speedZero: true),
  SrdConditionRule('incapacitated', 'Incapacitated'),
  SrdConditionRule('invisible', 'Invisible'),
  SrdConditionRule(
    'paralyzed',
    'Paralyzed',
    autoFailSaves: ['strength', 'dexterity'],
    speedZero: true,
    implies: ['incapacitated'],
  ),
  SrdConditionRule(
    'petrified',
    'Petrified',
    autoFailSaves: ['strength', 'dexterity'],
    speedZero: true,
    implies: ['incapacitated'],
  ),
  SrdConditionRule('poisoned', 'Poisoned', disadvantageOnChecks: true),
  SrdConditionRule('prone', 'Prone', disadvantageOnAttacksOnly: true),
  SrdConditionRule(
    'restrained',
    'Restrained',
    disadvantageOnAttacksOnly: true,
    speedZero: true,
  ),
  SrdConditionRule(
    'stunned',
    'Stunned',
    autoFailSaves: ['strength', 'dexterity'],
    implies: ['incapacitated'],
  ),
  SrdConditionRule(
    'unconscious',
    'Unconscious',
    autoFailSaves: ['strength', 'dexterity'],
    speedZero: true,
    implies: ['incapacitated', 'prone'],
  ),
];

final _byKey = {for (final rule in srdConditions) rule.key: rule};

/// The table entry for [key], or null.
SrdConditionRule? conditionRule(String key) => _byKey[key];

// What a condition is recognised by: the words it starts with, in any case.
// Exhaustion is also recognised as `exhausted`, as the engine always has.
final _leadingWord = RegExp(r'^[a-z]+');
final _wordCharacter = RegExp(r'[a-z0-9_]');
const _aliases = {'exhausted': 'exhaustion'};
final _number = RegExp(r'\d+');

/// A condition found in text by [parseCondition].
class ParsedCondition {
  const ParsedCondition(this.rule, this.note, this.level);

  /// The table entry.
  final SrdConditionRule rule;

  /// Its key, such as `poisoned`.
  String get key => rule.key;

  /// What follows the condition's name, trimmed, such as `of the dragon`;
  /// empty when nothing does.
  final String note;

  /// The level, for a condition that has levels: the first number in the
  /// text, 1 when there is none, at most [maxExhaustionLevel]. Null for any
  /// other condition.
  final int? level;
}

/// The condition [text] names, or null when it names none of the SRD's.
///
/// It is matched by the words the text starts with, in any case, so
/// `Poisoned`, `frightened of the dragon`, `exhaustion 2` and `exhausted`
/// all count. The word must stand alone: `poisonedness` is nothing.
ParsedCondition? parseCondition(String text) {
  final trimmed = pyStrip(text);
  final lower = trimmed.toLowerCase();
  final word = _leadingWord.firstMatch(lower)?.group(0);
  if (word == null) return null;
  final end = word.length;
  if (end < lower.length && _wordCharacter.hasMatch(lower[end])) return null;
  final rule = _byKey[_aliases[word] ?? word];
  if (rule == null) return null;
  int? level;
  if (rule.hasLevels) {
    final number = _number.firstMatch(lower)?.group(0);
    level = number == null
        ? 1
        : number.length > 2
        ? maxExhaustionLevel
        : int.parse(number);
    if (level > maxExhaustionLevel) level = maxExhaustionLevel;
  }
  return ParsedCondition(rule, pyStrip(trimmed.substring(end)), level);
}

/// What a set of conditions does beyond their names (#877): the conditions
/// they include and the Speed 0 they cause, each with the condition that
/// gives it. The engine shows these; it never adds them to the stored list.
class ConditionEffects {
  const ConditionEffects(this.implied, this.speedZeroFrom);

  /// No effects.
  static const none = ConditionEffects([], null);

  /// Each condition implied by a stored one that the character does not
  /// also have stored, once, with the key of the condition that implies it.
  final List<({String key, String from})> implied;

  /// The key of the first stored condition that makes the Speed 0; null when
  /// none does.
  final String? speedZeroFrom;

  /// Whether there is nothing to show.
  bool get isEmpty => implied.isEmpty && speedZeroFrom == null;

  /// Each effect in words, such as `incapacitated (from paralyzed)` and
  /// `speed 0 (from paralyzed)`.
  List<String> get descriptions => [
    for (final effect in implied) '${effect.key} (from ${effect.from})',
    if (speedZeroFrom case final from?) 'speed 0 (from $from)',
  ];
}

/// The effects of [stored] conditions, as free text (see [parseCondition]).
/// A condition the table does not know has none.
ConditionEffects conditionEffects(Iterable<String> stored) {
  final parsed = [for (final text in stored) ?parseCondition(text)];
  final have = {for (final found in parsed) found.key};
  final implied = <({String key, String from})>[];
  String? speedZeroFrom;
  for (final found in parsed) {
    for (final key in found.rule.implies) {
      if (have.contains(key) || implied.any((item) => item.key == key)) {
        continue;
      }
      implied.add((key: key, from: found.key));
    }
    if (found.rule.speedZero) speedZeroFrom ??= found.key;
  }
  return ConditionEffects(List.unmodifiable(implied), speedZeroFrom);
}
