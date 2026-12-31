/// What the play screen's Characters view shows for one character (#514):
/// titled sections of display lines, made from a [PlayCharacter]. Pure Dart,
/// so it is tested without widgets.
library;

import '../../engine/engine.dart'
    show
        HeldBonus,
        MechanicalState,
        SrdRules,
        abilityKeys,
        abilityModifier,
        bardLevelOf,
        bardicInspirationDie,
        armorClassWith,
        bardicInspirationResource,
        experienceForLevel,
        experienceOf,
        copperOf,
        moneyText,
        hitDiceResourcePrefix,
        carriedWeight,
        carryingCapacity,
        encumbrance,
        itemArmorBonus,
        itemEntry,
        itemsOf,
        pactSlotResourcePrefix,
        parseItem,
        spellSlotResourcePrefix,
        unspentChoices,
        wornSheet;
import '../json_coerce.dart';
import 'campaign_characters_service.dart';

/// One titled part of a sheet.
class PlaySheetSection {
  const PlaySheetSection(this.id, this.heading, this.lines);

  /// Stable id for keys and tests: vitals, conditions, abilities, saves,
  /// skills, spells, features, equipment, proficiencies, resources, about.
  final String id;
  final String heading;
  final List<String> lines;
}

/// A character's sheet as the Characters view shows it.
class PlaySheet {
  const PlaySheet({
    required this.roleLabel,
    this.identity,
    this.note,
    required this.sections,
  });

  /// Your character, Main NPC or NPC.
  final String roleLabel;

  /// Such as "Level 3 Elf Wizard (Evoker)", or null when unknown.
  final String? identity;

  /// Why numbers are missing, or the narrative note; null for none.
  final String? note;

  /// Empty sections are left out.
  final List<PlaySheetSection> sections;

  /// The section [id], or null.
  PlaySheetSection? section(String id) {
    for (final section in sections) {
      if (section.id == id) return section;
    }
    return null;
  }
}

/// Shown in a narrative campaign.
const narrativeSheetNote =
    'This campaign is played without game mechanics, '
    'so hit points and conditions are not tracked.';

