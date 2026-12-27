# Issue #1081: fights with creatures the engine keeps

## Outcome
In every D&D 5e campaign, whether or not Encounters is on, the engine keeps who the characters are fighting: each foe
has its own hit points, armor class, attack and conditions. The engine rolls every
attack and all damage, the characters' and the foes', before the narration, and knows when a fight
starts and ends. The battle panel (#1089) can read it.

## What is kept, and where
- **On the turn, as a `fight` outcome**, like the scene's danger. Every turn of a fight keeps all its
  foes as it left them, the fallen included, and the next turn reads only the last turn. Undo, restore,
  branches and exports therefore need nothing new, and there is no schema change. A row per creature
  in the engine state would have needed its own Undo and bundle handling.
- **A foe:** its name in the fight (`Wolf 2`), the listed creature its numbers come from, armor class,
  hit points, attack and conditions, and whether it left. Hit points are the list's average, not rolled.
- **Numbers for foes the story makes up** (`Drow scout`, like `Scout`) come from the listed creature
  the model names, or one with the name as a word. With none, they are the middle armor class and hit
  points of the creatures that are an ordinary fight at the character's level.

## When a fight starts
- The engine brings a listed creature (rolled or asked for with Trigger encounter): it starts at once.
- The model adds a `fight` proposal with `"change": "started"`. Characters of the campaign cannot be
  foes: they have hit points already.
- More may join, up to 12 standing. While a fight is on, no other encounter is rolled.

## Groups of different creatures
An encounter's creature may lead others: a goblin boss with warriors, a bandit captain with bandits
and the like (`encounterFollowers`). The leader comes once, with as many followers as keep the two
together within the limit for one creature, six in all at most. With no room for a follower, the
leader is drawn as before. Each is its own foe in the fight.

## When a fight ends
1. No foe is standing: each is dead or has left (`"change": "left"`).
2. The model says so (`"change": "ended"`), such as when the characters escape.
3. The scene's danger falls to the safe level (-0.8).
4. Four turns pass with no change to anyone, so a forgotten fight does not stay for ever.

Switching to Story (no dice) ends it too: the next turn keeps none. Turning Encounters off does not:
that setting is only about creatures the engine brings. With it off there is no danger score, so 3 does
not apply.

## Rules
- A foe goes through `applyMechanicalProposals` as a `MechanicalCharacter` marked `creature`. It dies
  at 0 hit points, with no death saves, and has no items, gold or resources.
- A foe named without its number is the first of its kind still up.
- A trap is no foe (#1237). One the model names as an attacker, told by its name (`Dart Trap`), rolls one
  ordinary attack and is not kept. It rolls none when the turn has a saving throw.

## Attacks and damage (`fight_round.dart`)
The model says who does what; the engine says what comes of it.

1. **The plan.** The check decision before the narration also returns `attacks` (attacker, target and
   weapon or spell), `foes` (someone new the action attacks, so the fight starts before the story is
   told) and `holding` (foes that would not attack). There is no extra request. A number, hit or
   amount in the reply is not read.
2. **The rolls**, seeded by the turn's ID: the player, then companions, then every foe still up that
   does not hold. d20 and the bonus against the armor class; 20 is a critical hit, 1 a miss.
   Conditions give advantage and disadvantage. Damage is the weapon's, spell's or foe's own dice.
   A spell with a saving throw is rolled against the caster's save difficulty, and spends its slot.
3. **The result** goes through `applyMechanicalProposals`, so dying, death and massive damage work as
   for any damage. The narrator gets the results and the hit points after them, as final. The player
   sees each roll before the narration, and the turn's `fight` outcome keeps them (`rolls`).

- A weapon must be carried. Otherwise it is the best one that is, or an unarmed strike. A spell must
  be on the sheet with a slot left. A character with nothing recorded uses what the story gives them.
- Sneak Attack and Extra Attack are counted.
- **Damage the model proposes never has its own amount.** After rolled attacks it is passed over, as
  told twice. Otherwise, for a fall, fire or a trap, it gives a `severity` and the engine rolls:
  minor 1d4, serious 2d6, deadly 4d6, with more dice every five levels (AzeRPG's own values).

## Healing
The model names what heals (`with`) and who casts or uses it (`by`); an amount it adds is not read.
The engine rolls the SRD 5.2.1's dice for healing spells (with the caster's modifier), the four Potions
of Healing and Second Wind. Anything else, such as a feature with a pool or a magic spring, heals as a
Potion of Healing: 2d4+2. Rests already rolled hit dice.

## What stays with the model
Judgments that are no dice: whether a check is needed, its ability and difficulty (the engine holds
the numbers), whether the situation gives advantage, who attacks whom, which foes hold back, and how
severe a fall or a trap is. XP and treasure are awards, not rolls.

## Limits
- Healing spells are rolled at their own level, even from a higher slot.
- Creatures an encounter brings do not attack until the next turn, so the story can introduce them.
  Those the player attacks act in their turn at once (#1116).
- While the player character is down there is no plan: the foes still attack whoever else is up
  (#1116). With a reply that cannot be read, nobody attacks.
- A foe makes its one listed attack: no Multiattack, breath weapon or spells. Resistances and
  immunities are not known.
- A character adds the proficiency bonus only with a weapon a class or their other proficiencies
  cover (#1121); one with no class on record adds it. The weapon is the one the action names, then
  an equipped one, then the best carried.
- The attack plan says who is behind half or three-quarters cover and who shoots or throws at long
  range (#1121). Total cover, a ranged attack with a foe beside the shooter, the Heavy property and
  weapon masteries are not counted.
- The one reaction rolled is an opportunity attack on a foe that flees, by each character who made a
  melee attack on it that round. No other reaction or bonus action is rolled: without a grid, who
  is in reach is not known.
- Spells are cast at
  their own level's dice even from a higher slot, and class extras other than the two above, such as
  Rage or Divine Smite, are not counted.
- A foe the story gives no target keeps to one until they drop, among the player character and the
  companions who have attacked in this fight (#1117, AzeRPG's own). No request decides it, and a
  companion who only watches or heals is left alone.
- A foe may flee or surrender (#1118, AzeRPG's own): a d20 and its Wisdom save against 10, once for
  its side when half of it or its leader is gone, and once for itself below half its hit points.
  Constructs, oozes and mindless undead and plants never break.
- A fight that ends pays (#1119): the SRD's XP for each listed foe dead, surrendered or broken and
  fled, and coin of AzeRPG's own values from the dead and surrendered of the kinds that carry it. The
  story's own XP during the fight is passed over.
- Initiative is rolled once as each comes into the fight, once for each kind of foe, and the round
  follows it (#1116). Surprise is not tracked. A tie goes to the characters (AzeRPG's own).
- A drawn group is still of one kind. Mixed groups are left in #1081.
