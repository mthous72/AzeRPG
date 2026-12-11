---
date: 2026-12-10T22:45:39-05:00
researcher: mhouston-motzengineering
git_commit: fa57f83b3428764c6d1ee8a732d98f925a410336
branch: feat/issue-413-delete-campaigns
repository: AzeRPG
topic: "Issue #413: delete old campaigns from the resume screen"
tags: [research, codebase, resume-campaign-page, local-database, applyChanges, campaign-porter, storybook-theme, tests]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #413 — delete old campaigns

**Date**: 2026-12-10T22:45:39-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: fa57f83b3428764c6d1ee8a732d98f925a410336 (on `main`, pushed; permalinks: `https://github.com/mthous72/AzeRPG/blob/fa57f83b3428764c6d1ee8a732d98f925a410336/<path>#L<n>`)
**Branch**: feat/issue-413-delete-campaigns
**Repository**: AzeRPG

## Research Question

Issue #413: players can delete a campaign from the resume screen ("Choose a campaign to
continue"). Each campaign tile gets a Delete action (tooltip `Delete <title>`) beside Export,
Outline, Journal and Restore snapshot. A confirmation dialog names the campaign, says it cannot be
undone, and suggests exporting first when export is available. Confirming removes the campaign and
its turns, snapshots, recaps and all engine tables in one transaction. Characters stay. The list
refreshes and a snackbar confirms. Disabled while import/export runs (`idle`). Tests cover row
removal across every campaign table with other campaigns kept, cancel keeps the campaign, and a
failed deletion leaves it intact. Decisions: one campaign at a time; no undo.

## Summary

- **All campaign data lives in one SQLite file** (`azerpg.sqlite3`, schema v6) opened by
  `LocalDatabase` (`client/lib/services/local_database_io.dart`). The only other
  `LocalDatabaseApi` implementation is the test double `MemoryDatabase`
  (`client/test/support/memory_database.dart`). There is no web implementation; `local_database.dart`
  just re-exports the API, IO and repositories files.
- **Campaign-scoped tables** are `turns`, `snapshots`, `recaps` plus `EngineTables.all`
  (`outlines`, `npc_states`, `mechanical_states`, `journal_entries`, `campaign_facts`, `locations`),
  all with an indexed `campaign_id` column. `LocalDatabase._campaignTables`
  (`local_database_io.dart:101-106`) lists exactly these. The `campaigns` row itself is keyed by
  `id` and has no `campaign_id` column.
- **`applyChanges(LocalChanges)`** (`local_database_io.dart:531-553`) runs in one
  `database.transaction`: for each `clearedCampaigns` id it deletes from every `_campaignTables`
  table by `campaign_id`, then deletes each `deletedRows` entry by `id`, then inserts `rows`, then
  `settings`. `LocalChanges(clearedCampaigns: {id}, deletedRows: [(table: 'campaigns', id: id)])`
  therefore expresses a full campaign delete in one transaction with existing code.
  `MemoryDatabase.applyChanges` mirrors this and has `failNextChanges` to simulate a failure.
- **Settings-table leftovers keyed by campaign id** exist: `campaign_history_<id>` and
  `campaign_pending_<id>` (conversation cache), `director_mode:<id>`, and the `campaign_list` cache
  (a JSON list of `{id,title}`). `LocalDatabaseApi` has no setting-delete operation, and
  `LocalChanges.settings` only inserts/replaces.
- **Resume page** (`client/lib/screens/resume_campaign_page.dart`) loads via
  `CampaignStore.listCampaigns()` and saves the result to `CampaignListCache`; it falls back to the
  cache (offline) on failure. Per-tile buttons are built in `_tile()` (`:315-363`); only Export
  uses `idle`. Neither `CampaignStore` nor `CampaignRepository` has a delete method; adding one to
  `CampaignStore` touches `LocalCampaignStore` and `FakeCampaignStore` (test fakes).

## Detailed Findings

### 1. The device database (`client/lib/services/local_database_io.dart`)

- `LocalDatabase implements LocalDatabaseApi` (`:13`). Tables created in `onCreate`
  (`:25-41`): `characters`, `campaigns`, `turns`, `snapshots`, `settings`, `schema_meta`, `recaps`
  (`_createRecaps`, `:118-119`), and the engine tables (`_createEngineTables`, `:108-115`, each
  `(id, campaign_id, payload, updated_at)` with index `<table>_campaign_id`).
- `campaigns` and `characters`: `(id TEXT PRIMARY KEY, payload, updated_at)` — no `campaign_id`
  column (`:27-29`).
