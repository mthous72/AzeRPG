# Issue #572: level up during play

When the story finishes an act, the player's character has earned a level. The play screen says so
and opens the sheet builder at the next level; the player can also skip it.

## Decisions

- **Milestones, not XP.** The engine tracks no experience points, and a story told by acts already
  has milestones. One finished act is one level. XP can come later behind the same offer.
- **An act is finished** when it has at least one beat and none of its beats is `planned` or
  `active` (completed, skipped, invalidated and replaced beats all count as played out). Only the
  approved outline is read. A new outline version has new act IDs, so replanning can offer again.
- **No schema change.** The acts already dealt with are kept on the campaign row under
  `level_up_acts` (a list of act IDs), as `character_copies` and `play_style` are. Database
  version stays 12. The key survives the writers that spread the row; an older build ignores it.
- **One offer at a time**, for the first finished act not yet in the list. A campaign that finished
  two acts is offered two levels, one after the other. An act is added to the list when its level
  is taken or skipped.
- **The offer needs:** a D&D 5e (rules) campaign, an approved outline with a finished act, and a
  player character with a sheet below level 20. Narrative campaigns, cards without a sheet and
  level 20 characters get no offer.
- **Taking it** opens the same campaign character editor as Characters › Edit, with the sheet
  builder already open at level + 1 (`levelUp`, `CharacterSheetBuilderPage.raiseLevel`). The
  player picks what the new level gives (spells, ability improvements, skills) in the builder and
  saves the character as usual: only this campaign's copy changes (ADR-016). The act counts as
  taken only when the saved sheet reached the new level, so backing out keeps the note.
- **Skip** adds the act to the list without changing the character.
- **The note** is a `PlayNote` above the action box (`LevelUpNote`): "The story finished {act}.
  {name} can reach level {n}." with Level up and Skip. Both are off while a turn plays, so the
  sheet the turn plays from does not change under it. It is checked when play opens and after each
  turn, and shown in simple mode too.
- **Hit points:** the builder gives the new maximum; the editor keeps current hit points as they
  are (it already caps them at the maximum), so a level-up does not heal.

## Files

- `engine/src/level_up.dart`: `finishedActs`, `pendingLevelUpAct`, `rewardedActIds`.
- `services/campaigns/level_up_service.dart`: `LevelUpService` and `LevelUpOffer`.
- `screens/character_sheet_builder_page.dart`, `character_setup_page.dart`,
  `campaign_character_editing.dart`: the level-up entry.
- `screens/conversation_page.dart`, `widgets/play/play_banners.dart` (`LevelUpNote`),
  `play_services.dart`, `main.dart`, `app_services.dart`: wiring.

## Tests

- `test/level_up_test.dart`: the rule and the service (offer, skip, take, level 20, no sheet,
  narrative, missing campaign).
- `test/play_level_up_test.dart`: the note on the play screen, Skip, Level up through to saving,
  and backing out.
- `test/character_sheet_builder_page_test.dart`: `raiseLevel` opens at the next level.
