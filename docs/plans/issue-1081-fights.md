# Issue #1081: fights with creatures the engine keeps

## Outcome
In a D&D 5e campaign with Encounters on, the engine keeps who the characters are fighting: each foe
has its own hit points, armor class, attack and conditions. Damage goes through the same checks as
for characters, attacks roll against the foe's armor class, and the engine knows when a fight starts
and ends. The battle panel (#1089) can read it.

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

## When a fight ends
1. No foe is standing: each is dead or has left (`"change": "left"`).
2. The model says so (`"change": "ended"`), such as when the characters escape.
3. The scene's danger falls to the safe level (-0.8).
4. Four turns pass with no change to anyone, so a forgotten fight does not stay for ever.

Turning Encounters off, or switching to Story (no dice), ends it too: the next turn keeps none.

## Rules
- A foe goes through `applyMechanicalProposals` as a `MechanicalCharacter` marked `creature`. It dies
  at 0 hit points, with no death saves, and has no items, gold or resources.
- A foe named without its number is the first of its kind still up.
- An attack is a plain ability check with a `target`: the difficulty is the target's armor class, and
  the proficiency bonus is added. The campaign's difficulty adjustment does not change an armor class.

## Limits
- The model still proposes how much damage is done, and decides whether a foe's attack hits.
- An attack always gets the proficiency bonus: weapon proficiency is not checked.
- No initiative or turn order (ADR-004), and no saving throws for foes.
- A drawn group is still of one kind. Mixed groups are left in #1081.
- In a game master story a fight is kept, but its characters' attacks do not use a foe's armor class.
