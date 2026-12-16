# Issue #801: track XP, and choose per campaign between XP and milestones

#572 levels the player's character up for each act the story finishes. A campaign can now level up
by experience points instead. The choice is a campaign setting, **Level up by**: Milestones (the
default, as #572) or Experience points.

## Decisions

- **The setting is an engine rule** (`EngineRules.levelUpBy`, `milestones` | `experience`), next to
  the check rules of #670. It already has what the issue asks for: it is set when creating a D&D 5e
  campaign (Advanced), changed during play, saved in exports, put back by Undo and restores, and
  defaulted from the device's default engine rules. Only `experience` is stored
  (`engine_rules.level_up_by`), so an existing campaign reads as Milestones. No schema change.
  Simple mode never shows engine rules, so simple-mode campaigns stay on Milestones.
- **XP is `experience_points` on the character's mechanical state**, a device-only field left out
  of the stored state until it is first awarded (like death saves and `resources_spent`), and
  story-tracked (`storyTrackedMechanicalKeys`), so a sheet edit keeps it. A character with none has
  the XP its level starts at (`experienceOf`): a character made at level 3 begins with 900 XP.
- **The story awards XP** with `mechanical_change` `xp_gained` and `amount` (1 to 100000), in a new
  `engine/src/experience.dart` beside the inventory changes. Refused, with the turn still saved:
  in a Milestones campaign, for any character but the player, an amount out of range or not a whole
  number, and a field the change does not have. The total stops at 1,000,000.
- **The prompt** gets `experienceInstruction` only in an XP campaign: the character's XP, the XP
  of the next level, and how to award it (tens for a minor win, hundreds for a hard fight or a
  major goal). It says the engine keeps the total and the level.
- **Thresholds** are the SRD 5.2.1 table (`experienceThresholds`, level 1 to 20). The bundled rules
  data has none, so the table is a constant.
- **The offer** is the #572 note with the same Level up and Skip. In an XP campaign it appears when
  the XP reaches the next level's threshold (`LevelUpService._experienceOffer`); acts are ignored.
  One level at a time: an award that passes two thresholds offers each as the level is taken. The
  note reads "{name} has {xp} XP, enough for level {n}."
- **Skip in an XP campaign** stores the XP it was skipped at (`level_up_skipped` on the campaign
  row) and offers again only once more XP is earned. **Taking it** needs no record: the level
  itself ends the offer.
- **Switching** loses nothing. Earned XP stays on the story row and the acts already rewarded stay
  in `level_up_acts`. Going back to XP picks up where it was. The editor says so under the choice.
- **The Characters view** shows "Experience: 450 of 900 XP" in the player character's vitals in an
  XP campaign (at level 20, no threshold). Milestone campaigns show nothing new.
- **Not done:** XP awards shared across the party and NPC XP (the sheet engine levels only the
  player character), and an XP value typed in by hand (the story awards it).

## Files

- `engine/src/experience.dart` (new), `engine_rules.dart` (`levelUpBy`, `LevelUpBy`),
  `models.dart` (`experience_points`), `mechanics.dart`, `turn_mechanics.dart`, `level_up.dart`.
- `services/campaigns/level_up_service.dart`, `campaign_characters_service.dart`,
  `play_sheet.dart`, `turns/device_turn_engine.dart`.
- `screens/widgets/engine_rules_editor.dart` (the choice), `widgets/play/play_banners.dart`
  (the note), `widgets/characters_view.dart`, `conversation_page.dart`.

## Tests

- `test/experience_test.dart`: the table, the rule, `xp_gained` (accepted, refused cases), the
  prompt, a played turn in both modes, the Characters view line, and the offer (threshold, one at a
  time, take, skip, level 20, narrative, no sheet, switching back).
- `test/play_level_up_test.dart`: the note in an XP campaign.
- `test/engine_rules_test.dart`: the editor's new choice.
