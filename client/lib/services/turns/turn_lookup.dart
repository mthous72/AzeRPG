import 'dart:math';

import '../../engine/engine.dart';
import '../engine_state_store.dart';
import '../srd_monsters_loader.dart';
import '../srd_rules_loader.dart';
import '../srd_spell_damage_loader.dart';
import 'current_place.dart';
import 'turn_context.dart';

/// What the dice and the story read of a turn's characters
/// (docs/plans/dice-and-story-lookup.md): every roll, the prompt and the
/// status lines get a character's numbers here, so they cannot differ.
///
/// It reads the stored state each time it is asked, because a turn changes it
/// as it goes. What a turn has changed and not yet stored, such as gear put on
/// by [equip], is in the [MechanicalCharacter]s it gives, and [fightersOf]
/// reads those.
class CharacterLookup {
  CharacterLookup(this.context, this._states, this.env);

  final TurnContext context;
  final EngineStateStore _states;
  final EngineEnv env;

  /// The mechanical state of [characterId], its campaign state (see
  /// `campaignMechanicalState`, #515): the campaign card's
  /// `mechanical` (a card's state that cannot be read counts as none), with
  /// the hit points, conditions, audit, inventory and resources the
  /// campaign's turns left, if any; with neither, an empty state.
  ///
  /// So an edit of the campaign's card (a new maximum, level, armor class or
  /// ability score) reaches the next turn, and what the story did to the
  /// character is kept.
  Future<MechanicalState> stateOf(String characterId) async {
    final stored = await _states.mechanicalState(context.id, characterId);
    MechanicalState? card;
    final mechanical = context.card(characterId)?['mechanical'];
    if (mechanical is Map) {
      try {
        card = withBardicInspiration(
          MechanicalState.validate(mechanical, env),
          characterSheetOf(context.card(characterId)),
        );
      } on EngineValueError {
        // An unreadable card has no state to start from.
      }
    }
    return _withWornArmor(
      characterId,
      campaignMechanicalState(card: card, story: stored, env: env),
    );
  }

  /// [state] with the armor class of what [characterId] wears in it.
  Future<MechanicalState> _withWornArmor(
    String characterId,
    MechanicalState state,
  ) async {
    if (state.gearWorn.isEmpty && state.attuned.isEmpty) return state;
    final card = context.card(characterId);
    final sheet = characterSheetOf(card);
    final mechanical = card?['mechanical'];
    final armorClass = mechanical is Map ? mechanical['armor_class'] : null;
    if (sheet == null || armorClass is! int) return state;
    // From the card's number each time, so the change is never added twice.
    final rules = await srdRules();
    if (rules == null) return state;
    final worn = wornSheet(sheet, state, rules: rules);
    final change =
        armorClassChange(sheet, worn, rules) +
        itemArmorBonus(state, worn, rules);
    final armored = deriveSheet(worn, rules).armorClassSource == 'armor';
    return (armored ? withoutMageArmor(state) : state).copyWith({
      'armor_class': max(0, armorClass + change),
    });
  }

  /// [characterId]'s sheet with what they wear and hold in [state], or null
  /// without one: the one a turn's rolls and prompt read.
  Future<CharacterSheet?> sheetOf(
    String characterId,
    MechanicalState state,
  ) async {
    final sheet = characterSheetOf(context.card(characterId));
    if (sheet == null || state.gearWorn.isEmpty) return sheet;
    return wornSheet(sheet, state, rules: await srdRules());
  }

  /// [characterId]'s numbers for checks (#565): their current mechanical
  /// state (see [stateOf]), so the current card's scores, proficiency bonus and skill and saving throw totals,
  /// with the proficiencies its fifth edition sheet marks, if it has one.
  ///
  /// The one source of these numbers for a turn's check, and for what the
  /// turn's prompt says the character can do (#566).
  Future<CheckStats> statsOf(String? characterId) async {
    // A game master story has no player character to check (#779).
    if (characterId == null) return CheckStats.none;
    final state = await stateOf(characterId);
    final sheet = await sheetOf(characterId, state);
    return CheckStats.of(state, sheet: sheet);
  }

  /// [character]'s mechanical state (see [stateOf]), with the identity its card's fifth edition sheet gives, if any (#406),
  /// and a summary of that sheet from the same current state (#566): the
  /// numbers [statsOf] gives, with its spells, slots and items.
  Future<MechanicalCharacter> characterOf(Character character) async {
    final state = await stateOf(character.id);
    return _characterWith(id: character.id, name: character.name, state: state);
  }

