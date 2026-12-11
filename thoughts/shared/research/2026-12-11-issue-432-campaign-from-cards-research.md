---
date: 2026-12-11T10:45:28-05:00
researcher: mhouston-motzengineering
git_commit: 75c6db2184a8cc2a2fcc8fbead4981f775e65ce1
branch: feat/issue-432-campaign-from-cards
repository: mthous72/AzeRPG
topic: "Issue #432: create a campaign from cards (character plus zero, one or several NPCs) in simple mode"
tags: [research, codebase, campaign-creation, primary-npc, campaign-cast, campaign-opening, engine-schema, portable-bundle, simple-mode]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #432, create a campaign from cards

**Date**: 2026-12-11T10:45:28-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 75c6db2184a8cc2a2fcc8fbead4981f775e65ce1
**Branch**: feat/issue-432-campaign-from-cards (worktree, not pushed; local paths below)
**Repository**: mthous72/AzeRPG

## Research Question

For GitHub issue #432 (epic #440): with Advanced features off, a new campaign is made from cards:
one required player-character import, a list of zero or more NPC imports (the first is the main
NPC, the others join the cast, up to `maxCampaignNpcs`), and **Play**. What exists today, and in
particular: do the store, the engine, the opening, the prompt, the saved campaign model, the
resume list, export/import bundles and the schema parity fixtures require a primary NPC? How do
extra NPCs join the cast (#246)? How does the opening work with no NPC greeting?

## Summary

- **The creation page** (`client/lib/screens/campaign_creation_page.dart`) has one layout for both
  modes. It has a title (required), a premise, the campaign type and play style (when
  `playStyles`), content limits (when `contentLimits`), two character slots from
  `CharacterRole.values` (player character and primary NPC), a greeting choice, and **Create and
  play**, which stays disabled until both slots are set. `advancedFeatures` is only passed on to
  `CharacterSetupPage`. The defaults are `CampaignType.adventure` and `PlayStyle.rules`
  (lines 64-65).
- **A primary NPC is required at every layer except the stored row and the lists.**
  - `CampaignStore.createCampaign` takes `required String primaryNpcId`.
  - The engine's `Campaign` schema has `_required('primary_npc_id', _ref)` with a `String` getter.
    It is mirrored by two frozen fixtures: `fixtures/engine/schemas.json` (`required: true`) and
    the `models.json` case "campaign missing fields", which expects a `primary_npc_id` "Field
    required" error.
  - `loadCampaignContext` and `DeviceTurnEngine.openingContext` throw `context_character_missing`
    when the NPC is missing.
  - `applyTurn` builds an `NpcState` for `campaign.primaryNpcId`.
  - Bundle validation reports "is missing its primary NPC", and export requires that character.
  - `NpcStateService.load` throws when the ID is absent.
- **The places that already tolerate a missing NPC:**
  - the stored row, a JSON payload in `campaigns(id, payload, updated_at)`
  - `CampaignSummary` (`id` and `title` only)
  - the resume list (titles only)
  - `CampaignCastService.load`, where `primaryNpcName` becomes `''`
  - outlines, which skip a card that is not found
  - campaign delete
  - several `DeviceTurnEngine` helpers that already return null or skip when `npc == null`
- **The cast:** other NPCs are stored on the campaign row under `additional_npc_ids`, a
  device-only key. `maxCampaignNpcs = 6` counts the other NPCs only, so the primary NPC is not one
  of the six. `CampaignCastService.add(campaignId, characterId)` needs only the stored row. It
  checks the role, that the NPC is not the primary NPC, the limit and name clashes, so it can run
  straight after `createCampaign`. The bundle format and the turn engine already read the key.
- **The opening:**
  - With a card greeting, it is the greeting with its macros filled, with no model call.
  - With no greeting, direct mode generates it from `openingInstruction(userName, npcName)` and
    offline mode uses `templateOpening(...)`.
  - Both texts name the NPC ("who $npcName is and how they meet", "$userName meets $npcName.").
  - The "first greeting" default is what happens when `opening_greeting` is not stored.

## Detailed Findings

### Creation page and its wiring

- The home opens it from `_openNewCampaign` (`client/lib/main.dart:176-192`) with
  `playStyles: true`, `contentLimits: true` and `advancedFeatures: services.advancedFeatures.isOn`.
  `onCreated` remembers the summary in `CampaignListCache`, pops the page and opens
  `ConversationPage`, which plays the opening turn of a campaign that has no turns.
- **State:**
  - `_characters` is a `Map<CharacterRole, SavedCharacter>` (`campaign_creation_page.dart:63`).
  - `_campaignType` defaults to adventure and `_playStyle` to rules (64-65).
  - `_limits` is null (69).
  - `_greeting` is null unless the NPC card has two or more non-blank greetings (71-73, 98-102).
- **`_setup(role)`** (84-105) pushes `CharacterSetupPage(campaignStore, role, generator, repairer,
  narrative: _playStyle == narrative, advancedFeatures)`. It stores the returned `SavedCharacter`.
- **`_create()`** (113-142) rejects an empty title, then calls `createCampaign(title, premise,
  userCharacterId, primaryNpcId: _characters[npc]!.id, playStyle, contentLimits, campaignType,
  openingGreeting)`. A failure is shown as `describeFailure('Could not create the campaign', …)`.
- **Layout** (181-250): `OpenBook.pages(title: 'New campaign', left: [...], right: [...])`.
  - The left page holds the details.
  - The right page holds a `ListTile` per role with **Set up**/**Change**, the greeting choice,
    the error, and `FilledButton('Create and play')`. That button is enabled only when
    `_characters.length == 2`.
- **`CharacterSetupPage` with `advancedFeatures: false`** (#433,
  `client/lib/screens/character_setup_page.dart`):
  - Import-only is used when `!advancedFeatures && initial == null` (:106). The picker opens at
    once.
  - `_buildImportOnly` (:435-483) shows `CardImportReview` (portrait, name, description start),
    or one plain sentence (`Key('import-problem')`).
  - The buttons are **Use this character** and **Choose another**. They have no keys and are
    found by text.
  - `_attach` (:389-406) saves through `campaignStore.saveCharacter(..., expectedRole:
    role.wire)` and pops the `SavedCharacter`. A cancelled first pick pops null.
  - The character is saved to the device library before the caller sees it.

### Store and saved model

- **`CampaignStore`** (`client/lib/services/campaigns/campaign_store.dart`):
  - `CampaignSummary` holds `id` and `title` (:14-28).
  - `createCampaign` (:64-73) requires a non-null `primaryNpcId`.
  - There are two implementations: `LocalCampaignStore` and `FakeCampaignStore`
    (`client/test/support/fakes.dart:338`, `required String primaryNpcId` at :347).
  - Test-local overrides: `_CreationStore` (`character_onboarding_test.dart:16-42`) and
    `_GreetingStore` (`opening_greeting_choice_test.dart:12-43`).
- **`LocalCampaignStore.createCampaign`** (`local_campaign_store.dart:60-91`) writes `id`,
  `title`, `premise`, `user_character_id`, `primary_npc_id` and the default `prompt_settings`
  (`DefaultPromptSettingsStore.forNewCampaign`).
  - `play_style` and `campaign_type` fall back to rules and adventure for an unknown value.
  - `content_limits` and `opening_greeting` (when ≥ 0) are written only when given.
  - It saves in a single `_campaigns.save(payload)`. It never writes `additional_npc_ids`.
- **The table** is `campaigns(id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT
  NULL)` (`local_database_io.dart:29`). It has no `primary_npc_id` column, index or join.
- **Device-only row keys** (`client/lib/services/engine_campaign.dart`):
  - `additional_npc_ids` (:38-51, read by `additionalNpcIds`, deduplicated, empty strings dropped)
  - `play_style` (:56)
  - `content_limits` (:67)
  - `campaign_type` (:78)
  - `opening_greeting` (:90-104)
- **`loadEngineCampaign`** (:13-33):
  - It loads the NPC state only when `primary_npc_id` is a non-empty string.
  - It then passes `'primary_npc_id': npcId` into `Campaign.validate`, which throws an
    `EngineValueError` for a null or absent ID.

### Engine schema and frozen parity fixtures

- **`Campaign`** (`client/lib/engine/src/models.dart:1009-1046`): `_required('primary_npc_id',
  _ref)` (:1023) and `String get primaryNpcId => json['primary_npc_id'] as String` (:1042).
  `_nullable(name, type)` (:174) is the helper for a null-default field.
- **`fixtures/engine/schemas.json:1182-1185`** has `primary_npc_id` with `"required": true`.
  - `client/test/engine/schema_parity_test.dart` builds each engine field as `{name, type,
    required: true}` or `{name, type, default}` and compares the list with the fixture (:66-93).
  - `_deviceIds` (:24-45) is the existing, explicit list of deliberate deviations (device IDs
    accepted in place of UUIDs). `Campaign.primary_npc_id` is on it.
- **`fixtures/engine/models.json`**:
  - The case "campaign missing fields" (value `{premise: 5}`) expects four errors, among them
    `{"loc": ["primary_npc_id"], "msg": "Field required", "type": "missing"}`.
  - Every other Campaign case supplies a primary NPC.
  - `client/test/engine/parity_test.dart` runs every case. Its header says the frozen answers are
    changed "by hand only when the engine's behaviour is meant to change". The same rule is in
    `fixtures/engine/README.md`.
- **`fixtures/engine/context.json`** has "load: no npc" and "load: npc has the user role". Both
  campaigns *name* an NPC ID, and both expect `context_character_missing` / "The campaign's
  primary NPC is missing."
- **`campaign_cast.dart`** says it has no parity fixtures (lines 6-8).

### Turn engine, prompt and opening

- **`loadCampaignContext`** (`client/lib/engine/src/context.dart:275-306`) takes `Character?
  user` and `Character? npc`. It throws `TurnContextError.characterMissing` when either is null
  or has the wrong role.
  - `ContextAssembler.assemble` (:119-146) and `_characterLayer` (:150-178) take a non-null
    `Character primaryNpc`.
  - They write "Primary NPC: name\ndescription", then the NPC's public state when
    `campaign.primaryNpcState` is not null.
- **`DeviceTurnEngine`** (`client/lib/services/turns/device_turn_engine.dart`):
  - **`openingContext`** (:78-108): loads both characters and throws when the NPC is null or not
    an NPC (:88-92). It picks the greeting with `chooseCardGreeting(cardGreetings(npc row),
    chosen: campaignOpeningGreeting(row))` and fills its macros. It returns `OpeningContext`
    (`userName`, `npcName` (a required String, :1078-1095), `premise`, `hook`, `cardGreeting`).
  - **`prompt`** (:138-240):
    - It loads `npc` (:154) and `_cast(campaign.id, [user, npc])`.
    - Mechanics are `''` when `narrative || user == null || npc == null` (:175).
    - `storyDetails` iterates `[userCharacterId, primaryNpcId, ...cast]` (:190-195).
    - The opening replaces the last message with `openingInstruction(userName: user!.name,
      npcName: npc!.name)` (:231).
  - **After a turn** (:385-464):
    - `applyTurn(...)` runs.
    - The relationship change is read only when NPC proposals were applied (:425-427).
    - The NPC state row is written with `applied.campaign.primaryNpcState!` when `npcIds` is
      not empty (:449-451).
  - **Helpers:**
    - `_facts` (:608-636) iterates `[userCharacterId, primaryNpcId]`.
    - `_relationship` (:685-695), `_mechanics` (:728-747) and `_relationshipStatus` (:858-885)
      return null when the NPC is null.
    - `_mechanicsStatus` (:887-909) iterates `[user, primaryNpcId, ...cast]` and skips the
      characters it cannot find.
    - `_character(String id)` (:1020-1029) returns null for a missing row.
- **`applyTurn`** (`client/lib/engine/src/turn_resolution.dart:115-146`) applies NPC proposals to
  `campaign.primaryNpcState ?? NpcState.validate({'character_id': campaign.primaryNpcId})` and
  returns the campaign with the new `primary_npc_state`. Proposals it cannot apply go to
  `onSkipped`.
- **`mechanicsInstructions`** (`client/lib/engine/src/turn_mechanics.dart:87-99`) requires
  `npc`. `applyMechanicalProposals` (:162) takes a map from target to character.
- **The opening texts** (`client/lib/services/turns/campaign_opening.dart`):
  - `OpeningSource` is card, generated or template.
  - `openingInstruction` (:27-35) and `templateOpening` (:39-51) both need `npcName`.
  - Direct mode generates when `cardGreeting == null` (`direct_turn_provider.dart:77-99`).
  - Offline mode uses the template (`offline_turn_provider.dart:62-80`).
  - The greeting helpers are in `client/lib/services/characters/card_greetings.dart`:
    `chooseCardGreeting` (:31-42) falls back to the first non-blank greeting, and
    `fillCardMacros` (:47-55) fills the macros.
- **`castText`** (`campaign_cast.dart` ~:101-110) starts "Other NPCs in this campaign, besides
  the primary NPC:" and ends "Proposals of type "npc_state" change only the primary NPC."

### Cast (#246)

- `maxCampaignNpcs = 6` (`client/lib/engine/src/campaign_cast.dart:15`) is the limit on *other*
  NPCs.
- **`CampaignCastService`** (`client/lib/services/campaigns/campaign_cast_service.dart`):
  - **`load`** (:89-124):
    - The primary NPC is looked up by `campaign['primary_npc_id']`. Its name is `''` when it is
      not found.
    - The members come from `additionalNpcIds`.
    - The candidates are saved NPCs that are not already taken.
    - `CampaignCast.isFull` is `members.length >= maxCampaignNpcs`.
  - **`add`** (:130-162):
    - It does nothing for an NPC already listed.
    - It refuses a character that is not an NPC, the primary NPC, and a full cast.
    - It refuses a name clash, checked case-insensitively against the user, the primary and
      each member through `_database.get('characters', id)`. That includes a null primary ID.
    - It writes `additional_npc_ids` with a `_database.put`.
- **`DeviceTurnEngine._cast`** (:756-800) reads up to `maxCampaignNpcs` stored NPCs. It skips
  missing, non-NPC or same-name ones. A name clash at creation would silently drop an NPC from
  the prompt.
- **`campaign_cast_page.dart`** (:72-114, :192-200):
  - The add dialog is in :72-114.
  - The intro reads "The primary NPC[, name,] is in every scene. Other NPCs join…".

### Other readers of `primary_npc_id`

- **`NpcStateService.load`** (`client/lib/services/npc_state/npc_state_service.dart:189-214`)
  throws `_invalid` when the ID is not a non-empty string. `_names` (:217-225) tolerates a
  missing ID. The page shows `NpcStateException.message` in `ErrorText` (`npc_state_page.dart:61,
  90`).
- **`outline_service.dart:638-647`** looks the ID up in a null-tolerant way.
- **The resume list** (`resume_campaign_page.dart:208-290`) shows titles only.
- **`CampaignDeleter`** (`campaign_deleter.dart:18-26`) does not reference it.

### Portable bundles

- **Export** (`client/lib/services/portable/campaign_porter.dart:115-150`): the character set is
  `{user_character_id, primary_npc_id, ...others}`. A missing character throws `BundleException`
  ("cannot be exported: one of its characters is missing"). A null in the set would fail the
  same way.
- **Import** (:295-308) writes `'primary_npc_id': characterIds[source.campaign['primary_npc_id']]`
  and remaps `additional_npc_ids`.
- **Validation** (`client/lib/services/portable/campaign_bundle.dart:461-473`): for both
  `user_character_id` and `primary_npc_id`, it reports a problem when the ID is not a String
  that names a bundled character of the right role. Other NPCs must not equal either main
  character (:489-508).
- **Fixtures:** `fixtures/upgrade/bundles/*` (formats v1, v2, v4) and `fixtures/upgrade/client/*`
  (schemas v2-v5) all have a primary NPC. The doc example `docs/architecture/portable-bundle.md:21`
  shows `primary_npc_id`.

### Tests that construct the creation page

- The tests and the arguments they pass (`campaignStore` and `onCreated` always):
  - `character_onboarding_test.dart`: :50, :159, :229 (`advancedFeatures: false`, which asserts
    only that the flag reaches `CharacterSetupPage`), :256
  - `content_limits_test.dart`: :371, :385
  - `narrative_campaign_characters_test.dart`: :154
  - `narrative_play_test.dart`: :300, :312
  - `opening_greeting_choice_test.dart`: :54
  - `relationship_campaign_test.dart`: :427, :451
- `advanced_features_test.dart:323-327` opens **New campaign** from the home and reads the page's
  `advancedFeatures`.
- **Pattern:** tap **Set up**, then the editor (Advanced on) or a `pickFile` fake (import-only,
  `character_import_only_test.dart:138-196`). Advanced-on app tests use `withAdvancedFeatures()`
  (`client/test/support/advanced_features.dart:8`).
- **Callers with an explicit `primaryNpcId:`**:
  - `campaign_settings_page_test.dart`
  - `campaign_stores_test.dart`
  - `content_limits_test.dart`
  - `narrative_play_test.dart`
  - `relationship_campaign_test.dart`
  - `support/fakes.dart:310`
  - `upgrade_fixture_writer_test.dart:53`
  - `integration_test/first_launch_test.dart:105`

### Docs that describe creation or the primary NPC

- **The creation flow:**
  - `docs/decisions/ADR-013-simple-mode.md` (Decision 3 and Follow-up names #432)
  - `docs/product/user-journeys.md:3-7`
  - `docs/android-device-smoke.md:24-27`
  - `docs/platform-support.md:815`
  - `README.md:36`
- **The primary NPC:**
  - `docs/architecture/domain-contracts.md:32` ("Campaign: … linking one user character, a
    primary NPC …")
  - `docs/architecture/data-model.md:64`
  - `docs/architecture/portable-bundle.md:21`

## Code References

- `client/lib/screens/campaign_creation_page.dart:23-251`: the creation page (both modes today).
- `client/lib/main.dart:176-192`: `_openNewCampaign`.
- `client/lib/screens/character_setup_page.dart:106, 389-406, 435-483`: the import-only step.
- `client/lib/services/campaigns/campaign_store.dart:64-73`: the `createCampaign` contract.
- `client/lib/services/campaigns/local_campaign_store.dart:60-91`: the saved payload.
- `client/lib/services/engine_campaign.dart:13-33, 38-51, 90-104`: the engine view of the row and
  its device keys.
- `client/lib/engine/src/models.dart:1017-1046`: the `Campaign` schema.
- `fixtures/engine/schemas.json:1182-1185`, `fixtures/engine/models.json` ("campaign missing
  fields"), `client/test/engine/schema_parity_test.dart:24-98`: parity.
- `client/lib/engine/src/context.dart:119-178, 275-306`: the prompt's character layer and
  context loading.
- `client/lib/engine/src/turn_resolution.dart:115-146`: `applyTurn`.
- `client/lib/engine/src/turn_mechanics.dart:87-99, 162`: mechanics.
- `client/lib/services/turns/device_turn_engine.dart:78-108, 138-240, 385-464, 608-747, 858-909,
  1020-1095`: turn engine sites.
- `client/lib/services/turns/campaign_opening.dart:27-51`: the opening texts.
- `client/lib/engine/src/campaign_cast.dart:15, ~101-110`: the cast limit and cast text.
- `client/lib/services/campaigns/campaign_cast_service.dart:89-162`: the cast load and add.
- `client/lib/services/npc_state/npc_state_service.dart:189-225`: NPC state.
- `client/lib/services/portable/campaign_porter.dart:115-150, 295-308`,
  `client/lib/services/portable/campaign_bundle.dart:461-508`: bundles.

## Architecture Documentation

- **The campaign row** is the device's own JSON. The engine sees a validated `Campaign` built by
  `loadEngineCampaign`, and device-only features live as extra row keys read by helpers in
  `engine_campaign.dart`.
- **The engine** under `client/lib/engine/src` is a port of the retired backend, held to frozen
  fixtures. Deliberate deviations are listed explicitly in the parity tests (`_deviceIds`), and
  device-only features (cast, mechanics, places, facts) have no backend fixtures.
- **Simple mode** (ADR-013) hides features by an `advancedFeatures` flag passed down from the
  home. It deletes no code, and Advanced-on tests use `withAdvancedFeatures()`.
- **The opening turn** (#325) is played by the turn providers when a campaign with no turns is
  opened: the card greeting, or a generated opening (direct), or the template (offline).

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-11-issue-433-import-only-character-plan.md`: #433 keeps the
  push-and-return contract (`SavedCharacter?`) so that #432 and #436 push the same page. It
  leaves the narrative default to #432 (decision 5).
- `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md`: ADR-013 records
  narrative as the simple-mode default and names #432 as the change.
- `thoughts/shared/plans/2026-12-10-issue-340-setup-flow-into-book-plan.md`: the open-book layout
  of the creation page.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`
- `thoughts/shared/research/2026-12-11-issue-433-import-only-character-research.md`

## Open Questions

1. How should "no primary NPC" be represented: a nullable engine field (which changes two frozen
   fixtures), a sentinel ID, or a stand-in "narrator" character?
2. Does "up to `maxCampaignNpcs` (6)" at creation mean six NPCs in total (main plus five), or the
   main NPC plus six others?
3. Should the other NPCs be written in the same save as the campaign, or added afterwards through
   `CampaignCastService.add`?
4. What happens when an imported NPC's name matches the player character or an earlier NPC, or
   the same card is imported twice?
5. What should the opening texts (generated and template) say with no NPC, and what should the
   cast text and the NPC state page say?
6. What happens to NPC-state and mechanics proposals in a campaign with no primary NPC?
7. Must the bundle format version change for a campaign with no primary NPC?
8. Title edge cases: possessives of names ending in "s", the exact wording for two NPCs, and the
   length limit.
9. Can NPCs be removed from the list before Play, and what are the labels and keys?
