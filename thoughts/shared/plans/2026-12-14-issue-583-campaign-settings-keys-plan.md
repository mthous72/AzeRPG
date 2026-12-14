# Issue #583: keep per-campaign settings keys in one place, implementation plan

Issue: https://github.com/mthous72/AzeRPG/issues/583 (GitHub issue, not Linear)
Research: `thoughts/shared/research/2026-12-14-issue-583-campaign-settings-keys-research.md`

## Current state
- Five per-campaign keys are built in four classes (`ConversationCache`, `DirectorModeStore`, `DefaultModelsService`, `CampaignStartState`) and chosen by hand per operation:
  - `client/lib/services/campaigns/campaign_deleter.dart` L43-52 (delete: all five).
  - `client/lib/services/portable/campaign_porter.dart` L730-736 (Replace: `playKeys`).
  - `client/lib/services/local_database_io.dart` L722-726 and `client/test/support/memory_database.dart` L231 (restore: `playKeys`).
  - `client/lib/services/portable/safety_copies.dart` L192-197 and L262-267 (safety copy: start state only).
- `ConversationCache.playKeys` is the only shared list, and covers history and pending only.
- Behaviour to preserve exactly:

| Key | Delete | Replace | Restore | Safety copy (carry / bring back) |
|---|---|---|---|---|
| `campaign_history_<id>` | clear | clear | clear | no |
| `campaign_pending_<id>` | clear | clear | clear | no |
| `director_mode:<id>` | clear | keep | keep | no |
| `model_defaults_dismissed:<id>` | clear | keep | keep | no |
| `campaign_start_state_<id>` | clear | keep | keep | carry (stored as `start_states`) |

Export, import and backup carry none of the five today, and still will not.

## Phase 1: the registry
- New `client/lib/services/campaign_setting_keys.dart`, pure Dart, no imports of stores or the database API (avoids cycles).
- `enum CampaignKeyOperation { delete, replace, restore, safetyCopy }` and `enum CampaignKeyEffect { clear, keep, carry }`.
- `CampaignSettingKey`: `name`, a `String Function(String campaignId) of` builder, and an `effects` map that must name every operation (constructor assert); `carry` is allowed only for `safetyCopy`.
- `abstract final class CampaignSettingKeys`: constants `history`, `pending`, `directorMode`, `defaultsDismissed`, `startState`; `all`; `Set<String> clearedBy(CampaignKeyOperation op, String campaignId)`; `List<CampaignSettingKey> carriedBySafetyCopy`.
- Effects exactly as in the table; for the safety-copy column, keys not carried are `keep`.
- Key formats byte-identical: `campaign_history_$id`, `campaign_pending_$id`, `director_mode:$id`, `model_defaults_dismissed:$id`, `campaign_start_state_$id`.
- New `client/test/campaign_setting_keys_test.dart`: key strings; every key declares every operation; the effect table equals the table above; `clearedBy` and `carriedBySafetyCopy` results.

## Phase 2: owners take their key from the registry
- `ConversationCache.historyKey` / `pendingKey`, `DirectorModeStore.key`, `DefaultModelsService.dismissedKey`, `CampaignStartState.key` return the registry's `of(id)`. Public names stay, so readers and the many tests that call them are untouched.
- Remove `ConversationCache.playKeys`; update its doc references (`conversation_cache.dart` L70-72, `local_database_api.dart` L64-71) to name the registry.

## Phase 3: operations read the registry
- `CampaignDeleter.changesFor`: `deletedSettings: CampaignSettingKeys.clearedBy(delete, id)`.
- `CampaignPorter.apply`: `for (id in cleared) ...clearedBy(replace, id)`.
- `LocalDatabase.restoreCampaignTo` and `MemoryDatabase.restoreCampaignTo`: delete `clearedBy(restore, id)`.
- `SafetyCopies.changesToKeep`: for each id, read each key in `carriedBySafetyCopy`; still stored as `start_states: {id: value}` (stored shape unchanged). `bringBack` writes the entries back through the same registry key.
- No change to `applyChanges` or to the bundle and backup settings.

