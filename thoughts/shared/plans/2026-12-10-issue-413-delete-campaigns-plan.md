---
date: 2026-12-10
planner: mhouston-motzengineering
git_commit: fa57f83b3428764c6d1ee8a732d98f925a410336
branch: feat/issue-413-delete-campaigns
repository: AzeRPG
issue: "#413 feat: delete old campaigns"
research: thoughts/shared/research/2026-12-10-issue-413-delete-campaigns-research.md
status: draft
---

# Delete old campaigns (#413) Implementation Plan

## Overview

Players can delete a campaign from the resume screen ("Choose a campaign to continue"). Each
campaign tile gets a Delete button (tooltip `Delete <title>`). A confirmation dialog names the
campaign, says the deletion cannot be undone, and suggests exporting first when export is
available. Confirming deletes the campaign row and all of its turns, snapshots, recap, engine
tables and per-campaign settings in one transaction. Characters stay. The list refreshes and a
snackbar confirms. You can delete one campaign at a time. There is no undo and no "recently
deleted" list.

## Current State Analysis

- All campaign data is in one SQLite file. `LocalDatabase.applyChanges`
  (`client/lib/services/local_database_io.dart:531-553`) already runs one transaction that
  deletes a campaign's rows from every `_campaignTables` table (`turns`, `snapshots`, `recaps`,
  `EngineTables.all`; `:101-106`) for each `clearedCampaigns` id, then deletes each `deletedRows`
  entry by `id`. So `LocalChanges(clearedCampaigns: {id}, deletedRows: [(table: 'campaigns', id: id)])`
  can already express "delete everything in the campaign's tables, then the campaign row".
- `LocalChanges` (`client/lib/services/local_database_api.dart:38-64`) can insert or replace
  settings, but it cannot delete them. Some settings rows are keyed by campaign id:
  `campaign_history_<id>` and `campaign_pending_<id>` (`services/conversation/conversation_cache.dart:63-64`,
  private getters), `director_mode:<id>` (`services/settings/director_mode_store.dart:20`, public
  static `key`), and the `campaign_list` cache (`services/local_cache.dart:53-91`).
- The test double `MemoryDatabase` (`client/test/support/memory_database.dart:104-130`) mirrors
  `applyChanges`. Its `failNextChanges` makes the next call throw before it changes anything.
- `CampaignStore` / `LocalCampaignStore` have no delete method. `LocalCampaignStore` keeps only
  repositories, not the database. Many test fakes extend `FakeCampaignStore`.
- The resume page (`client/lib/screens/resume_campaign_page.dart`) builds the tile buttons in
  `_tile` (`:315-363`). Only Export checks `idle` (`!_loading && !_working`). `_whileWorking`
  (`:148-155`) shows the footer progress bar. `_load()` (`:117-144`) re-saves the
  `campaign_list` cache when it succeeds and reads it when it fails.
- Services that write through the database build a `LocalChanges` and hand it to
  `applyChanges`: `CampaignPorter` and `PlaceEditor` (`services/places/place_editor.dart:43-50`)
  both do this.

## Desired End State

- The `campaigns` table has no row for a deleted campaign. No campaign-scoped table has a row
  with its `campaign_id`. The settings `campaign_history_<id>`, `campaign_pending_<id>` and
  `director_mode:<id>` are gone. The `campaign_list` cache does not list the campaign.
- Characters and other campaigns are unchanged.
- If the transaction fails, nothing changes. The page shows an error snackbar and the campaign
  stays in the list.
- Cancelling the dialog changes nothing.
- `pwsh tools/check.ps1` passes.

### Key Discoveries

- `applyChanges` order (cleared campaigns → deleted rows → rows → settings) lets one call do
  the whole delete: `local_database_io.dart:534-552`.
- Recap rows use the campaign id as their row `id` and carry `campaign_id`, so clearing by
  `campaign_id` covers them (`local_repositories.dart:127-136`).
- Real-database atomicity tests force a failure with a row for `no_such_table`
  (`engine_state_store_test.dart:618-634`). The double uses `failNextChanges`.
