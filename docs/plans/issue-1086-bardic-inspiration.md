# Plan: Bardic Inspiration that a companion can hold and use (#1086)

Written against `main` at `0a097a8f`.

## Outcome

In a D&D 5e campaign a bard spends a use of Bardic Inspiration on another character. The engine keeps the uses and who holds the die, and adds the die to a roll that character makes.

## Rules (SRD 5.2.1)

- Uses: the Charisma modifier, at least one. A long rest restores them; from bard level 5 a short rest does too.
- Die: d6, then d8, d10 and d12 at bard levels 5, 10 and 15. Bard levels only, not the total level.
- It goes to another creature, which holds one at most, for an hour. It is rolled after a failed d20 roll and added to it.

## Design

1. **Uses are a resource** (`bardic_inspiration`), so spending, rests, the prompt and the Characters view work as for any other (#569). `withBardicInspiration` adds it when a card is read, so cards saved before this need no upgrade.
2. **The die is a held bonus** (`held_bonuses` in a character's story state): its source, die, giver and end. Other temporary bonuses can use the same list. It is in the `mechanical_states` row, so Undo and restore cover it.
3. **Given before the narration.** The reply that already names the check and the attacks (#1081) also says who inspires whom (`inspire`). The engine gives or refuses the die, and the narration is told which.
4. **Rolled by the engine** (`rollHeldBonus`), seeded by the turn, when its holder fails a check, an attack or a saving throw.
5. **A companion's check.** The same reply may name a companion as the one who makes the turn's check. It is rolled with their own numbers and shown with their name.

## Assumptions

- A companion's check is offered only when the campaign has a bard, or a companion holds a die. Other campaigns' requests are unchanged. Widening it to every campaign needs only the condition in `decideCheck`.
- The holder does not choose when to use the die: the first failed roll it could turn uses it. When its highest number would not be enough it is kept.
- The engine has no clock. An hour is over at anyone's short or long rest, or when the model says so with `bonus_ended`.
- The player character can hold a die too, from a companion who is a bard.

## Not included

Other class features (Cutting Words, Superior Inspiration, trading a spell slot for a use), a battle panel, and Story (no dice) campaigns.

## Tests

| Criterion | Test |
| --- | --- |
| Giving spends one use, and is refused when none are left | `inspiration_turn_test.dart`: a gift spends a use; it is refused when no use is left |
| One die at most, gone once used or expired | `held_bonuses_test.dart`: a second die is refused; is rolled once; ends with anyone's rest |
| The engine rolls the die | `inspiration_turn_test.dart`: a companion's failed check rolls the die |
| Undo and restore bring back both | `inspiration_turn_test.dart`: the same test, and restoring a snapshot |
| Story campaigns are unchanged | `inspiration_turn_test.dart`: a Story campaign is unchanged |
| Uses, die size and rests, single class and multiclass | `held_bonuses_test.dart`: uses and die; rests |