## Phase 4: tests
- `client/test/pending_turn_cleared_test.dart` L110-119: replace the `playKeys` test with: `CampaignDeleter.changesFor(id).deletedSettings` equals `clearedBy(delete, id)`; restore and Replace clear exactly `clearedBy(restore | replace, id)`. Keep the preference-kept assertions.
- `client/test/campaign_deleter_test.dart`: seed and check all five keys through `CampaignSettingKeys.all`, including the start state (a gap today).
- One table-driven test over `LocalDatabase` and `MemoryDatabase`: seed all five keys for two campaigns; run delete, Replace, restore, and safety-copy delete plus bring back; assert each key is cleared, kept or carried per the table and the other campaign is untouched.
- `safety_copies_test.dart`, `undo_regenerate_test.dart`, `full_backup_test.dart` should pass unchanged.

## Verification (run in `client/`)
Automated (README "Building and testing"; the repo has no CLAUDE.md or AGENTS.md):
- `flutter pub get`, then `dart format --set-exit-if-changed lib test`
- `flutter analyze`
- `flutter test test/campaign_setting_keys_test.dart test/campaign_deleter_test.dart test/pending_turn_cleared_test.dart test/safety_copies_test.dart test/safety_copies_page_test.dart test/campaign_portability_test.dart test/campaign_portability_page_test.dart test/full_backup_test.dart test/undo_regenerate_test.dart test/undo_regenerate_page_test.dart test/snapshot_restore_page_test.dart test/director_mode_test.dart test/local_cache_test.dart test/conversation_page_test.dart test/resume_campaign_page_test.dart`
- Then the full `flutter test`, or `pwsh tools/check.ps1` (the quality gate; one gate at a time, #645).
- A grep of `lib` for `campaign_history_`, `campaign_pending_`, `director_mode:`, `model_defaults_dismissed:`, `campaign_start_state_` and `playKeys` finds them only in the registry.

Manual:
- Play a few turns with a failed (pending) turn, director mode on and "Don't ask" dismissed; Undo to an earlier turn: pending gone, director mode and the dismissal remain.
- Import the same campaign as Replace: same result; as Merge: the pending turn stays.
- Delete a campaign with safety copies on, bring it back from the safety copies page: story and first-turn Undo work; director mode is off (not carried, as today).

## Decisions Made Autonomously
1. **Registry shape.** A Dart registry of key declarations rather than a settings table with a `campaign_id` column. Why: a column needs a schema migration, an upgrade fixture and export changes, the issue says "or", and the goal is no behaviour change. Revisit if per-campaign settings grow enough to want SQL-level `DELETE ... WHERE campaign_id`.
2. **Operations and effects modelled.** Four operations (delete, replace, restore, safetyCopy) with effects clear, keep, carry; keys not carried are `keep` for safetyCopy. Why: it names every cell of today's table, so a new key forces a decision in each. Revisit if export or import ever carries a key (add an operation then).
3. **Safety copy storage shape unchanged.** The copy keeps its `start_states` field, written and read through the registry. Why: copies already stored on devices must still bring back; a new shape would be a behaviour change. Revisit with a format version if a second key must be carried.
4. **Registry location and imports.** A new pure-Dart file under `lib/services/` with no store imports; owners delegate and keep their public `key` functions. Why: avoids import cycles (`local_database_api.dart` is imported everywhere) and keeps the many test call sites compiling. Revisit when the wrappers can be dropped.
5. **`playKeys` removed.** Replaced by `clearedBy(...)`, since Replace and restore now name their own operation. Why: one list, no second source of truth. Revisit if another branch still uses it.
6. **Replace keeps the start state.** Unchanged, although a Replace leaves a stale one: `CampaignStartState.matching` ignores it by `turn_id`. Why: no behaviour change. Revisit by flipping one cell to `clear` and adjusting `safety_copies_test.dart`.
7. **Delete test gap fixed.** `campaign_deleter_test.dart` also seeds and checks the start state. Why: a test that omits a key would not catch it missing from the list. No revisit needed.
8. **No new keys found.** A search for other per-campaign `:<id>` / `_<id>` settings keys found none (`safety_copy_<id>`, provider keys and `campaign_list` are not per-campaign). Why: stated so the registry is complete as scoped. Revisit when a per-campaign setting is added; the registry test then fails until it is declared.