- Tests run the same body against both databases with a loop
  (`engine_state_store_test.dart:91-97`) under `useIsolatedAppStorage(perTest: true, ...)`.
- `seedCampaign` / `seedEngineState` (`campaign_portability_test.dart:46-75, 82+`) seed every
  campaign table for any `LocalDatabaseApi`. `resume_campaign_page_test.dart` already imports
  `seedCampaign`.
- Confirmation dialog pattern: `showDialog<bool>` + `AlertDialog`, `Navigator.pop(true/false)`
  (`snapshot_restore_page.dart:33-55`, `place_edit_dialogs.dart:440-458` with key `remove-confirm`).

## What We're NOT Doing

- Deleting several campaigns at once, or a multi-select mode.
- Undo, a "recently deleted" list, or soft delete.
- Deleting characters, even ones only that campaign used.
- A Delete action anywhere other than the resume screen. There is no per-campaign settings page
  to put one on.
- Changing which existing tile buttons check `idle` (Outline, Journal, Restore snapshot).
- Changing the schema or adding a migration. `deletedSettings` is a new API field, not a new
  column.
- Cleaning up orphaned settings left by campaigns that were removed before this change.

## Implementation Approach

1. Add a `deletedSettings` field to `LocalChanges`, implemented in both databases.
2. Add a small `CampaignDeleter` service that holds the database (like `PlaceEditor` does)
   and makes one `applyChanges` call.
3. Wire it into `ResumeCampaignPage` as an optional `deleter` (null hides Delete), the same way
   `porter` works, and pass `AppServices.campaignDeleter` from `main.dart`.

---

## Phase 1: Atomic campaign deletion in the data layer

### Overview

Add settings deletion to `LocalChanges`, and add a `CampaignDeleter` service that deletes one
campaign in one transaction.

### Changes Required

#### 1. `LocalChanges.deletedSettings`

**File**: `client/lib/services/local_database_api.dart`
**Changes**: Add the field, and include it in `isEmpty` and the class doc.

```dart
  const LocalChanges({
    this.clearedCampaigns = const {},
    this.deletedRows = const [],
    this.rows = const [],
    this.settings = const {},
    this.deletedSettings = const {},
  });

  /// Settings keys to delete, before [settings] are saved.
  final Set<String> deletedSettings;

  bool get isEmpty =>
      clearedCampaigns.isEmpty &&
      deletedRows.isEmpty &&
      rows.isEmpty &&
      settings.isEmpty &&
      deletedSettings.isEmpty;
```

Order inside the transaction: cleared campaigns → deleted rows → rows → **deleted settings** →
settings. Then a caller can delete a key and write it again in the same change, and the write
wins.

#### 2. Device database

**File**: `client/lib/services/local_database_io.dart`
**Changes**: In `applyChanges`, before the `settings` loop:

```dart
      for (final key in changes.deletedSettings) {
        await txn.delete('settings', where: 'key = ?', whereArgs: [key]);
      }
```

Also change the `_campaignTables` doc comment from "when it is replaced" to "when it is
replaced or deleted".

#### 3. Test double

**File**: `client/test/support/memory_database.dart`
**Changes**: In `applyChanges`, before the settings loop:
`for (final key in changes.deletedSettings) { settings.remove(key); }`

#### 4. Public settings-key helpers

**File**: `client/lib/services/conversation/conversation_cache.dart`
**Changes**: Add `static String historyKey(String campaignId) => 'campaign_history_$campaignId';`
and `static String pendingKey(String campaignId) => 'campaign_pending_$campaignId';`. Make the
private getters call them, so the key format lives in one place. `DirectorModeStore.key` already
exists.

#### 5. `CampaignDeleter`

**File**: `client/lib/services/campaigns/campaign_deleter.dart` (new)

