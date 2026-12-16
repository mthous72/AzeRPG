# Issue #570: inventory and gold that change during play

A D&D 5e character picks up, uses and loses items and gains and spends gold as the story says so.
The prompt and the Characters view show what they carry. Built on the pattern of #569 (resources
and rests).

## Decisions

- **No new stored field, no schema change.** A character's `inventory` is already a list of text
  entries that the story keeps as it leaves it (`storyTrackedMechanicalKeys`). The sheet derives
  it as item names (`Name (x3)` for several) and one `12 GP` entry. The engine edits that list and
  keeps the same format, so the sheet summary in the prompt (#566), which already reads it,
  needs no change. Database version stays 12.
- **Four changes** inside `mechanical_change`, in a new `engine/src/inventory.dart`:
  | change | fields | what the engine does |
  |---|---|---|
  | `item_gained` | `item`, optional `amount` (1–99) | Adds the item, or raises its quantity when it is already carried (same name, any case) |
  | `item_used` | `item`, optional `amount` | Takes it away; for something used up (a potion, a scroll, ammunition) |
  | `item_lost` | `item`, optional `amount` | Takes it away; for given, sold, dropped or stolen |
  | `gold_changed` | `amount`: a whole number, not 0, up to 100000 either way | Adds to or takes from the gold; the entry goes at 0 |
  `item_used` and `item_lost` do the same to the list; they differ only in how the player is told
  ("Ari uses Healing Potion." or "Ari loses Rope.").
- **Finding an item to remove:** by name without regard to case; otherwise the one item whose name
  holds, or is held by, the name given ("potion" finds "Potion of Healing"). None, or more than
  one, is refused. The summary says the name as the character carries it.
- **Refused, and the turn still saves:** an item the character lacks, more than they have,
  gold below 0, an item name that is empty, over 100 characters, a quantity like `(x2)` or gold
  (`10 GP`), an amount out of range, a field the change does not have, and a new thing when the
  character already carries 100 entries.
- **Not in the audit history.** `change_type` is the backend's frozen enum, as in #569. The changes
  are kept on the turn's outcomes and are undone with the turn.
- **Any character** can be named, as for rests, including an NPC (to take a lantern from them).
  The dead are not excluded: their things can be looted.
- **In the prompt:** a short paragraph (`inventoryInstruction`) is added when a character has a
  Sheet line, as the sheet's gold and "carries" line is what the model names items from. Prompts of
  campaigns with no sheet are unchanged.
- **Characters view:** a sheet character's equipment is read from the sheet. Once the story's
  inventory differs from what the sheet derives, the view shows the sheet's items that the story
  still has (with their equipped mark and weapon details, and the story's quantities), then what the
  story added, then the story's gold. Until then it is as before.
- Out of scope: hand-editing items (#515), item weight and encumbrance, magic item attunement, and
  equipping or unequipping as a story change.

Revisit if models ask for items the Sheet line cut off ("and 3 more"): the line is capped by the
prompt's token budget, so a long inventory may need its own listing.

## Change

- New `engine/src/inventory.dart` and its export.
- `turn_mechanics.dart`: reads and applies the four changes, rejects as above, adds the paragraph.
- `mechanics.dart`: doc only.
- `play_sheet.dart`: equipment as the story left it.
- README.

## Tests (`test/inventory_test.dart`)

- Each change and each refusal, the quantity rules, partial-name matching, NPC targets, the cap, and
  gold in several entries.
- The story keeps what it gave and took.
- The prompt paragraph with a Sheet line and not without.
- The Characters view: unchanged until the story changes items, then used, picked up and gold, and
  an item the story took away.
- A direct turn: buys two potions and pays gold, then drinks one, and the saved list follows.

## Done when

- [x] Picking up an item adds it.
- [x] Drinking a potion removes it.
- [x] Shown on the Characters view and in the prompt.