- `schemaVersion = 6` (`:98`). `_campaignTables` (`:100-106`), doc comment: "The tables a
  campaign's rows are deleted from when it is replaced."
- `_row()` (`:403-409`) fills `campaign_id` from `payload['campaign_id']`. Recap rows use the
  campaign id as their row `id` and carry `campaign_id` in the payload
  (`local_repositories.dart:127-136`).
- `put`, `list`, `get`, `listCampaignItems`, `putSetting`, `getSetting` (`:398-461`).
- `restoreCampaignTo` (`:463-529`) is the other multi-table, single-transaction operation.
- `applyChanges` (`:531-553`): early return if `changes.isEmpty`; then one transaction:
  1. `clearedCampaigns` → `txn.delete(table, where: 'campaign_id = ?')` for each `_campaignTables`
     table (`:535-540`)
  2. `deletedRows` → `txn.delete(row.table, where: 'id = ?')` (`:541-543`)
  3. `rows` → insert/replace (`:544-547`)
  4. `settings` → insert/replace into `settings` (`:548-551`)
- `databaseFile()` / `checkTestFolder()` (`:139-204`): under `flutter test`, opening the real DB
  outside the temp folder throws `StateError` telling the test to call `useIsolatedAppStorage()`.

### 2. The API and `LocalChanges` (`client/lib/services/local_database_api.dart`)

- `LocalDatabaseApi` (`:6-32`): `close, put, list, get, listCampaignItems, putSetting,
  getSetting, restoreCampaignTo, applyChanges`. No delete-row or delete-setting method.
- `LocalChanges` (`:38-64`): `clearedCampaigns` (Set<String>), `deletedRows`
  (List<({String table, String id})>), `rows`, `settings`; doc says deletions of cleared campaigns
  come first, then `deletedRows`, then `rows`. `isEmpty` getter.
- `EngineTables` (`:69-97`): constants and `all`.

### 3. The test double (`client/test/support/memory_database.dart`)

- `MemoryDatabase implements LocalDatabaseApi` (`:8`): `tables` map of maps, `settings` map.
- `failNextChanges` (`:12-13`) makes the next `applyChanges` throw `StateError('disk full')` before
  any change (`:105-109`).
- `applyChanges` (`:104-130`) clears `['turns','snapshots','recaps', ...EngineTables.all]` by
  `row['campaign_id']` — its own literal list, not `_campaignTables` (which is private) — then
  `deletedRows`, `rows`, `settings`.

### 4. Where `clearedCampaigns` / `deletedRows` are used today

- `CampaignPorter.apply` (`client/lib/services/portable/campaign_porter.dart`): an
  `ImportChoice.replace` adds the campaign id to `cleared` (`:309`), and the campaign row is
  re-inserted via `rows` (`:308`). Single call `_database.applyChanges(LocalChanges(clearedCampaigns:
  cleared, rows: rows, settings: settings))` (`:381-385`). The doc
  `docs/architecture/portable-bundle.md:148` describes Replace as deleting "turns, snapshots, recap
  and engine state", then saving.
- `PlaceEditor` (`client/lib/services/places/place_editor.dart:115`) uses `deletedRows` for
  `locations` rows.