```dart
import '../conversation/conversation_cache.dart';
import '../local_database.dart';
import '../settings/director_mode_store.dart';

/// Deletes a campaign from this device for good (#413): its row, turns,
/// snapshots, recap, engine state and the settings kept for it, in one
/// transaction. Its characters stay; other campaigns may use them.
class CampaignDeleter {
  CampaignDeleter(this._database);

  final LocalDatabaseApi _database;

  /// Deletes campaign [campaignId]: all of it, or, if that fails, none.
  Future<void> delete(String campaignId) => _database.applyChanges(LocalChanges(
        clearedCampaigns: {campaignId},
        deletedRows: [(table: 'campaigns', id: campaignId)],
        deletedSettings: {
          ConversationCache.historyKey(campaignId),
          ConversationCache.pendingKey(campaignId),
          DirectorModeStore.key(campaignId),
        },
      ));
}
```

(The implementer should confirm the import paths and that `DirectorModeStore` is the class
name in `director_mode_store.dart`. If a helper import creates a cycle, inline the key strings
and add a comment that points to their source.)

#### 6. `AppServices`

**File**: `client/lib/services/app_services.dart`
**Changes**: Next to `campaignPorter` (`:151-152`):

```dart
  /// Deletes campaigns from this device.
  late final CampaignDeleter campaignDeleter = CampaignDeleter(database);
```

#### 7. Tests

**File**: `client/test/campaign_deleter_test.dart` (new)

Call `useIsolatedAppStorage(perTest: true, prefix: 'azerpg-campaign-deleter')`. Loop over
`{'device database': LocalDatabase.open, 'test double': () async => MemoryDatabase()}`, the same
way `engine_state_store_test.dart:91-97` does. Seed with `seedCampaign` + `seedEngineState`
(imported from `campaign_portability_test.dart`), add a `locations` row with
`EngineStateStore.saveLocation`, and add the three settings for `c1`. Seed `c2` the same way.

- **deletes every row of the campaign and keeps the other**: after `delete('c1')`,
  `get('campaigns','c1')` is null. `listCampaignItems(table,'c1')` is empty for `turns`,
  `snapshots`, `recaps` and every `EngineTables.all` table. The three settings for `c1` are null.
  Every table still has `c2`'s rows, `c2`'s settings are intact, and `characters` still has
  `c1-pc` and `c1-npc`.
- **a failed delete changes nothing**:
  - On the test double, set `failNextChanges = true`, expect `delete('c1')` to throw, then check
    that `c1`'s rows and settings are all there.
  - On the device database only, the deleter cannot be made to fail. Test `applyChanges`
    directly instead, with the same `clearedCampaigns`/`deletedRows`/`deletedSettings` plus a
    row for `no_such_table`. Expect it to throw and `c1` to be intact. This proves the delete
    shares the transaction.
- **deleted settings are removed before settings are saved**: run
  `applyChanges(LocalChanges(deletedSettings: {'k'}, settings: {'k': 'v'}))` on both databases
  and expect `getSetting('k') == 'v'`. Also check that a delete of a missing key passes without
  error.

### Success Criteria

#### Automated Verification

- [x] `flutter pub get` in `client/` (fresh worktree), then `pwsh tools/check.ps1` from the
      worktree root passes (format, analyze, test).
- [x] `flutter test test/campaign_deleter_test.dart` passes against both databases.
- [x] Existing `engine_state_store_test.dart` and `campaign_portability_test.dart` still pass.

#### Manual Verification

- [ ] None for this phase (no UI yet).

**Implementation Note**: After this phase passes automated verification, go straight to Phase 2.
There is nothing to check by hand.

---

## Phase 2: Delete on the resume screen

### Overview

Add the Delete button, the confirmation dialog, the delete flow, and the cache update.

### Changes Required

#### 1. `CampaignListCache.forget`

**File**: `client/lib/services/local_cache.dart`
**Changes**:

```dart
  /// Takes campaign [campaignId] off the cached list. A cache that cannot
  /// be written is ignored: the list is only a cache.
  Future<void> forget(String campaignId) async {
    try {
      final campaigns = await load();
      await save([for (final c in campaigns) if (c.id != campaignId) c]);
    } catch (_) {/* The list is only a cache. */}
  }
```