/// [character]'s sheet for the Characters view. HP and conditions come from
/// the story; a [narrative] sheet shows only the HP maximum and no
/// conditions (#544). Every other number comes from the sheet's derived
/// stats, or, without them, from the story or card state.
PlaySheet playSheetOf(
  PlayCharacter character, {
  SrdRules? rules,
  bool narrative = false,
  bool experience = false,
  bool encumbered = false,
}) {
  final sheet = character.sheet;
  final stats = character.stats;
  final story = narrative ? null : character.story;
  // What the card or story says, for what the sheet does not give.
  final state = character.story ?? character.cardState;

  // Identity.
  String? identity;
  if (sheet != null) {
    final cls = rules?.classNamed(sheet.classKey);
    final species =
        rules?.speciesNamed(sheet.species)?.name ?? _words(sheet.species);
    final subclass = sheet.subclass;
    final subclassName = subclass == null || subclass.isEmpty
        ? ''
        : ' (${cls?.subclass.key == subclass ? cls!.subclass.name : _words(subclass)})';
    identity =
        'Level ${sheet.level} $species '
        '${cls?.name ?? _words(sheet.classKey)}$subclassName';
  } else if (state?.level case final level?) {
    identity = 'Level $level';
  }

  // Vitals.
  final vitals = <String>[];
  if (narrative) {
    // Current HP is not tracked, so only the build's maximum shows (#544).
    final maximum =
        character.stats?.hitPointsMaximum ??
        character.cardState?.hitPointsMaximum;
    if (maximum != null) vitals.add('Hit point maximum: $maximum');
  } else {
    final hp = hitPointsOf(character);
    if (hp != null) {
      final temporary = character.story?.temporaryHitPoints ?? 0;
      vitals.add('Hit points: ${hitPointsText(hp, temporary: temporary)}');
    }
    if (deathSavesOf(character) case final saves?) vitals.add(saves);
  }
  // The player character's XP and the next level's threshold (#801).
  if (experience &&
      !narrative &&
      sheet != null &&
      character.role == PlayCharacterRole.player) {
    final counted = story ?? character.cardState;
    final xp = counted == null
        ? experienceForLevel(sheet.level)
        : experienceOf(counted.copyWith({'level': sheet.level}));
    vitals.add(
      sheet.level >= 20
          ? 'Experience: $xp XP'
          : 'Experience: $xp of ${experienceForLevel(sheet.level + 1)} XP',
    );
  }
  // What attuned items add is not in the sheet's numbers (#1135).
  final armorClass = stats == null
      ? state?.armorClass
      : stats.armorClass +
            (story == null || sheet == null
                ? 0
                : itemArmorBonus(
                    story,
                    wornSheet(sheet, story, rules: rules),
                    rules,
                  ));
  if (armorClass != null) {
    // Shield of Faith and its like raise it while they last (#1134).
    final spelled = state == null
        ? armorClass
        : armorClassWith(state, armorClass);
    vitals.add('Armor class $spelled');
  }
  // Encumbrance, where the campaign plays with it (#1135).
  final load = !encumbered || story == null || sheet == null || rules == null
      ? null
      : encumbrance(story, wornSheet(sheet, story, rules: rules), rules);
  var speed = stats?.speed ?? state?.speed;
  if (speed != null && load != null) {
    speed = load.speed ?? (speed - load.slower).clamp(0, speed);
  }
  if (speed != null) vitals.add('Speed: $speed ft.');
  if (load != null) {
    if (carryingCapacity(story!, sheet!, rules!) case final most?) {
      vitals.add(
        'Carried: ${carriedWeight(story, rules).round()} of $most lb.',
      );
    }
    vitals.addAll(load.notes);
  }
  final proficiency = stats?.proficiencyBonus ?? state?.proficiencyBonus;
  if (proficiency != null) {
    vitals.add('Proficiency bonus ${_signed(proficiency)}');
  }
  final initiative =
      stats?.initiative ??
      switch (state?.abilityScores) {
        final scores? => abilityModifier(scores.dexterity),
        null => null,
      };
  if (initiative != null) vitals.add('Initiative ${_signed(initiative)}');
  final hitDice = stats?.hitDice ?? state?.hitDice;
  if (hitDice != null && hitDice.isNotEmpty) {
    // With what is left once the story has spent some (#569).
    final sizes = state?.hitDiceBySize ?? const <int, int>{};
    final remaining = state?.hitDiceRemainingBySize ?? const <int, int>{};
    final spent =
        state != null &&
        (sizes.length > 1
            ? remaining.entries.any((e) => e.value < sizes[e.key]!)
            : state.hitDiceSpent > 0);
    final left = !spent
        ? null
        : sizes.length > 1
        ? [for (final e in remaining.entries) '${e.value}d${e.key}'].join(' + ')
        : '${state.hitDiceRemaining}';
    vitals.add('Hit dice $hitDice${left == null ? '' : ', $left left'}');
  }

  // Conditions: the story's, or a text card's own.
  final conditions = narrative ? const <String>[] : conditionsOf(character);

  // Ability scores.
  final scores = stats?.abilityScores.json ?? state?.abilityScores?.json;
  final abilities = [
    if (scores != null)
      for (final ability in abilityKeys)
        if (scores[ability] case final int score)
          '${_words(ability)} $score (${_signed(abilityModifier(score))})',
  ];

  // Saving throws.
  final saves = <String>[];
  if (stats != null) {
    final proficient = sheet!.savingThrowProficiencies.toSet();
    for (final ability in abilityKeys) {
      final bonus = stats.savingThrows[ability];
      if (bonus == null) continue;
      saves.add(
        '${_words(ability)} ${_signed(bonus)}'
        '${proficient.contains(ability) ? ' (proficient)' : ''}',
      );
    }
  } else if (state != null) {
    for (final MapEntry(:key, :value) in state.savingThrows.entries) {
      saves.add('${_words(key)} ${_signed(value)}');
    }
  }

  // Skills.
  final skills = <String>[];
  if (stats != null) {
    final proficient = sheet!.allSkills.toSet();
    final ordered = rules == null
        ? [for (final key in stats.skills.keys) (key, _words(key))]
        : [for (final skill in rules.skills) (skill.key, skill.name)];
    for (final (key, name) in ordered) {
      final bonus = stats.skills[key];
      if (bonus == null) continue;
      skills.add(
        '$name ${_signed(bonus)}'
        '${proficient.contains(key) ? ' (proficient)' : ''}',
      );
    }
  } else if (state != null) {
    for (final MapEntry(:key, :value) in state.skills.entries) {
      skills.add('${_words(key)} ${_signed(value)}');
    }
  }

  // Spellcasting.
  final spells = <String>[];
  if (stats?.spellSaveDc case final dc?) spells.add('Spell save DC $dc');
  if (stats?.spellAttackBonus case final bonus?) {
    spells.add('Spell attack ${_signed(bonus)}');
  }
  if (stats != null) {
    final slots = spellSlotsOf(character);
    if (slots.isNotEmpty) spells.add('Slots: ${slots.join(', ')}');
  }
  if (sheet != null && sheet.knownSpells.isNotEmpty) {
    final byLevel = <int, List<String>>{};
    final unknown = <String>[];
    for (final chosen in sheet.knownSpells) {
      final known = rules?.spell(chosen.spell);
      final name = known?.name ?? _words(chosen.spell);
      if (known == null) {
        unknown.add(chosen.prepared ? name : '$name (not prepared)');
      } else if (known.level == 0) {
        (byLevel[0] ??= []).add(name);
      } else {
        (byLevel[known.level] ??= []).add(
          chosen.prepared ? name : '$name (not prepared)',
        );
      }
    }
    for (final level in byLevel.keys.toList()..sort()) {
      final names = byLevel[level]!.join(', ');
      spells.add(level == 0 ? 'Cantrips: $names' : 'Level $level: $names');
    }
    if (unknown.isNotEmpty) spells.add('Spells: ${unknown.join(', ')}');
  }

  // Features.
  final features = [
    if (stats != null) ...[
      for (final feature in stats.levelFeatures)
        'Level ${feature.level}: ${feature.name}',
      ...stats.features,
    ],
    // What the sheet has still to choose (#1136).
    if (sheet != null && rules != null)
      for (final choice in unspentChoices(sheet, rules))
        'Still to choose: $choice',
  ];

  // Equipment. Once the story has picked up, used or lost items or gold
  // (#570), what the sheet lists is shown as the story left it.
  final equipment = <String>[];
  final carried =
      story != null &&
          stats != null &&
          !_sameEntries(story.inventory, stats.inventory)
      ? _carriedByName(story)
      : null;
  if (sheet != null) {
    final items = wornSheet(sheet, story, rules: rules).equipment;
    for (final item in [
      ...items.where((i) => i.equipped),
      ...items.where((i) => !i.equipped),
    ]) {
      var quantity = item.quantity;
      if (carried != null) {
        final held = carried.remove(_plainName(item.name));
        if (held == null) continue;
        quantity = held.quantity;
      }
      final weapon = item.item == null ? null : rules?.item(item.item!)?.weapon;
      final buffer = StringBuffer(item.name);
      if (quantity > 1) buffer.write(' (x$quantity)');
      if (item.equipped) buffer.write(' (equipped)');
      if (weapon != null) {
        buffer.write(' — ${weapon.damage} ${weapon.damageType}');
        if (weapon.properties.isNotEmpty) {
          buffer.write('; ${weapon.properties.join(', ')}');
        }
      }
      equipment.add(buffer.toString());
    }
    if (carried != null) {
      // What the story gave the character, after what the sheet lists.
      for (final held in carried.values) {
        equipment.add(itemEntry(held.name, held.quantity));
      }
    }
    final money = moneyText(carried != null ? copperOf(story!) : sheet.purse);
    if (money.isNotEmpty) equipment.add(money);
  } else if (state != null) {
    equipment.addAll(itemsOf(state));
    final money = moneyText(copperOf(state));
    if (money.isNotEmpty) equipment.add(money);
  }

  // Proficiencies.
  final proficiencies = <String>[];
  if (stats != null) {
    if (stats.proficiencies.isNotEmpty) {
      proficiencies.add(stats.proficiencies.join('; '));
    }
  } else if (state != null) {
    if (state.proficiencies.isNotEmpty) {
      proficiencies.add(state.proficiencies.join('; '));
    }
    if (state.languages.isNotEmpty) {
      proficiencies.add('Languages: ${state.languages.join(', ')}');
    }
  }

  // Other resources; the spell slots are under Spellcasting with a sheet.
  final resources = [
    for (final MapEntry(:key, :value) in (state?.resources ?? const {}).entries)
      if (!key.startsWith(hitDiceResourcePrefix) &&
          (sheet == null || !key.startsWith(spellSlotResourcePrefix)))
        '${_words(key)}: ${_left(state, key, value)}'
            '${key == bardicInspirationResource && bardLevelOf(sheet) > 0 ? ' (d${bardicInspirationDie(bardLevelOf(sheet))})' : ''}',
    // Dice others have given them (#1086).
    if (!narrative) ...heldBonusesOf(character),
    if (!narrative) ...concentrationOf(character),
    if (!narrative && (state?.revivalPenalty ?? 0) > 0)
      'Raise Dead: -${state!.revivalPenalty} to d20 rolls',
  ];

  // The card's text.
  final card = character.card;
  final personality = jsonStrings(card['personality']);
  final goals = jsonStrings(card['goals']);
  final about = [
    if (jsonText(card['description']) case final text when text.isNotEmpty)
      text,
    if (personality.isNotEmpty) 'Personality: ${personality.join('; ')}',
    if (goals.isNotEmpty) 'Goals: ${goals.join('; ')}',
  ];

  final aboutSection = PlaySheetSection('about', 'About', about);
  final sections = [
    if (sheet == null) aboutSection,
    PlaySheetSection('vitals', 'Vitals', vitals),
    PlaySheetSection(
      'conditions',
      'Conditions',
      conditions.isEmpty ? const [] : [conditions.join(', ')],
    ),
    PlaySheetSection('abilities', 'Ability scores', abilities),
    PlaySheetSection('saves', 'Saving throws', saves),
    PlaySheetSection('skills', 'Skills', skills),
    PlaySheetSection('spells', 'Spellcasting', spells),
    PlaySheetSection('features', 'Features', features),
    PlaySheetSection('equipment', 'Equipment', equipment),
    PlaySheetSection('proficiencies', 'Proficiencies', proficiencies),
    PlaySheetSection('resources', 'Resources', resources),
    if (sheet != null) aboutSection,
  ].where((section) => section.lines.isNotEmpty).toList();

  final notes = [?character.sheetNote, if (narrative) narrativeSheetNote];
  return PlaySheet(
    roleLabel: switch (character.role) {
      PlayCharacterRole.player => 'Your character',
      PlayCharacterRole.primaryNpc => 'Main NPC',
      PlayCharacterRole.npc => 'NPC',
    },
    identity: identity,
    note: notes.isEmpty ? null : notes.join('\n'),
    sections: sections,
  );
}