  /// The character [id] as [state] has them, with their Sheet line.
  Future<MechanicalCharacter> _characterWith({
    required String id,
    required String name,
    required MechanicalState state,
  }) async {
    final sheet = await sheetOf(id, state);
    // Only a multiclass sheet needs the rules, to name the class that casts
    // each spell (#874); a one-class sheet reads as before.
    SrdRules? rules;
    if (sheet != null && sheet.classes.isNotEmpty) {
      try {
        rules = await SrdRulesLoader.shared.load();
      } on Object {
        rules = null;
      }
    }
    return MechanicalCharacter(
      characterId: id,
      name: name,
      state: state,
      identity: sheet == null ? null : sheetIdentity(sheet),
      sheet: sheet == null
          ? null
          : sheetSummary(
              state,
              sheet,
              rules: rules,
              encumbered: context.engineRules.encumbrance,
            ),
      equipped: equippedIn(sheet),
      // Pact Magic slots return on a short rest (#569, #872).
      shortRestResources: shortRestResourcesOf(
        sheet?.classKey,
        state,
        multiclass: sheet?.isMulticlass ?? false,
        bardLevel: bardLevelOf(sheet),
      ),
    );
  }

  /// The characters a turn's mechanical changes may name, by
  /// `MechanicalTarget` or name, as [deathSaves] left them, and the keys of
  /// those that rolled one. Null when a character cannot be read.
  Future<({Map<String, MechanicalCharacter> characters, Set<String> saved})?>
  people(List<DeathSaveRoll> deathSaves) async {
    final user = context.user;
    final npc = context.npc;
    final gameMaster = context.campaign.isGameMaster;
    // A campaign with no primary NPC (#432) has no "npc" target; one whose
    // named NPC is gone, or cannot be read, changes nothing.
    if ((user == null && !gameMaster) ||
        (context.campaign.primaryNpcId != null && npc == null)) {
      return null;
    }
    final Map<String, MechanicalCharacter> characters;
    final saved = <String>{};
    if (gameMaster) {
      Future<MechanicalCharacter> read(Character character) async {
        final loaded = await characterOf(character);
        final roll = deathSaves
            .where((roll) => roll.characterId == character.id)
            .firstOrNull;
        if (roll == null) return loaded;
        saved.add(character.name);
        return loaded.withState(roll.state);
      }

      characters = {
        if (npc != null) npc.name: await read(npc),
        for (final other in context.cast)
          other.character.name: await read(other.character),
      };
    } else {
      final player = await characterOf(user!);
      final roll = deathSaves
          .where((roll) => roll.characterId == null)
          .firstOrNull;
      if (roll != null) saved.add(MechanicalTarget.player);
      characters = {
        MechanicalTarget.player: roll == null
            ? player
            : player.withState(roll.state),
        if (npc != null) MechanicalTarget.npc: await characterOf(npc),
        for (final other in context.cast)
          other.character.name: await characterOf(other.character),
      };
    }
    return (characters: characters, saved: saved);
  }

  /// What the engine rolls each of [characters]' attacks and healing with.
  Future<Map<String, FighterSheet>> fightersOf(
    Map<String, MechanicalCharacter> characters,
  ) async {
    final fighters = <String, FighterSheet>{};
    for (final MapEntry(:key, :value) in characters.entries) {
      if (value.creature) continue;
      final sheet = await sheetOf(value.characterId, value.state);
      fighters[key] = FighterSheet(
        sheet: sheet,
        stats: CheckStats.of(value.state, sheet: sheet),
      );
    }
    return fighters;
  }