#### 2. Resume page

**File**: `client/lib/screens/resume_campaign_page.dart`
**Changes**:

- New optional constructor field: `this.deleter`, `final CampaignDeleter? deleter;`. Doc
  comment: "Deletes campaigns. Null hides Delete."
- `_delete(CampaignSummary campaign)`:

```dart
  Future<void> _delete(CampaignSummary campaign) async {
    final deleter = widget.deleter;
    if (deleter == null) return;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => DeleteCampaignDialog(
            title: campaign.title, canExport: widget.porter != null));
    if (confirmed != true || !mounted) return;
    final deleted = await _whileWorking(() async {
      try {
        await deleter.delete(campaign.id);
        await _campaignList.forget(campaign.id);
        if (mounted) _show('Deleted "${campaign.title}".');
        return true;
      } catch (_) {
        if (mounted) {
          _show('Could not delete "${campaign.title}". Nothing was changed. '
              'Try again.');
        }
        return false;
      }
    });
    if (deleted && mounted) await _load();
  }
```

- In `_tile`, add this as the last button, after Restore snapshot, so the destructive action is
  at the end:

```dart
        if (widget.deleter != null)
          IconButton(
              tooltip: 'Delete ${campaign.title}',
              icon: const Icon(Icons.delete_outline),
              onPressed: idle ? () => _delete(campaign) : null),
```

- Change the footer progress bar `semanticsLabel` from `'Exporting or importing'` to
  `'Working on campaigns'`, because it now covers deletion too. No test refers to the old text.
- `DeleteCampaignDialog` (new public widget in the same file, next to `ImportConflictDialog`):

```dart
/// Asks whether to delete a campaign for good. Pops true to delete.
class DeleteCampaignDialog extends StatelessWidget {
  const DeleteCampaignDialog(
      {required this.title, required this.canExport, super.key});

  final String title;

  /// Whether to suggest exporting first.
  final bool canExport;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text('Delete "$title"?'),
      content: Text([
        'This deletes the campaign and its turns, snapshots, journal, '
            'outline and places from this device. It cannot be undone.',
        'Its characters stay on this device.',
        if (canExport) 'To keep a copy, export it first.',
      ].join(' ')),
      actions: [
        TextButton(
            key: const Key('delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel')),
        FilledButton(
            key: const Key('delete-confirm'),
            style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete')),
      ],
    );
  }
}
```

#### 3. Wiring

**File**: `client/lib/main.dart`
**Changes**: In `_openResume` (`:199-218`), add `deleter: services.campaignDeleter,`.

#### 4. Widget tests

**File**: `client/test/resume_campaign_page_test.dart`
**Changes**: Add a `group('delete', ...)`. Use a `MemoryDatabase` device seeded with
`seedCampaign(device, 'c1', title: 'Marsh Lights')` and `seedCampaign(device, 'c2', title: 'Ash Road')`,
plus a store that lists from the device. Reuse the `DatabaseCampaignApi` pattern from
`campaign_portability_page_test.dart:18-27`: either move it to `test/support/fakes.dart` or add
a local `_DeviceCampaigns extends FakeCampaignStore` whose `listCampaigns` reads
`device.list('campaigns')`. Wrap seeding in `tester.runAsync`, as the existing export test does.

- **shows Delete only with a deleter**: there is no `Delete Marsh Lights` tooltip without a
  deleter, and there is one with a deleter.
- **confirming deletes the campaign, refreshes the list and confirms**: tap
  `find.byTooltip('Delete Marsh Lights')`. Check that the dialog shows `Delete "Marsh Lights"?`,
  the "cannot be undone" text and the export hint (with porter). Tap `delete-confirm` and settle.
  Then `find.text('Marsh Lights')` finds nothing, `find.text('Ash Road')` finds one, and
  `find.text('Deleted "Marsh Lights".')` finds one. `device.tables['campaigns']` has no `c1`,
  `device.tables['turns']` has no `c1` rows, and the `characters` rows for `c1` remain.