- Tests: `client/test/engine_state_store_test.dart:579-596` ("replacing a campaign deletes its
  engine state": every `EngineTables.all` table empty for the campaign, other campaign's NPC state
  kept), `:598-615` (deletes before puts), `:618-634` (device-only: a failed change deletes nothing,
  forced by inserting into `no_such_table`). These run in a loop over
  `{'device database': LocalDatabase.open, 'test double': () async => MemoryDatabase()}`
  (`:92-97`). `client/test/campaign_portability_test.dart:960-977` ("applies changes in one
  transaction" on the real DB, same `no_such_table` trick).

### 5. Repositories and the campaign store

- `CampaignRepository` (`client/lib/services/local_repositories.dart:8-11`): `save`, `list`
  only. `LocalCampaignRepository` (`:30-40`) uses `put/list('campaigns')`.
- `CampaignStore` (`client/lib/services/campaigns/campaign_store.dart:52-95`): `listCampaigns`,
  `createCampaign`, `previewCharacter`, `saveCharacter`, `listSnapshots`, `restoreSnapshot`. No
  delete. Failures are `CampaignApiException`.
- `LocalCampaignStore` (`client/lib/services/campaigns/local_campaign_store.dart`): built from
  repositories (`:17-28`) or `LocalCampaignStore.fromDatabase(database)` (`:32-39`); it does not
  keep the `LocalDatabaseApi` itself (only repositories). `restoreSnapshot` (`:133-148`) delegates
  to `SnapshotRepository.restoreTo` → `database.restoreCampaignTo`.
- `AppServices` (`client/lib/services/app_services.dart`): one `database`; `campaignStore`
  (`:103-104`), `campaignPorter = CampaignPorter(database)` (`:152`), `cache` (`:77-78`).
- `main.dart:199-218` `_openResume` passes `campaignStore`, `cache`, `porter`, `outlines`,
  `journal`, etc. to `ResumeCampaignPage`. `main.dart:158` calls
  `CampaignListCache(services.cache).remember(campaign)` after creating a campaign.
- Implementers of `CampaignStore`: `LocalCampaignStore`; test `FakeCampaignStore`
  (`client/test/support/fakes.dart:338-383`, every call throws `UnimplementedError`) and its
  subclasses: `DatabaseCampaignApi` (`campaign_portability_page_test.dart:18-27`, lists from a
  `MemoryDatabase`), `OfflineCampaignApi` and `_ListedCampaigns` (`resume_campaign_page_test.dart`),
  `_UnreachableStore` (journal_test, outline_review_page_test), `_ListedCampaigns`
  (local_cache_test), `_SnapshotStore` (snapshot_restore_page_test), `FakeCharacterStore`.
- Implementers of `CampaignRepository`: `LocalCampaignRepository`, test
  `MemoryCampaignRepository` (`fakes.dart:40-48`, used by 6 test files).

### 6. Other data keyed by campaign id

| Where | Key / shape | Source |
|---|---|---|
| settings table (via `LocalCacheStore`) | `campaign_history_<id>`, `campaign_pending_<id>` | `services/conversation/conversation_cache.dart:63-64` |
| settings table | `director_mode:<id>` (bool) | `services/settings/director_mode_store.dart:20` |
| settings table | `campaign_list` — JSON list of `{id,title}` | `services/local_cache.dart:53-91` (`CampaignListCache.key`, `save`, `load`, `remember`) |
| campaign row payload | `user_character_id`, `primary_npc_id`, `additional_npc_ids` → `characters` | `local_campaign_store.dart:72-88`, `engine_campaign.dart:38` |
| `turn_events` setting | redacted diagnostic records (request id, model, counts) — no campaign rows | `services/crash/turn_events.dart` |

- `LocalCacheStore.forDevice` → `DatabaseCacheStore` writes to the settings table
  (`local_cache.dart:13-33`); `SecureStorageCacheStore` is for tests/tools only.
- Secure storage holds only `openrouter_api_key` (`secure_key_store.dart:15`). No files on disk
  per campaign (only the export save dialog writes files). No "last played campaign" pointer exists.
- In-memory: `TurnStreamClient._attempts` is keyed by turn id (`turn_stream_client.dart:100`),
  not campaign. No other per-campaign in-memory caches in services.
- Characters live in `characters`, independent of campaigns; `npc_states` /
  `mechanical_states` rows (campaign-scoped) refer to characters by `character_id`.

### 7. Resume screen (`client/lib/screens/resume_campaign_page.dart`)

- Constructor (`:34-51`): `campaignStore`, `streamClient`, `cache` required; `porter` (null hides
  import/export), `outlines`, `journal`, etc. optional; `pickBundle`, `saveBundle` test hooks.
- State (`:103-109`): `_campaigns`, `_loading`, `_offline`, `_working`.
- `_load()` (`:117-144`): `listCampaigns()` → `_campaignList.save(...)` → setState; on error loads
  `CampaignListCache` and sets `_offline = true` ("Could not load campaigns from this device —
  showing the last saved list").
- `_show` → `context.showMessage` (`:146`). `_whileWorking` (`:148-155`) toggles `_working`.
- `_export` (`:185-209`): wraps in `_whileWorking`; snackbar `Exported "<title>".`.
- `_import` (`:211-260`): plan → optional `ImportConflictDialog` via `showDialog` → apply in
  `_whileWorking`; failure message "The import failed and nothing was changed. Try again.";
  `await _load()` after success (`:259`).
- `build` (`:262-313`): `portable = widget.porter != null`; `idle = !_loading && !_working`.
  App-bar actions: Import campaigns, Export all campaigns (both `idle`-gated), Refresh campaigns.
  Footer while `_working`: `LinearProgressIndicator(semanticsLabel: 'Exporting or importing')`.
  Right page lists `_tile(campaign, idle)`.
- `_tile` (`:315-363`): `ListTile` with trailing `Row` of `IconButton`s: `Export <title>`
  (`Icons.save_alt`, `idle`-gated, only with porter), `Outline of <title>`
  (`Icons.account_tree_outlined`, only with outlines), `Journal of <title>`
  (`Icons.menu_book_outlined`, only with journal), `Restore snapshot` (`Icons.history`, always,
  not title-qualified). Tap opens `ConversationPage`. Outline/Journal/Restore are not `idle`-gated.
- `ImportConflictDialog` (`:365-452`): an `AlertDialog` with `TextButton('Cancel')` and
  `FilledButton('Import')`.

### 8. Dialog / snackbar conventions

- `docs/design/storybook-theme.md:40-41`: dialogs get the parchment look from `dialogTheme`;
  snack bars from `snackBarTheme`; "Don't style them per screen; show results with
  `context.showMessage`". `:36`: results of actions are snack bars; `footer:` is for status/progress.
- `storybookTheme()` `_theme` (`client/lib/theme/storybook_theme.dart:88-150`): `dialogTheme`
  (`:95-101`), `snackBarTheme` (`:138-150`). Scheme `error` = vermilion `0xFFA3200F` (light,
  `:199`), `0xFFFFB4A8` (dark, `:239`).
- `context.showMessage` (`client/lib/screens/widgets/messages.dart:4-11`) hides the current
  snackbar first. `ErrorText` uses `colorScheme.error`.
- Existing confirmation dialogs: `showDialog<bool>` + `AlertDialog` with a title question and
  `Navigator.pop(false/true)`:
  - `campaign_cast_page.dart:126-148` "Remove <name>?" — Keep / Remove (both `TextButton`), body
    says the character stays on the device.
  - `crash_reports_page.dart:40-58` "Clear crash reports?" — Keep / Clear.
  - `widgets/place_edit_dialogs.dart:440-458` `confirmRemovePlace` — Keep / Remove, key
    `remove-confirm`; `:420-438` merge — Cancel / `FilledButton` (key `merge-confirm`).
  - `snapshot_restore_page.dart:33-55` "Restore snapshot?" — Cancel / `FilledButton('Restore')`.
  - No existing button in `lib/` is styled with `colorScheme.error`; "Delete key" in
    `openrouter_settings_page.dart:140-143` is a plain `TextButton` with no confirmation.
  - Icons used for delete/clear elsewhere: `Icons.delete_outline` (crash reports, turn events).

### 9. Campaign settings page as an alternative entry point

- `CampaignSettingsPage` (`client/lib/screens/campaign_settings_page.dart:21-44`) edits the
  **default** prompt settings new campaigns copy; it is not per-campaign and has no campaign id.
  Per-campaign settings (play style, content limits, model) are changed from the play screen
  (`ConversationPage`). So there is no existing per-campaign settings page to host a delete action.

### 10. Tests and helpers

- `client/test/support/app_storage.dart`: `useIsolatedAppStorage({perTest, prefix})` points
  `path_provider` at a temp folder, closes DBs and deletes it afterwards; required for any test
  calling `LocalDatabase.open()`.
- `client/test/support/fakes.dart`: `MemoryStorage` (`:51`), `FakeCampaignStore` (`:338`),
  `MemoryCampaignRepository` (`:40`), `RecoveryProvider`.
- `client/test/campaign_portability_test.dart:46-75` `seedCampaign(db, id, {turns, prefix,
  title})` seeds characters, campaign, turns, snapshots, recap; `:82+` `seedEngineState(db, id)`
  adds outlines, NPC state, mechanical state, journal, facts. Both take any `LocalDatabaseApi`.
- `client/test/resume_campaign_page_test.dart`: finds tile buttons by tooltip
  (`find.byTooltip('Restore snapshot')`, `:87`, `:215-219`); the "book" group checks the app-bar
  actions list `['Import campaigns','Export all campaigns','Refresh campaigns']` (`:98-102`) and
  that they are disabled while exporting (`:139-179`, via a `Completer` in `saveBundle`); the phone
  layout test (`:181-230`) checks no overflow with porter/outlines/journal tiles at 2x text.
- `client/test/campaign_portability_page_test.dart`: pumps the page with `DatabaseCampaignApi
  (MemoryDatabase)` + `CampaignPorter(device)`; taps `Export Marsh Lights`; checks
  `find.text('Exported "Marsh Lights".')`, `find.byType(AlertDialog)`, cancel compares
  `jsonEncode(device.tables)` before/after.
- `client/test/local_cache_test.dart`: real DB via `useIsolatedAppStorage(perTest: true)`;
  `CampaignListCache` tests.
- Local gate: `pwsh tools/check.ps1` (pub get, dart format, flutter analyze, flutter test, with
  APPDATA decoy checks, #391).

## Code References

- `client/lib/services/local_database_io.dart:100-106` — `_campaignTables`
- `client/lib/services/local_database_io.dart:531-553` — `applyChanges` transaction
- `client/lib/services/local_database_api.dart:38-64` — `LocalChanges`
- `client/lib/services/local_database_api.dart:69-97` — `EngineTables`
- `client/test/support/memory_database.dart:104-130` — test double `applyChanges`, `failNextChanges`
- `client/lib/services/portable/campaign_porter.dart:309,381-385` — replace uses `clearedCampaigns`
- `client/lib/services/local_repositories.dart:8-40` — `CampaignRepository`
- `client/lib/services/campaigns/campaign_store.dart:52-95` — `CampaignStore`
- `client/lib/services/campaigns/local_campaign_store.dart:32-39` — `fromDatabase`
- `client/lib/screens/resume_campaign_page.dart:117-144,262-363` — load, build, `_tile`
- `client/lib/services/local_cache.dart:53-91` — `CampaignListCache`
- `client/lib/services/conversation/conversation_cache.dart:63-64` — per-campaign cache keys
- `client/lib/services/settings/director_mode_store.dart:20` — `director_mode:<id>`
- `client/lib/theme/storybook_theme.dart:95-101,138-150` — dialog / snackbar themes
- `client/test/engine_state_store_test.dart:92-97,579-634` — dual-database tests of `applyChanges`
- `client/test/support/fakes.dart:40-48,338-383` — `MemoryCampaignRepository`, `FakeCampaignStore`

## Architecture Documentation

- Every multi-row write that must be atomic goes through one of two `LocalDatabaseApi` methods
  that wrap a `database.transaction`: `restoreCampaignTo` and `applyChanges`. Services build a
  `LocalChanges` value and hand it over (porter, place editor).
- Screens talk to `CampaignStore` / services, not to `LocalDatabaseApi` directly; the resume page
  receives the porter (which holds the database) and the campaign store.
- Behaviour shared by the real DB and the test double is tested by running the same test body
  against both (`engine_state_store_test.dart`); atomic-failure tests on the real DB force a
  failure with a row for `no_such_table`; the double uses `failNextChanges`.
- Destructive confirmations use `showDialog<bool>` + `AlertDialog`; themes come from
  `storybookTheme`; results go through `context.showMessage`.

## Historical Context (from thoughts/)

- No prior research or plan mentions campaign deletion. Related docs:
  `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md` (theme),
  `thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md` (resume page
  in the open book), `thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md`
  (test isolation behind `useIsolatedAppStorage`).
- `docs/architecture/data-model.md:26-41` documents the tables; `docs/product/user-journeys.md:24-33`
  "Recover a campaign" journey lists what opens from the resume row.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`

## Open Questions

1. Settings rows keyed by the campaign (`campaign_history_<id>`, `campaign_pending_<id>`,
   `director_mode:<id>`) — should deletion remove them too? `LocalChanges`/`LocalDatabaseApi`
   have no setting-delete; doing it in the same transaction needs a new field (e.g. deleted
   settings keys) in both `LocalDatabase` and `MemoryDatabase`.
2. Should the `campaign_list` cache be updated as part of the delete, or is the `_load()` refresh
   (which re-saves it on success) enough? If `listCampaigns` fails after a delete, the offline
   fallback would show the stale cached entry.
3. Where should the delete live: a new `CampaignStore.deleteCampaign(id)` (touches
   `LocalCampaignStore` — which has no database handle, only repositories — and `FakeCampaignStore`),
   a `CampaignRepository.delete`, or a method on `CampaignPorter` / a new service holding the
   database?
4. Should Delete appear in offline-fallback mode (`_offline == true`, list from cache), and with
   no porter (porter null hides export; the issue says the dialog suggests export only "if export
   is available")?
5. Destructive button styling: the ticket notes say `colorScheme.error`, but no button in the app
   uses it yet and `docs/design/storybook-theme.md` says not to style dialogs per screen. Confirm a
   per-button error colour (e.g. `FilledButton` with `colorScheme.error`) is acceptable, and the
   Cancel label ("Cancel" vs the "Keep" used by other removal dialogs).
6. Is the Delete icon `Icons.delete_outline` (used by crash reports / turn events), and should
   Outline/Journal/Restore stay non-`idle`-gated while only Export and Delete are gated?
7. Five icon buttons per tile at phone width with 2x text — the existing phone layout test
   (`resume_campaign_page_test.dart:181-230`) should keep passing; whether layout changes are
   needed is unverified.
8. `docs/architecture/data-model.md` / `docs/product/user-journeys.md` — update them to mention
   deletion?
