/// A compact summary of a fifth edition character's sheet for a turn's
/// prompt (#566): armor class, key skills, prepared spells, spell slots
/// left, gold and what the character carries, so the model can tell what
/// a character has and can do.
///
/// It is made from the character's current mechanical state in the
/// campaign (see `campaignMechanicalState`, #515), with the numbers of
/// [CheckStats] (#565), so it changes as the story spends hit points, slots
/// and items. That is why it goes with the per-turn mechanics, never in the
/// prompt's cached fixed text (#532). The spells come from the sheet itself,
/// which the state has no field for.
library;

import 'character_sheet.dart';
import 'check_stats.dart';
import 'context.dart' show charsPerToken, estimateTokens;
import 'models.dart';
import 'py_text.dart';
import 'sheet_derivation.dart'
    show pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'srd_rules.dart';

/// The most tokens (as [estimateTokens] counts them) one character's sheet
/// summary may take. Over it, the summary lists fewer items, then fewer
/// spells, then fewer skills, saying how many more there are.
const sheetSummaryTokenBudget = 120;

final _gold = RegExp(r'^(\d+) GP$');
final _slotLevel = RegExp(r'^[1-9]$');

/// [state]'s summary for the prompt, with the spells [sheet] has, such as
/// `AC 12; skills Arcana +5, History +5; spells Fire Bolt, Magic Missile;
/// spell slots left 4 of level 1, 2 of level 2; 10 GP; carries
/// Quarterstaff, Spellbook`. A part the state has no value for is left out;
/// a character with no gold or items is said to have none. At most
/// [sheetSummaryTokenBudget] tokens.
///
/// [rules], when given, lets a sheet with two casting classes name the class
/// whose list each spell is on (#874); without it, or for any other sheet,
/// the spells are listed bare.
String sheetSummary(
  MechanicalState state,
  CharacterSheet sheet, {
  SrdRules? rules,
}) {
  final stats = CheckStats.of(state, sheet: sheet);
  final armorClass = state.armorClass;

  // Key skills: those the sheet marks proficient or the player overrode,
  // with their current totals, highest first.
  final overridden = {
    for (final stat in sheet.overrides.keys)
      if (stat.startsWith('skills.')) skillKey(stat.substring(7)),
  };
  final skillKeys =
      {
        ...stats.skillProficiencies,
        ...overridden,
      }.where((key) => stats.skill(key) != null).toList()..sort((a, b) {
        final byTotal = stats.skill(b)!.compareTo(stats.skill(a)!);
        return byTotal != 0 ? byTotal : a.compareTo(b);
      });
  final skills = [
    for (final key in skillKeys) '${_title(key)} ${_signed(stats.skill(key)!)}',
  ];

  // With two casting classes, a spell on one class's list only is named
  // after that class; one on both lists is left bare (#874).
  final casters = rules == null || !sheet.isMulticlass
      ? const <String>[]
      : [
          for (final c in sheet.classes)
            if (rules.classNamed(c.classKey)?.spellcasting != null) c.classKey,
        ];
  String? caster(String spellKey) {
    if (casters.length < 2) return null;
    final on = rules?.spell(spellKey)?.classes;
    if (on == null) return null;
    final owners = [
      for (final key in casters)
        if (on.contains(key)) key,
    ];
    return owners.length == 1 ? owners.first : null;
  }

  final spells = [
    for (final spell in sheet.spells)
      if (spell.prepared)
        '${_title(spell.spell)}${caster(spell.spell) == null ? '' : ' (${caster(spell.spell)!.replaceAll('-', ' ')})'}',
  ];

  // What is left of each, after what the story spent (#569).
  final slots = <int, int>{
    for (final MapEntry(:key, :value) in state.remainingResources.entries)
      if (key.startsWith(spellSlotResourcePrefix) &&
          _slotLevel.hasMatch(key.substring(spellSlotResourcePrefix.length)))
        int.parse(key.substring(spellSlotResourcePrefix.length)): value,
  };
  final slotLevels = slots.keys.toList()..sort();
  // Pact Magic slots are a pool of their own with two or more classes.
  final pact = <int, int>{
    for (final MapEntry(:key, :value) in state.remainingResources.entries)
      if (key.startsWith(pactSlotResourcePrefix) &&
          _slotLevel.hasMatch(key.substring(pactSlotResourcePrefix.length)))
        int.parse(key.substring(pactSlotResourcePrefix.length)): value,
  };
  final pactLevels = pact.keys.toList()..sort();

  var gold = 0;
  final items = <String>[];
  for (final entry in state.inventory) {
    final coins = _gold.firstMatch(entry.trim());
    if (coins != null) {
      gold += int.parse(coins.group(1)!);
    } else if (entry.trim().isNotEmpty) {
      items.add(entry.trim());
    }
  }

  String list(String label, List<String> shown, int total) {
    final more = total - shown.length;
    return '$label ${shown.join(', ')}${more > 0 ? ' and $more more' : ''}';
  }

  final shownSkills = [...skills];
  final shownSpells = [...spells];
  final shownItems = [...items];
  String text() => [
    if (armorClass != null) 'AC $armorClass',
    if (skills.isNotEmpty) list('skills', shownSkills, skills.length),
    if (spells.isNotEmpty) list('spells', shownSpells, spells.length),
    if (slotLevels.isNotEmpty || pactLevels.isNotEmpty)
      [
        if (slotLevels.isNotEmpty)
          'spell slots left ${[for (final level in slotLevels) '${slots[level]} of level $level'].join(', ')}',
        if (pactLevels.isNotEmpty)
          'pact slots ${[for (final level in pactLevels) '${pact[level]} of level $level'].join(', ')}',
      ].join(slotLevels.isNotEmpty ? '; ' : ''),
    gold > 0 ? '$gold GP' : 'no gold',
    items.isEmpty
        ? 'carries nothing'
        : list('carries', shownItems, items.length),
  ].join('; ');

  // Over the budget: fewer items, then spells, then skills, keeping one
  // of each so the summary still says there are some.
  var summary = text();
  for (final shown in [shownItems, shownSpells, shownSkills]) {
    while (estimateTokens(summary) > sheetSummaryTokenBudget &&
        shown.length > 1) {
      shown.removeLast();
      summary = text();
    }
  }
  // Long item or spell names can still be over it.
  return cutText(summary, sheetSummaryTokenBudget * charsPerToken);
}

/// A sheet key in title case: `sleight-of-hand` is `Sleight of Hand`.
String _title(String key) {
  final words = [
    for (final word in key.split(RegExp(r'[\s_-]+')))
      if (word.isNotEmpty) word,
  ];
  return [
    for (final (i, word) in words.indexed)
      i > 0 && _smallWords.contains(word)
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
  ].join(' ');
}

const _smallWords = {'of', 'the', 'and', 'to'};

String _signed(int value) => value < 0 ? '$value' : '+$value';