- **no export hint without a porter**: with deleter and no porter, the dialog does not contain
  "export it first".
- **cancel keeps the campaign**: save `jsonEncode(device.tables)` and `device.settings`, tap
  Delete, then `delete-cancel`. Check both are unchanged and the tile is still shown.
- **a failed delete keeps the campaign**: set `device.failNextChanges = true`, then confirm.
  Check the error snackbar text, that the tile is still shown, and that `device.tables` is
  unchanged.
- **Delete is disabled while working**: reuse the export `Completer` pattern (`:139-179`). While
  the export is pending, the `Delete Marsh Lights` `IconButton.onPressed` is null.
- **the cached list forgets the campaign**: use a `SecureStorageCacheStore(MemoryStorage())`
  cache. After deleting, `storage.values['campaign_list']` does not contain `c1`.
- **phone layout**: pass `deleter: CampaignDeleter(database)` in the existing
  "a phone at large text shows one page" test (`:181-230`). It must still report no exception
  and still reach and tap Restore snapshot. Also scroll to and find the `Delete <last title>`
  tooltip.

**File**: `client/test/local_cache_test.dart`
**Changes**: Add one test. `forget` removes only the given id, and does nothing when the cache
is empty.

### Success Criteria

#### Automated Verification

- [x] `pwsh tools/check.ps1` passes from the worktree root.
- [x] `flutter test test/resume_campaign_page_test.dart test/local_cache_test.dart test/campaign_portability_page_test.dart` passes.

#### Manual Verification

- [ ] On desktop (`flutter run -d windows`), open Resume campaign. Each tile shows a trash icon
      with tooltip `Delete <title>`.
- [ ] Clicking it opens a parchment-themed dialog that names the campaign, says it cannot be
      undone, and suggests exporting. Delete is shown in the error (vermilion) colour and is
      readable in light and dark themes.
- [ ] Cancel closes the dialog and the campaign is still there.
- [ ] Confirm removes the tile and shows `Deleted "<title>".`. After restarting the app, the
      campaign is still gone, and its characters can still be picked for a new campaign.
- [ ] Phone-sized window at large text: the tile row does not overflow, and the title is still
      readable.

**Implementation Note**: After automated verification passes, pause for the human to confirm the
manual checks before Phase 3.

---

## Phase 3: Docs

### Changes Required

- `docs/architecture/data-model.md` (`:26-41`): add one paragraph. Deleting a campaign removes
  its `campaigns` row, every campaign-scoped table's rows and its per-campaign settings in one
  `applyChanges` transaction. Characters are kept.
- `docs/product/user-journeys.md` (`:24-33`): add Delete to the actions that open from the
  resume row, with a note that it is permanent after confirmation and suggests exporting first.

### Success Criteria

#### Automated Verification

- [x] `pwsh tools/check.ps1` still passes.

#### Manual Verification

- [ ] The doc text matches the behaviour you see in the app.

---

## Testing Strategy

### Unit Tests

- `CampaignDeleter` against both databases: full removal across `campaigns`, `turns`,
  `snapshots`, `recaps` and all six engine tables. The three per-campaign settings are removed.
  The other campaign and the characters are kept.
- Atomicity: the double's `failNextChanges`, and on the real database `applyChanges` with a
  `no_such_table` row added to the delete's changes.
- `deletedSettings` order and missing-key tolerance. `CampaignListCache.forget`.

### Widget Tests

- Delete button visibility, `idle` gating, the dialog text (with and without the export hint),
  confirm, cancel, a failed delete, the cache update, and the phone layout with five buttons.

### Manual Testing Steps

1. Create two campaigns, play a turn in each, and export one.
2. Delete the other one. Confirm it is gone after an app restart and that the exported one is
   untouched.
3. Import the exported file back. It imports as a new campaign with no conflict, which shows
   the deleted one left nothing behind.

## Performance Considerations

There are at most nine indexed `DELETE ... WHERE campaign_id = ?` statements, plus four
single-row deletes, all in one transaction. That is negligible.

