# Issue #918: name the conditions table's conditions in the condition instruction

## Outcome
`mechanicsInstructions` (player-character stories and game master stories)
no longer gives three examples. It adds `conditionInstruction`, generated from
`srdConditions` (`conditions.dart`): the 15 condition keys in lower case, a note
that exhaustion takes a level, and that another state ("stable", "dead" or one
the story makes up) is allowed, kept by the engine, and changes no checks.

## Decisions made autonomously
- One shared constant for both instruction texts, built from the table, so the
  list cannot drift from the engine's rules. A test reads the list back and
  compares it to the table.
- The issue says to list "every condition that changes a check". The table's
  flags say some conditions change only attack rolls or saves, so the list is
  all 15 names, not a subset: the model need not know which flag a condition
  has, only the names the engine recognises.
- Wording "is best one of" keeps it advice, not a closed list: rejecting
  unknown conditions is out of scope (guardrails epic).
- Budget: about +90 tokens (401 characters, was about 45) on turns with a
  mechanics block. The long-campaign baseline is a story with no mechanics, so
  its prompt and baseline did not change and were not regenerated.
- The exact-text test in `npc_mechanics_test.dart` gained the new line.

## Tests
`npc_mechanics_test.dart`: the list equals the table for the player, the NPC
and game master texts, free text is said to be allowed, and the full text test
is updated. Full gate passes.