/// [character]'s hit points now and at most: the story's when it tracks
/// them, else the sheet's maximum, else the card's; null when nothing says.
///
/// This and the functions after it are what the Characters view and the
/// battle panel (#1089) both show, so the two always agree.
({int current, int? maximum})? hitPointsOf(PlayCharacter character) {
  final story = character.story;
  final stats = character.stats;
  final card = character.cardState;
  if (story?.hitPointsCurrent case final current?) {
    return (
      current: current,
      maximum:
          story!.hitPointsMaximum ??
          stats?.hitPointsMaximum ??
          card?.hitPointsMaximum,
    );
  }
  if (stats != null) {
    return (current: stats.hitPointsMaximum, maximum: stats.hitPointsMaximum);
  }
  final maximum = card?.hitPointsMaximum;
  final current = card?.hitPointsCurrent ?? maximum;
  return current == null ? null : (current: current, maximum: maximum);
}

/// [hitPoints] as `7/11`, or `7` with no maximum known.
String hitPointsText(
  ({int current, int? maximum}) hitPoints, {
  int temporary = 0,
}) =>
    '${hitPoints.current}'
    '${hitPoints.maximum == null ? '' : '/${hitPoints.maximum}'}'
    '${temporary > 0 ? ' +$temporary temporary' : ''}';