## Migration Notes

No schema change. Campaigns deleted before this feature existed never happened (there was no
delete), so there is no old data to migrate.

## Decisions Made Autonomously

1. **Remove the per-campaign settings rows (`campaign_history_<id>`, `campaign_pending_<id>`,
   `director_mode:<id>`)?** (Research open question 1)
   - **Choice**: Yes. Delete them in the same transaction, using a new
     `LocalChanges.deletedSettings` field implemented in `LocalDatabase` and `MemoryDatabase`.
   - **Rationale**: The issue promises a permanent delete. The conversation history contains
     the campaign's story text, and leaving it behind would break that promise and leak
     content. The field is small and is not a schema change.
   - **Revisit if**: Reviewers prefer to leave orphaned settings. Then drop `deletedSettings`
     and the key helpers. The rest of the plan still works.

2. **How to keep the `campaign_list` cache right?** (Research open question 2)
   - **Choice**: After a successful delete, the page calls a new
     `CampaignListCache.forget(id)` (failures ignored), then `_load()`, which re-saves the list.
   - **Rationale**: `_load()` re-saves the cache only when it succeeds. If `listCampaigns` fails
     right after a delete, the offline fallback would otherwise show the deleted campaign.
     Keeping the cache's JSON format inside `CampaignListCache` avoids coupling the deleter to
     it.
   - **Revisit if**: The cache must change in the same transaction. Then the deleter writes the
     filtered list through `LocalChanges.settings`.

3. **Where the delete lives** (Research open question 3)
   - **Choice**: A new `CampaignDeleter(LocalDatabaseApi)` service in
     `client/lib/services/campaigns/campaign_deleter.dart`. `AppServices` exposes it, and it is
     passed to `ResumeCampaignPage` as an optional `deleter` (null hides Delete).
   - **Rationale**: `CampaignStore.deleteCampaign` would mean changing `LocalCampaignStore`,
     which has no database handle, and `FakeCampaignStore` plus its about 8 subclasses. Putting
     it on `CampaignPorter` would mix deletion into import/export and tie Delete to `porter`
     being non-null. A service that holds the database follows the `PlaceEditor` pattern, and
     an optional page field follows the `porter` pattern.
   - **Revisit if**: Product wants every campaign operation behind `CampaignStore`. Then move
     `delete` there and make `LocalCampaignStore.fromDatabase` construct the deleter.

4. **Show Delete in offline-fallback mode and without a porter?** (Research open question 4)
   - **Choice**: Delete appears whenever a `deleter` is given, including when the list came from
     the cache (`_offline`). It is disabled only when not `idle`. The dialog shows the
     "export it first" hint only when `porter != null`.
   - **Rationale**: Export is also shown in offline mode. Deleting a campaign that the database
     cannot reach either succeeds, or fails atomically with the error snackbar. Deleting a stale
     cache entry for a campaign that is already gone still succeeds and cleans up the cache.
     The issue asks for the export hint only "when export is available".
   - **Revisit if**: Testers find deleting from the offline list confusing. Then add
     `&& !_offline` to the button's enable condition.

5. **Button styling and the Cancel label** (Research open question 5)
   - **Choice**: Confirm with `FilledButton('Delete')`, styled with
     `FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError)`.
     The other button is `TextButton('Cancel')`. Keys are `delete-confirm` / `delete-cancel`.
     The dialog itself uses the theme's `dialogTheme` with no per-screen styling.
   - **Rationale**: The issue notes ask for `colorScheme.error`. The storybook rule against
     per-screen styling applies to dialog and snackbar surfaces, not to marking one destructive
     button. "Cancel" fits a permanent, irreversible action better than "Keep" and matches the
     issue's "cancel keeps the campaign" wording. A filled confirm button matches the
     `snapshot_restore_page.dart` restore dialog.
   - **Revisit if**: The design review wants a themed destructive button style. Then add it to
     `storybookTheme()` and drop the inline `styleFrom`.