  /// [characters] with what [plan] has them put on or take off, those it
  /// changed, and a line for each change. An item nobody carries, or one that is
  /// as the plan says already, changes nothing.
  Future<
    ({
      Map<String, MechanicalCharacter> characters,
      Set<String> changed,
      List<String> lines,
    })
  >
  equip(
    Map<String, MechanicalCharacter> characters,
    FightPlan? plan, {
    bool fighting = false,
  }) async {
    final after = {...characters};
    final changed = <String>{};
    final lines = <String>[];
    for (final (:name, :item, :on) in plan?.gear ?? const <PlannedGear>[]) {
      final wanted = name.toLowerCase();
      final found = after.entries
          .where(
            (entry) =>
                entry.key.toLowerCase() == wanted ||
                entry.value.name.trim().toLowerCase() == wanted,
          )
          .firstOrNull;
      if (found == null || found.value.sheet == null) continue;
      final before = found.value;
      final String carried;
      try {
        carried = carriedName(before.state, item);
      } on InventoryRejection {
        continue;
      }
      if (before.wears(carried) == on) continue;
      after[found.key] = before.withState(
        withGear(before.state, carried, worn: on),
      );
      changed.add(found.key);
      lines.add(gearLine(before.name, carried, on: on));
    }
    for (final (:name, :item, :on)
        in plan?.attune ?? const <PlannedAttunement>[]) {
      final wanted = name.toLowerCase();
      final found = after.entries
          .where(
            (entry) =>
                entry.key.toLowerCase() == wanted ||
                entry.value.name.trim().toLowerCase() == wanted,
          )
          .firstOrNull;
      if (found == null || found.value.sheet == null) continue;
      final before = found.value;
      final sheet = await sheetOf(before.characterId, before.state);
      final done = attune(
        before,
        item,
        on: on,
        classes: {for (final one in sheet?.classes ?? const []) one.classKey},
        fighting: fighting,
      );
      if (done.line case final line?) lines.add(line);
      if (done.state case final state?) {
        after[found.key] = before.withState(state);
        changed.add(found.key);
      }
    }
    for (final key in changed) {
      final one = after[key]!;
      after[key] = await _characterWith(
        id: one.characterId,
        name: one.name,
        state: await _withWornArmor(one.characterId, one.state),
      );
    }
    return (characters: after, changed: changed, lines: lines);
  }

  /// What [plan]'s uses of Bardic Inspiration do to [characters] (#1086). The
  /// same for the same turn, so the check and the round agree on it.
  InspirationResult inspire(
    Map<String, MechanicalCharacter> characters,
    FightPlan? plan,
  ) => giveInspiration(
    plan?.inspire ?? const [],
    characters,
    bardLevels: bardLevels(characters),
  );

  /// The spells on the sheets of those of [characters] who have one.
  Future<Map<String, List<String>>> spellsOf(
    Map<String, MechanicalCharacter> characters,
  ) async => {
    for (final MapEntry(:key, :value) in characters.entries)
      if (!value.creature)
        if (await sheetOf(value.characterId, value.state) case final sheet?)
          key: [
            for (final one in sheet.castableSpells) one.spell,
            // Favored Enemy: a ranger always has it prepared.
            if (sheet.classes.any((one) => one.classKey == 'ranger'))
              "hunter's-mark",
          ],
  };

  /// What the saves of [characters] and [foes] against a spell are rolled with
  /// (#1134).
  Future<SpellSaves> spellSaves(
    Map<String, MechanicalCharacter> characters,
    List<Foe> foes,
  ) async {
    final fighters = await fightersOf(characters);
    final rules = await srdRules();
    final foeSaves = {for (final foe in foes) foe.name: foe.saves};
    final monsters = {
      if (foes.isNotEmpty)
        for (final one in await srdMonsters()) one.name: one.type,
    };
    final kinds = {for (final foe in foes) foe.name: ?monsters[foe.like]};
    return SpellSaves(
      dc: (caster, spell) => switch (fighters[caster]) {
        // A sheet has Blindness/Deafness without the stroke.
        final fighter? => spellSaveDc(
          fighter,
          spell.replaceAll('/', ''),
          rules,
        ),
        null => null,
      },
      bonus: (target, ability) =>
          saveBonus(target, ability, fighters, foeSaves),
      kind: (target) => kinds[target],
      mageArmor: (target) => switch (fighters[target]?.sheet) {
        final sheet? when rules != null => mageArmorBonus(
          deriveSheet(sheet, rules),
        ),
        _ => null,
      },
      sleepless: (target) =>
          sleeplessSpecies.contains(fighters[target]?.sheet?.species) ||
          neverSleeps.contains(
            foes.where((foe) => foe.name == target).firstOrNull?.like,
          ),
      rules: context.engineRules,
    );
  }

  /// What [plan] has [characters] cast that needs concentration (#1134), with
  /// the Sheet lines of those it changed.
  Future<ConcentrationResult> cast(
    Map<String, MechanicalCharacter> characters,
    FightPlan? plan, {
    required String turnId,
    required int clock,
    String? stopped,
    List<Foe> foes = const [],
    String action = '',
    EngineEnv env = const EngineEnv(),
  }) async {
    if (plan == null || plan.casts.isEmpty && plan.attacks.isEmpty) {
      return ConcentrationResult(characters);
    }
    final done = castSpells(
      plan.casts,
      characters,
      known: await spellsOf(characters),
      attacks: plan.attacks,
      turnId: turnId,
      clock: clock,
      stopped: stopped,
      saves: await spellSaves(characters, foes),
      action: action,
      env: env,
    );
    for (final key in done.changed) {
      final one = done.characters[key]!;
      if (one.creature) continue;
      done.characters[key] = await _characterWith(
        id: one.characterId,
        name: one.name,
        state: one.state,
      );
    }
    return done;
  }