/// The death saves of a dying [character] (#568), or null. Stable and dead
/// show as conditions.
String? deathSavesOf(PlayCharacter character) => switch ((
  character.story?.deathSaveSuccesses,
  character.story?.deathSaveFailures,
)) {
  (final int successes, final int failures) =>
    'Death saves: $successes '
        '${successes == 1 ? 'success' : 'successes'}, $failures '
        '${failures == 1 ? 'failure' : 'failures'}',
  _ => null,
};

/// [character]'s conditions: the story's, or a text card's own.
List<String> conditionsOf(PlayCharacter character) =>
    (character.story ?? (character.sheet == null ? character.cardState : null))
        ?.conditions ??
    const [];

/// [character]'s spell slots by level, each with what is left, such as
/// `1st 3 of 4`; empty for a character without any.
List<String> spellSlotsOf(PlayCharacter character) =>
    _slotsOf(character, spellSlotResourcePrefix, character.stats?.spellSlots);

/// As [spellSlotsOf], for the Pact Magic slots a warlock of two or more
/// classes keeps apart.
List<String> pactSlotsOf(PlayCharacter character) =>
    _slotsOf(character, pactSlotResourcePrefix, character.stats?.pactSlots);

List<String> _slotsOf(
  PlayCharacter character,
  String prefix,
  List<int>? maximums,
) {
  final state = character.story ?? character.cardState;
  return [
    for (var level = 1; level <= 9; level++)
      if (maximums == null
              ? state?.resources['$prefix$level'] ?? 0
              : level <= maximums.length
              ? maximums[level - 1]
              : 0
          case final count when count > 0)
        '${_ordinal(level)} ${_left(state, '$prefix$level', count)}',
  ];
}