6. **Icon, and which buttons check `idle`** (Research open question 6)
   - **Choice**: `Icons.delete_outline`, placed last in the tile row. Only Export and Delete
     check `idle`. Outline, Journal and Restore snapshot stay as they are.
   - **Rationale**: `delete_outline` is already the app's delete/clear icon (crash reports, turn
     events). Gating the other buttons is unrelated to this issue and would widen the change.
   - **Revisit if**: Opening Outline, Journal or Restore while a delete is running causes
     problems. Deletion is short and those pages handle a missing campaign by showing empty
     state, but if needed, gate them too in a follow-up.

7. **Five icon buttons at phone width** (Research open question 7)
   - **Choice**: Keep `IconButton`s in the `ListTile.trailing` row. Extend the existing phone
     large-text test to include the deleter and to find and reach the Delete button. If that
     test reports an overflow, move the action buttons from `trailing` into a `Wrap` in the
     tile's `subtitle`, keeping tooltips and order, and keep the test.
   - **Rationale**: The icon size does not change with text scale, so adding one 48-px button
     probably fits next to the title. The test settles it, and the fallback is already decided,
     so implementation does not stall.
   - **Revisit if**: The `Wrap` fallback looks poor on desktop. Then apply it only below a width
     breakpoint.

8. **Update `docs/architecture/data-model.md` and `docs/product/user-journeys.md`?** (Research
   open question 8)
   - **Choice**: Yes, with a short paragraph each (Phase 3).
   - **Rationale**: Both documents list what touches campaign tables and what the resume row
     offers. Leaving them out would make them wrong.
   - **Revisit if**: The maintainer prefers docs-only PRs. Then split Phase 3 out.

9. **Dialog and snackbar wording**
   - **Choice**: Title `Delete "<title>"?`. Body: "This deletes the campaign and its turns,
     snapshots, journal, outline and places from this device. It cannot be undone. Its
     characters stay on this device." plus "To keep a copy, export it first." when export is
     available. Success snackbar: `Deleted "<title>".` Failure snackbar:
     `Could not delete "<title>". Nothing was changed. Try again.`
   - **Rationale**: This mirrors the existing `Exported "<title>".` and the import failure
     wording ("...nothing was changed. Try again."). It covers the issue's requirements: it
     names the campaign, says it cannot be undone, gives the export hint, and says characters
     stay.
   - **Revisit if**: Copy review wants different text. Only strings and test expectations
     change.

10. **Footer progress label**
    - **Choice**: Rename the `LinearProgressIndicator` `semanticsLabel` from
      `'Exporting or importing'` to `'Working on campaigns'`.
    - **Rationale**: Deletion reuses `_whileWorking`, so screen readers would otherwise announce
      the wrong activity. No test refers to the old label.
    - **Revisit if**: Accessibility review wants a label for each operation. Then track the
      current operation in state.

11. **SOP applicability**
    - **Choice**: The Motz SOPs (`M:\Software Development\Docs\SOP\...`) were not applied to
      this plan.
    - **Rationale**: They cover .NET/WPF desktop projects. AzeRPG is a Flutter/Dart app with
      its own conventions (`docs/design/storybook-theme.md`, `tools/check.ps1`), and this plan
      follows those.
    - **Revisit if**: The SOPs are meant to cover Flutter projects too. Then check the plan
      against the Standards Index before implementation.

## References

- Issue: GitHub mthous72/AzeRPG #413 "feat: delete old campaigns" (full text in the research doc)
- Research: `thoughts/shared/research/2026-12-10-issue-413-delete-campaigns-research.md`
- Transaction: `client/lib/services/local_database_io.dart:531-553`
- Service-with-database pattern: `client/lib/services/places/place_editor.dart:43-50`
- Dual-database tests: `client/test/engine_state_store_test.dart:91-97, 579-634`
- Confirmation dialogs: `client/lib/screens/snapshot_restore_page.dart:33-55`,
  `client/lib/screens/widgets/place_edit_dialogs.dart:440-458`
- Resume page tests: `client/test/resume_campaign_page_test.dart:139-230`
