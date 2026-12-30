# Issue #936: starter quests on first install, with Skip

A new player can be in a story one tap after saving a key, with no character card file from
elsewhere. Step 2 of 4 in #934. Research and the owner's decisions:
`docs/research/issue-934-ux-simplification.md`. Step 1 (#935) is merged.

This plan was written from the code on `main` at `427a441`.

## What the code does today

- The launch-time page `StartupModePage` ("How do you want to play?") is shown while the start-up
  mode is `ask` (`client/lib/main.dart`, `StartupModeStore.applyTo`).
- **New campaign** goes to the provider gate when no story key is ready, then to creation
  (`_openNewCampaign` in `main.dart`). Creation needs a character card file in Simple mode.
- A campaign is made with `CampaignStore.saveCharacter` and `CampaignStore.createCampaign`
  (`client/lib/services/campaigns/campaign_store.dart`). A character is a JSON card; a D&D hero
  has a `mechanical` state and a sheet in `extensions.character_sheet`, derived from the SRD
  rules by `deriveSheet` and `sheetMechanical`.
- The NPC's first message (`extensions.first_mes`) opens a campaign when `openingGreeting` is 0.

## Decisions (made without asking; change them in review)

1. **The quests are bundled data**, `client/assets/starter_quests/starter_quests.json`: for each
   quest the text the player sees, the campaign settings, one hero and one NPC. Both quests are
   original text, licensed with the app (`CREDITS.md` has a line).
2. **The D&D adventure, *The Lantern Road*.** Hero: Rurik Stroud, a level 1 human fighter
   (soldier background, standard array, chain mail), with a full SRD sheet built with the sheet
   builder. NPC: Sister Odalys Thorne, who hires him to carry a humming brass lantern-box across
   a marsh. Played as D&D 5e, standard engine rules, saved default settings apply.
3. **The relationship story, *Harbour Lights*.** Hero: Jonah Reyes (33). NPC: Elena Marsh (31),
   a lighthouse keeper. Both are adults, and the descriptions say so. The campaign is a
   relationship campaign that starts at **Strangers** (`uncertain`), played as **Story (no
   dice)**, with content limits "romance allowed, fade to black, Explicit mode off". Explicit
   mode stays a per-campaign limit here: the player can change it in Content limits.
4. **No renaming.** The chooser has no text field. The characters are saved under fixed IDs, so
   starting a quest a second time does not add duplicates to the character library, and the
   campaign keeps its own copies (ADR-016).
5. **A quest carries on as a normal campaign.** It uses `createCampaign` and opens play at once
   with the NPC's greeting. Nothing marks it as a quest afterward.
6. **The chooser replaces the launch-time mode page.** The mode page is deleted. The app opens in
   the mode used last, which is Simple on a first install. **Tools › Start-up mode** stays;
   **Ask each time** is renamed **Same as last time** and keeps the stored value `ask`, so no
   saved setting changes meaning for an update. An install that was in Advanced stays in
   Advanced.
7. **First install means** the chooser has not been shown (`starter_quests_shown` in the device
   settings) **and** the install has no campaign. An update of an install that has campaigns
   never sees it. The chooser is marked shown when it appears, so back or a crash does not
   bring it back.
8. **When it appears.** On the first home screen of a first install, the key step comes first
   when no story key is ready (the existing gate from #935), and saving the key replaces it with
   the chooser. If a key is ready, or the build is offline, the chooser opens at once.
9. **Skip** goes back to the home, where **New campaign** works in Simple or Advanced.
10. **Finding it again:** **Tools › Starter quests**, in both modes, through the same key step.
11. **A failure to make the quest** shows "Could not start the quest: ..." on the chooser and
    leaves it as it was, so the player can try again or skip.

## What we are not doing

- Coach marks and what's-new (#937), menu merges (#938).
- Changing the provider gate (#935) or the model defaults.
- More quests, or quests the player can edit before starting.
- A way to take the NPC's relationship band from a saved campaign back to Strangers.

## Implementation

1. `client/lib/services/starter_quests/starter_quests.dart`: `StarterQuest`,
   `StarterQuestLibrary` (reads the asset), `starterHeroCard` (sheet to `mechanical`),
   `StarterQuestStarter.start`.
2. `client/lib/services/settings/starter_quests_store.dart`: the shown flag and `isFirstRun`.
3. `client/lib/screens/starter_quests_page.dart`: the chooser on the open book. Loading, load
   error with retry, busy, start error, narrow screens at large text, semantics labels.
4. `main.dart`: `showFirstRun` on `AzeRpgApp`, `firstRun` on `CampaignsPage`, `_afterKey`
   shared by New campaign and Starter quests, the Tools entry; the mode page is removed.
5. Docs: README, ADR-013 amendment, `docs/platform-support.md`, `CREDITS.md`.

## Tests, by acceptance criterion

- **Chooser on first install after the key is saved:** `starter_quests_test.dart`, "the first
  run" group (key step first, chooser with a key ready, remembered).
- **Fixed hero and one NPC, written by us, no renaming:** "the bundled quests" group; the
  chooser has no text field.
- **D&D hero has a full sheet:** "the D&D hero has a full, valid level 1 sheet".
- **Relationship story starts at Strangers, Story (no dice), romance on, Explicit off:** the
  bundled-quest and "starting a quest" groups.
- **A quest carries on as a normal campaign:** "a started quest is an ordinary campaign in the
  list", and a first-run tap opens play.
- **Skip goes to the home:** "Skip goes to the home".
- **Findable again:** "Tools lists Starter quests".
- **Mode page gone, Simple default:** `startup_mode_test.dart`.
- **Credits:** `CREDITS.md`.