  /// The bard levels of those of [characters] who have any.
  Map<String, int> bardLevels(Map<String, MechanicalCharacter> characters) => {
    for (final MapEntry(:key, :value) in characters.entries)
      if (bardLevelOf(characterSheetOf(context.card(value.characterId)))
          case final level when level > 0)
        key: level,
  };

  /// The player character's level, or null with none.
  Future<int?> playerLevel() async => switch (context.user) {
    final user? => (await orNull(() => stateOf(user.id)))?.level,
    null => null,
  };

  /// What [target], one of [fighters] or a foe with [foeSaves], adds to a save
  /// of [ability].
  static int saveBonus(
    String target,
    String ability,
    Map<String, FighterSheet> fighters,
    Map<String, List<int>> foeSaves,
  ) {
    if (foeSaves[target] case final saves?) {
      return saves.elementAtOrNull(checkAbilities.indexOf(ability)) ?? 0;
    }
    final stats = fighters[target]?.stats;
    return stats?.save(ability) ?? stats?.modifier(ability) ?? 0;
  }

  /// The SRD rules, or null when they cannot be read: an attack is then
  /// unarmed, and the turn goes on.
  Future<SrdRules?> srdRules() async {
    try {
      return await SrdRulesLoader.shared.load();
    } catch (_) {
      return null;
    }
  }

  /// The listed creatures, or none when they cannot be read: the narration
  /// then chooses, and a foe gets ordinary numbers.
  Future<List<SrdMonster>> srdMonsters() async {
    try {
      return await SrdMonstersLoader.shared.load();
    } catch (_) {
      return const [];
    }
  }

  /// The damage of spells, or none when it cannot be read.
  Future<List<SpellDamage>> srdSpells() async {
    try {
      return await SrdSpellDamageLoader.shared.load();
    } catch (_) {
      return const [];
    }
  }
}

/// What the turns before this one left standing, for the rolls and the story:
/// the fight, the traps, locks and secrets where the characters are, and where
/// people and things are.
class StoryLookup {
  StoryLookup(this.turns);

  final List<Map<String, dynamic>> turns;

  late final Fight? fight = savedFight(turns);
  late final String? placeId = latestPlaceId(turns);
  late final List<Hazard> hazards = savedHazards(turns, placeKey: placeKey);
  late final List<PlaceFeature> features = savedFeatures(
    turns,
    placeKey: placeKey,
  );
  late final List<Standing> standing = savedStanding(turns, placeKey: placeKey);

  /// What checks were rolled against, with the difficulty each keeps.
  late final List<Obstacle> obstacles = savedObstacles(turns);

  /// The foes still up.
  List<Foe> get foes => fight?.standing ?? const [];

  /// The traps here.
  List<Hazard> get hazardsHere => hazardsAt(hazards, placeId);

  /// The locks and secrets here, with the locks whose box was moved here (see
  /// `featuresNow`). [standing] are the records as they are now, when this
  /// turn has changed them.
  List<PlaceFeature> featuresNear(
    LocationMap? places, {
    String? player,
    List<Standing>? standing,
    List<PlaceFeature>? features,
    String said = '',
  }) => featuresNow(
    features ?? this.features,
    placeId: placeId,
    standing: standing ?? this.standing,
    places: placeNames(places),
    player: player,
    said: said,
  );

  /// What the player has not been told of the traps and secrets: a check
  /// decision is told of those, and a record is not to repeat it (ADR-006).
  List<String> get hidden => [
    for (final one in hazards)
      if (one.state == HazardState.armed) one.name,
    for (final one in features)
      if (one.kind == FeatureKind.secret && !one.done) ...[one.name, one.opens],
  ];
}

/// The names of each of [places], by its ID.
Map<String, List<String>> placeNames(LocationMap? places) => {
  for (final place in places?.locations ?? const <Location>[])
    place.id: [place.name, ...place.aliases],
};

/// Runs [read], or gives null when the stored data it reads is in a form
/// the engine cannot read: the parts of a turn that are extra go on
/// without it.
Future<T?> orNull<T>(Future<T?> Function() read) async {
  try {
    return await read();
  } on EngineValueError {
    return null;
  } on TypeError {
    return null;
  }
}
