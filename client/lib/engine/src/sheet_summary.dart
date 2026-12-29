/// A compact summary of a fifth edition character's sheet for a turn's
/// prompt (#566): armor class, key skills, prepared spells, spell slots
/// left, money and what the character carries, so the model can tell what
/// a character has and can do.
///
/// It is made from the character's current mechanical state in the
/// campaign (see `campaignMechanicalState`, #515), with the numbers of
/// [CheckStats] (#565), so it changes as the story spends hit points, slots
/// and items. That is why it goes with the per-turn mechanics, never in the
/// prompt's cached fixed text (#532). The spells come from the sheet itself,
/// which the state has no field for.
library;

import 'spell_armor.dart';
import 'encumbrance.dart';
import 'character_sheet.dart';
import 'feats.dart';
import 'check_stats.dart';
import 'context.dart' show charsPerToken, estimateTokens;
import 'inventory.dart' show copperOf, itemsOf, moneyEntries, parseItem;
import 'models.dart';
import 'py_text.dart';
import 'sheet_derivation.dart'
    show pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'srd_rules.dart';
import 'worn_gear.dart';

/// The most tokens (as [estimateTokens] counts them) one character's sheet
/// summary may take. Over it, the summary lists fewer items, then fewer
/// spells, then fewer skills, saying how many more there are.
const sheetSummaryTokenBudget = 120;

/// The most tokens the names of a character's features may take on top of
/// [sheetSummaryTokenBudget] (#1132), so they cut no gear or spells.
const sheetFeatureTokenBudget = 60;

/// Names in the rules data that say nothing of what a character can do.
final _plainFeature = RegExp(
  r'^(ability score improvement|spellcasting|pact magic|epic boon)$|subclass(es)?$',
  caseSensitive: false,
);

final _slotLevel = RegExp(r'^[1-9]$');

/// [state]'s summary for the prompt, with the spells [sheet] has, such as
/// `AC 12; skills Arcana +5, History +5; spells Fire Bolt, Magic Missile;
/// spell slots left 4 of level 1, 2 of level 2; 10 GP; equipped
/// Quarterstaff; carries Spellbook`. A part the state has no value for is left
/// out; a character with no gold or items is said to have none. At most
/// [sheetSummaryTokenBudget] tokens.
///
/// [sheet] is as it is worn now (see `wornSheet`).
///
/// [rules], when given, lets a sheet with two casting classes name the class
/// whose list each spell is on (#874); without it, or for any other sheet,
/// the spells are listed bare. It also adds the names of the character's
/// class, subclass and species features and origin feat (#1132), within
/// [sheetFeatureTokenBudget] more.
String sheetSummary(
  MechanicalState state,
  CharacterSheet sheet, {
  SrdRules? rules,
  bool encumbered = false,
}) {
  final stats = CheckStats.of(state, sheet: sheet);
  final armorClass = switch (state.armorClass) {
    final base? => armorClassWith(state, base),
    null => null,
  };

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
    for (final spell in sheet.knownSpells)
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

  final money = moneyEntries(copperOf(state));
  final worn = equippedIn(sheet);
  final equipped = <String>[];
  final items = <String>[];
  for (final entry in itemsOf(state)) {
    final on = worn.contains(gearKey(parseItem(entry).name));
    (on ? equipped : items).add(entry.trim());
  }

  String list(String label, List<String> shown, int total) {
    final more = total - shown.length;
    return '$label ${shown.join(', ')}${more > 0 ? ' and $more more' : ''}';
  }

  final shownSkills = [...skills];
  final shownSpells = [...spells];
  final shownItems = [...items];
  final shownEquipped = [...equipped];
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
    money.isEmpty ? 'no gold' : money.join(' '),
    if (equipped.isNotEmpty) list('equipped', shownEquipped, equipped.length),
    items.isEmpty
        ? equipped.isEmpty
              ? 'carries nothing'
              : 'carries nothing else'
        : list('carries', shownItems, items.length),
  ].join('; ');

  // Over the budget: fewer items, then spells, then skills, then what is
  // equipped, keeping one of each so the summary still says there are some.
  var summary = text();
  for (final shown in [shownItems, shownSpells, shownSkills, shownEquipped]) {
    while (estimateTokens(summary) > sheetSummaryTokenBudget &&
        shown.length > 1) {
      shown.removeLast();
      summary = text();
    }
  }
  // Long item or spell names can still be over it.
  summary = cutText(summary, sheetSummaryTokenBudget * charsPerToken);
  // Kept whole: what slows the character (#1135).
  if (encumbered && rules != null) {
    for (final note in encumbrance(state, sheet, rules).notes) {
      summary = '$summary; $note';
    }
  }
  final features = _featureText(sheet, rules);
  return features.isEmpty ? summary : '$summary; $features';
}

/// `features Rage, Danger Sense` for [sheet], or '' with no class or no
/// [rules]. Over the budget, the features each class starts with are kept
/// first, then the highest levels, then species traits and the feat.
String _featureText(CharacterSheet sheet, SrdRules? rules) {
  if (rules == null || sheet.classes.isEmpty) return '';
  final found = <({int rank, String name})>[];
  for (final entry in sheet.classes) {
    final cls = rules.classNamed(entry.classKey);
    if (cls == null) continue;
    // A level 1 feature, such as Rage, outranks every later one.
    int rank(int level) => level == 1 ? 100 : level;
    for (var level = 1; level <= entry.level; level++) {
      for (final name in cls.level(level).features) {
        found.add((rank: rank(level), name: name));
      }
    }
    if (entry.subclass != cls.subclass.key) continue;
    for (final feature in cls.subclass.features) {
      if (feature.level <= entry.level) {
        found.add((rank: rank(feature.level), name: feature.name));
      }
    }
  }
  if (found.isEmpty) return '';
  final feat = rules.backgroundNamed(sheet.background)?.feat;
  for (final name in [
    ...?rules.speciesNamed(sheet.species)?.traits,
    ?feat,
    for (final one in sheet.feats) featName(one.feat, rules),
  ]) {
    found.add((rank: 0, name: name));
  }
  // In order of rank, those of one rank as listed.
  final ordered = [for (final (i, one) in found.indexed) (i, one)]
    ..sort((a, b) {
      final byRank = b.$2.rank.compareTo(a.$2.rank);
      return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
    });
  final seen = <String>{};
  final names = [
    for (final (_, one) in ordered)
      if (!_plainFeature.hasMatch(one.name) && seen.add(one.name.toLowerCase()))
        one.name,
  ];
  if (names.isEmpty) return '';
  var shown = names.length;
  String text() =>
      'features ${names.take(shown).join(', ')}'
      '${shown < names.length ? ' and ${names.length - shown} more' : ''}';
  while (shown > 1 && estimateTokens(text()) > sheetFeatureTokenBudget) {
    shown--;
  }
  return text();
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