/// The spell [character] concentrates on (#1134), as a list of one or none.
List<String> concentrationOf(PlayCharacter character) => [
  if (character.story?.concentration case final held?)
    'Concentrating on ${held.spell}',
];

/// The dice others have given [character] to use (#1086).
List<String> heldBonusesOf(PlayCharacter character) => [
  for (final bonus in character.story?.heldBonuses ?? const <HeldBonus>[])
    'Holds a d${bonus.die} of ${bonus.source} from ${bonus.from}',
];

String _signed(int value) => value >= 0 ? '+$value' : '$value';

/// `sleight-of-hand` or `spell_slots_1` as "Sleight Of Hand", with the
/// first letter of each word capitalised.
String _words(String key) => key
    .split(RegExp(r'[-_\s]+'))
    .where((word) => word.isNotEmpty)
    .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
    .join(' ');

String _ordinal(int n) => switch (n) {
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '${n}th',
};

/// [maximum] of [key], or what is left of it once the story has spent
/// some (#569), such as "3 of 4".
String _left(MechanicalState? state, String key, int maximum) {
  final spent = state?.resourcesSpent[key] ?? 0;
  if (spent == 0) return '$maximum';
  final left = maximum - spent < 0 ? 0 : maximum - spent;
  return '$left of $maximum';
}

/// Whether [a] and [b] are the same inventory entries, ignoring case and
/// surrounding space.
bool _sameEntries(List<String> a, List<String> b) =>
    a.length == b.length &&
    [for (var i = 0; i < a.length; i++) a[i].trim() == b[i].trim()]
        .every((same) => same);

String _plainName(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// The items [state] carries (not its gold), by plain name, in order.
Map<String, ({String name, int quantity})> _carriedByName(
  MechanicalState state,
) => {
  for (final entry in itemsOf(state))
    _plainName(parseItem(entry).name): parseItem(entry),
};
