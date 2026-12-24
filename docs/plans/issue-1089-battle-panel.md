# Plan: battle panel (#1089)

Written against `main` at `b02493fb`.

## Outcome

During a fight in a D&D 5e campaign, one read-only panel shows everyone in it: hit points, spell slots, conditions and held bonuses for the characters, and each foe's hit points.

## Design

1. **The fight is already recorded.** Every turn of a fight keeps its foes in its `fight` outcome, and says when it ended (#1081). `CampaignCharactersService.battle` reads the latest turn's with `savedFight`. Nothing new is stored, so Undo, Regenerate, restore and exports need nothing.
2. **The numbers are the Characters sheets'.** The characters come from the same `load`, and `play_sheet.dart` works out hit points, slots, conditions and held bonuses for both views. The characters are read only when there is a fight.
3. **Read after every load.** The play screen reads the battle when the conversation stops being busy: on opening, after a turn, Undo, Regenerate and a reload. A battle that cannot be read is not shown, rather than shown out of date.
4. **Where it goes.** From the book's width (1000) it fills the facing page under the notes about the story (`OpenBook.leftCanvas`), and the status lines it repeats are left out there. Narrower, a **Battle** button above the story opens a bottom sheet, which closes itself when the fight ends.

## Assumptions

- The issue says "docked, as Characters is". Characters has since become a page of its own (#954), so the panel uses the facing page.
- The engine does not record which companions are in a scene: any character of the campaign may fight. The panel lists the same ones, leaving out an NPC with nothing recorded to show.
- It shows with Advanced features off too: it is about the player's own fight, and the sheets it repeats show there.
- A multiclass warlock's Pact Magic slots have a line of their own; the Characters sheet lists them under Resources.
- Fallen foes stay listed, as `Dead` or `Left the fight`, until the fight ends.
- Nothing about a foe is shown but its name, hit points and conditions: not its armor class, its attack or the listed creature its numbers come from.

## Not included

Initiative and turn order (ADR-004), positions, Story (no dice) campaigns, and changing anything from the panel.

## Tests

| Criterion | Test |
| --- | --- |
| Appears when a fight starts, goes when it ends, also after Undo | `battle_panel_test.dart`: play screen, with real saved turns and Undo |
| Matches the Characters sheets | the same: each value against `playSheetOf` after a turn and its Undo |
| No slots, no row | `battle_panel_test.dart`: the panel |
| Fits a phone and a wide window, also with large text | the same, at 320x568, 412x915, 1000x600 and 1280x800, at 100% and 200% |
| No hidden NPC information | the same: private notes and a foe's listed creature are not shown |
| Story campaigns unchanged | the same: no battle for a Story campaign |
