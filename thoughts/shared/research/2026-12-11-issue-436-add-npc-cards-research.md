---
date: 2026-12-11T11:38:02-05:00
researcher: mhouston-motzengineering
git_commit: 5c3274f22366e0dc2fb2202ce7d5c2a19c12bce8
branch: feat/issue-436-add-npc-cards
repository: AzeRPG
topic: "Issue #436: add NPC cards to a campaign during play (import-only, simple mode)"
tags: [research, codebase, simple-mode, campaign-cast, character-import, adr-013]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #436, add NPC cards to a campaign during play (import-only)

**Date**: 2026-12-11T11:38:02-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 5c3274f22366e0dc2fb2202ce7d5c2a19c12bce8
**Branch**: feat/issue-436-add-npc-cards
**Repository**: AzeRPG (github.com/mthous72/AzeRPG, epic #440)

## Research Question

Issue #436: in simple mode (Advanced features off), the Campaign NPCs page shows the campaign's
NPCs and an **Add NPC card** button that uses the #433 import-only character step. At 6 NPCs
(`maxCampaignNpcs`) the button is disabled with a short reason. Picking saved NPCs and editing
stay behind Advanced. The page is reached from the play screen's More menu. An imported NPC must
join the cast and appear in the next turn's prompt. With Advanced on, the page is unchanged.

How do the Campaign NPCs page, the cast service, the import-only step, the #432 name-clash
check, the cap, and the turn prompt work today?

## Summary

- `CampaignCastPage` (`client/lib/screens/campaign_cast_page.dart`) already takes
  `advancedFeatures` (default `true`, #430) but uses it only to forward to `CharacterSetupPage`.
  Its **Add an NPC** button (key `cast-add`) opens a `SimpleDialog` of saved candidates plus
  **Create a new NPC** (key `cast-new`); each member row has Edit and Remove icon buttons.
- With `advancedFeatures: false`, the **Create a new NPC** route already lands on the
  import-only step (#433), because `CharacterSetupPage._importOnly` is
  `!advancedFeatures && initial == null`. The page does not take a `pickFile` hook, so a test
  cannot fake the picker through it.
- `CampaignCastService.add` (`client/lib/services/campaigns/campaign_cast_service.dart:137-171`)
  is the only write path. It refuses: non-NPC, the primary NPC itself, a full campaign
  (`ids.length >= maxCampaignNpcs`, counting only the *other* NPCs), and a case-insensitive name
  clash with the user character, the primary NPC or any other NPC ("... Rename one so the story
  can tell them apart."). A character already in the list is a silent no-op.
- The cap is counted two ways. The cast page/service count other NPCs only (up to 6 others, so 7
  with a main NPC). The simple creation page (#432) and `LocalCampaignStore.createCampaign` count
  all NPCs including the main NPC (up to 6 in total).
- The #432 name-clash sentence lives as the private `_clash` in
  `client/lib/screens/campaign_creation_page.dart:216-230`: "Another character is already called
  $name. Choose a different card." There is no separate duplicate-card check; importing the same
  card twice yields a second saved character with the same name, which the name check refuses.
- The turn prompt re-reads `additional_npc_ids` and each NPC row from the database on every
  `DeviceTurnEngine.prompt` call (`client/lib/services/turns/device_turn_engine.dart:777-821`),
  so an NPC added mid-play appears on the next turn. The play screen also reloads after the cast
  page closes (`conversation_page.dart:315-322`).
- A campaign with no main NPC (#432) can already gain other NPCs through
  `CampaignCastService.add`; ADR-013 records "An NPC added later joins the cast; it is not made
  the main NPC", while #432's decision left promotion to #436.

## Detailed Findings

### Campaign NPCs page

- Constructor: `campaignId`, `cast`, `advancedFeatures = true`
  (`campaign_cast_page.dart:14-27`).
- `_add(view)` (`:80-117`): dialog with `cast-candidate-<id>` options for `view.candidates`
  and `cast-new` ("Create a new NPC"). A new NPC pushes `CharacterSetupPage(campaignStore:
  widget.cast.characters, role: CharacterRole.npc, roleLabel: 'NPC', generator, repairer,
  narrative: _view?.narrative ?? false, title: 'New NPC', attachLabel: 'Add to campaign',
  advancedFeatures: widget.advancedFeatures)`. The returned `SavedCharacter` is passed to
  `widget.cast.add` via `_change`, which shows a `CastException` message with
  `context.showMessage` (a snackbar) or reloads.
- `_edit` (`:119-134`) and `_remove` (`:136-157`) are per-row icon buttons
  (tooltips `Edit <name>`, `Remove <name>`).
- `build` (`:159-189`): `OpenBook.pages(title: 'Campaign NPCs')`, reload action, loading and
  error states (`cast-error`, Try again).
- `_cast(view)` (`:192-251`): left page intro `cast-intro` ("The primary NPC, X, is in every
  scene..." or "This campaign has no main NPC..."); right page `cast-empty` text, rows
  `cast-member-<id>` (ListTile, status subtitle), then `FilledButton.icon` key `cast-add`,
  label "Add an NPC", disabled when `view.isFull`, with "A campaign can have at most
  $maxCampaignNpcs other NPCs." below when full.

### Cast service and view

- `CampaignCast` (`campaign_cast_service.dart:42-70`): `primaryNpcName`, `members`,
  `candidates`, `narrative`, `hasPrimaryNpc` (from `primary_npc_id` non-null/non-empty),
  `isFull => members.length >= maxCampaignNpcs`.
- `CampaignCastService(database, characters: CampaignStore, generator, repairer)`
  (`:75-90`); `load` (`:94-131`); `add` (`:137-171`); `remove` (`:176-187`).
- `CastException(message)` (`:17-24`) is the only error type.

### Import-only character step (#433)

- `CharacterSetupPage` (`client/lib/screens/character_setup_page.dart`) has `pickFile`
  (`:50`), `narrative`, `title`, `advancedFeatures`. In import-only mode the picker opens in a
  post-frame callback (`:121-124`); cancelling the first pick pops with null (`:331`); a card is
  previewed with `campaignStore.previewCharacter`, checked by
  `CharacterImportService.problemWith(card, role, narrative, valid)` (`:365-369`) and shown
  with `CardImportReview`; **Use this character** runs `_attach` (`:389-406`), which saves via
  `campaignStore.saveCharacter` and pops the `SavedCharacter`.
- `LocalCampaignStore.saveCharacter` (`local_campaign_store.dart:119-137`) assigns a new local
  id when the card has none, so every import is a new library row.
- `narrative` matters: `problemWith` and `checkAttach` apply rules-mode stat checks when it is
  false. The cast page passes `view.narrative`.

### Simple creation page (#432)

- `CampaignCreationPage._import(role)` (`campaign_creation_page.dart:204-211`) pushes the
  import-only step with `narrative: true, advancedFeatures: false, pickFile: widget.pickFile`.
- `_clash` (`:216-230`) compares trimmed, case-insensitive names against the user character
  and the NPCs picked so far. `_addNpc` (`:241-248`) refuses a clash inline via `ErrorText`
  and stops at `maxCampaignNpcs` total NPCs.
- Simple page cap: `full = _npcs.length >= maxCampaignNpcs`, note "A new campaign can start
  with up to $maxCampaignNpcs NPCs." (`:288`, `:336-338`). The first NPC is "Main NPC",
  the rest "Joins the cast" (`:317`).
- `LocalCampaignStore.createCampaign` (`local_campaign_store.dart:72-79`) refuses other NPCs
  without a main NPC and more than `maxCampaignNpcs - 1` others at creation.

### Cap constant

- `maxCampaignNpcs = 6` in `client/lib/engine/src/campaign_cast.dart:15`. Prompt-side,
  `castText` takes at most 6 other NPCs (`campaign_cast.dart:87`) and
  `DeviceTurnEngine._cast` stops at 6 (`device_turn_engine.dart:793`); outline cast at 6 others
  (`outline_service.dart:650`).

### Turn prompt

- `DirectTurnProvider` calls `engine.prompt(...)` each turn (`direct_turn_provider.dart:167`).
- `DeviceTurnEngine.prompt` (`device_turn_engine.dart:145-226`) calls `_cast(campaign.id,
  [user, npc])` (`:162`) and passes `castText(...)` into `loadCampaignContext`
  (`:200-203`; scene context in `engine/src/context.dart:245,289`).
- `_cast` (`:777-821`) re-reads the campaign row and each character row with no cache, keeps
  NPC-role rows, skips duplicate names (case-insensitive, including user, primary and reserved
  `player`/`npc`), caps at 6.
- With no primary NPC, `castText(..., primaryNpc: false)` heads the list "Other NPCs in this
  campaign:" and drops the primary-NPC wording (`campaign_cast.dart:104-122`).
- Scene-named members are listed first, marked "(in this scene)", with longer descriptions
  (`castMemberInScene`, `campaign_cast.dart:49`; `castText`, `:82`).

### Play screen entry point

- `ConversationPage._openCast` (`conversation_page.dart:315-322`) pushes
  `CampaignCastPage(campaignId, cast, advancedFeatures: widget.advancedFeatures)` and reloads
  the play controller on return. In simple mode it is under **More actions** (`play-more`)
  as **Campaign NPCs** (#431).

### Tests

- `client/test/campaign_cast_test.dart`: `seeded({others})` and `seededAlone` build a
  `MemoryDatabase` (`test/support/memory_database.dart`) with `saveCampaignRows`
  (`:69-89`); `service(db)` wires `LocalCampaignStore` over the same database (`:90-96`).
  - Prompt group "a direct turn" (`:336-373`): real `DirectTurnProvider` over
    `LocalTurnStore(database)` with `OpenRouterClient(keyStore: FakeKeyStore, httpClient:
    MockClient.streaming)`; `prompt()` joins request messages. Assertions at `:375-415`.
  - Screens group (`:575-720`): `open()` pumps the page with default Advanced; add/remove via
    `cast-add`/`cast-candidate-cora`/`Remove Cora` (`:610-635`); cap (`:637-648`, `onPressed`
    null and `textContaining('at most $maxCampaignNpcs')`); play screen opens cast (`:650-696`,
    including the More menu in simple mode); `:698-718` taps `cast-add` then `cast-new` with
    `advancedFeatures: false` and checks the `CharacterSetupPage` gets `advancedFeatures:
    false`. Layout tests `:735-830` use the default (Advanced on).
- `client/test/character_import_only_test.dart`: `pngFile`/`jsonFile`/`fixture` `PlatformFile`
  helpers (`:24-44`), `pumpImportOnly` with a `pickFile` closure (`:138`), `expectProblem`
  (`:235`); "Use this character", "Choose another".
- `client/test/campaign_from_cards_test.dart`: `_RecordingStore extends LocalCampaignStore`
  over `MemoryDatabase` (`:24`), `card(name)` JSON `PlatformFile`, name clash test `:265-285`.
- `client/test/play_screen_layout_test.dart:66,375-401`: simple More menu items.
- `client/test/device_turn_engine_test.dart:882-914`: several NPCs (#432) in the prompt.
- `withAdvancedFeatures()` in `client/test/support/advanced_features.dart:8` is for
  database-backed screens; the cast page tests pass `advancedFeatures:` directly.

### Docs that describe this behavior

- `docs/decisions/ADR-013-simple-mode.md`: Decision 2 (simple path), Consequences (no main NPC;
  "An NPC added later joins the cast; it is not made the main NPC"), Follow-up (#436 "the cast
  during play").
- `docs/platform-support.md:476-479` ("#436 follows"), `:490-497` (simple play screen),
  `:535-548` ("Other NPCs on the device").
- `docs/product/user-journeys.md:3-10` (simple create-and-play journey).
- `README.md:36` (NPC counts).

## Code References

- `client/lib/screens/campaign_cast_page.dart:14-27` - constructor, `advancedFeatures`
- `client/lib/screens/campaign_cast_page.dart:80-117` - add dialog and new-NPC route
- `client/lib/screens/campaign_cast_page.dart:192-251` - list, row actions, add button, cap note
- `client/lib/services/campaigns/campaign_cast_service.dart:42-70` - `CampaignCast`, `isFull`
- `client/lib/services/campaigns/campaign_cast_service.dart:137-171` - `add` refusals
- `client/lib/screens/character_setup_page.dart:106,321-376,389-406` - import-only step
- `client/lib/screens/campaign_creation_page.dart:204-248,285-347` - #432 import, `_clash`, cap
- `client/lib/services/campaigns/local_campaign_store.dart:72-79,119-137` - creation rules, save
- `client/lib/engine/src/campaign_cast.dart:15,82-122` - cap constant, `castText`
- `client/lib/services/turns/device_turn_engine.dart:145-226,777-821` - prompt and `_cast`
- `client/lib/screens/conversation_page.dart:315-322` - opens the cast page, reloads after
- `client/test/campaign_cast_test.dart:69-96,336-415,575-720` - helpers, prompt, screen tests

## Architecture Documentation

- Simple mode hides by a constructor flag passed down from the home (ADR-013 Decision 4); the
  screens keep both paths and nothing is deleted.
- Cast membership is the `additional_npc_ids` list on the campaign row; NPCs are shared
  library characters. Every write goes through `CampaignCastService.add`/`remove`.
- Errors that the player sees are `CastException` messages; the page shows them in a snackbar.
- The prompt has no cache of the cast: the database row is the source of truth each turn.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-11-issue-432-campaign-from-cards-plan.md` and its research:
  campaigns with no main NPC; name-clash refusal at creation; promotion of a later NPC deferred
  to #436.
- `thoughts/shared/plans/2026-12-11-issue-433-import-only-character-plan.md`: import-only step
  returning `SavedCharacter?`; `CharacterImportService.problemWith`.
- `thoughts/shared/plans/2026-12-11-issue-431-simple-play-screen-plan.md`: Campaign NPCs under
  More in simple mode.
- `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md`:
  `advancedFeatures` flag on `CampaignCastPage`.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-432-campaign-from-cards-research.md`
- `thoughts/shared/research/2026-12-11-issue-433-import-only-character-research.md`
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`

## Open Questions

1. Promotion: when a campaign has no main NPC, should the first NPC added during play become
   the main NPC, or join the cast as another NPC (as ADR-013 currently says)?
2. Cap semantics in simple mode: "at 6 NPCs" counting the main NPC (as at simple creation) or 6
   other NPCs (as the cast page counts today)?
3. Which row tools does simple mode keep: is Remove one of "the other cast tools" hidden with
   Edit, or kept so a full cast can make room?
4. Refusal wording: the cast service's clash message says "Rename one", which simple mode cannot
   do. Which sentence does simple mode show, and where (snackbar or inline)?
5. Duplicate cards: is a separate "same card again" check needed beyond the name check, and what
   happens to the library row saved before a refusal?
6. Does the simple page list the main NPC as a row, or keep today's intro sentence?
