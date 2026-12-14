---
date: 2026-12-14
topic: "Issue #583: keep per-campaign settings keys in one place"
repository: mthous72/AzeRPG
branch: refactor/issue-583-campaign-keys
status: complete
---

# Research: Issue #583, per-campaign settings keys

Issue: https://github.com/mthous72/AzeRPG/issues/583 (GitHub issue, not Linear). Paths are under `client/`.

## Research question
Five per-campaign settings keys are built and listed by hand in several places, and each place decides for itself which to clear, keep or carry. Where are all the sites, and what does each operation do with each key today? (Goal: no behaviour change.)

## The five keys (and where each is built)
| Key | Builder | Writer / reader |
|---|---|---|
| `campaign_history_<id>` | `ConversationCache.historyKey` (`lib/services/conversation/conversation_cache.dart` L64) | `ConversationCache.saveHistory` / `readHistory` through `LocalCacheStore` (`lib/services/local_cache.dart`) |
| `campaign_pending_<id>` | `ConversationCache.pendingKey` (L67) | `ConversationCache.savePending` / `readPending` |
| `director_mode:<id>` | `DirectorModeStore.key` (`lib/services/settings/director_mode_store.dart` L22) | `DirectorModeStore.isOn` / `set` |
| `model_defaults_dismissed:<id>` | `DefaultModelsService.dismissedKey` (`lib/services/campaigns/default_models_service.dart` L63) | dismiss (L130) / read (L139) |
| `campaign_start_state_<id>` | `CampaignStartState.key` (`lib/services/local_database_api.dart` L529) | written in `LocalTurnStore` (`lib/services/turns/local_turn_store.dart` L130), read at L150, in `LocalDatabase._startState` (`local_database_io.dart` L767) and in `MemoryDatabase` (`test/support/memory_database.dart` L152) |

All are rows of the `settings` table (`key`, JSON `value`). There is no campaign_id column on it.

## Sites that list or choose keys, and what each does
1. **Delete.** `CampaignDeleter.changesFor` (`lib/services/campaigns/campaign_deleter.dart` L43-52) puts all five in `deletedSettings`: `...ConversationCache.playKeys(id)` (history, pending), `DirectorModeStore.key`, `DefaultModelsService.dismissedKey`, `CampaignStartState.key`. With safety copies, `delete` (L28-39) also merges `copy.deletedSettings` (pruned copy rows) and saves `copy.settings`.
2. **Replace import.** `CampaignPorter.apply` (`lib/services/portable/campaign_porter.dart` L730-736): `deletedSettings: { for (id in cleared) ...ConversationCache.playKeys(id) }`. Only history and pending. `cleared` is the campaigns whose choice is Replace; a Merge clears nothing (#555).
3. **Snapshot restore (Undo / restore to a turn).** Two implementations that must agree: `LocalDatabase.restoreCampaignTo` (`lib/services/local_database_io.dart` L722-726, `for key in ConversationCache.playKeys(id) txn.delete`) and `MemoryDatabase.restoreCampaignTo` (`test/support/memory_database.dart` L231). Only history and pending. The start state is read, not cleared, at `local_database_io.dart` L767-783 / memory L152 when restoring to sequence 0. Doc comments at `local_database_api.dart` L64-71 and `conversation_cache.dart` L70-72 describe this.
4. **Safety copy kept** (`SafetyCopies.changesToKeep`, `lib/services/portable/safety_copies.dart` L173-211): reads `CampaignStartState.key(id)` for each campaign and stores found values in the copy's setting `safety_copy_<copyId>` under `start_states: {<campaignId>: value}` beside the `bundle` text (L192-197, L206-209). Nothing else per-campaign is carried (the bundle never holds the other four).
5. **Safety copy brought back** (`SafetyCopies.bringBack`, L238-271): `_porter.plan` / `apply` with Replace for campaigns on the device (so site 2 clears history and pending), then writes each `start_states` entry back as `CampaignStartState.key('$key')` (L262-267) and deletes the copy.
6. **Export / import / backup.** `CampaignBundle.portableSettings` and `backupSettings` (`campaign_bundle.dart` L84-90) are device-wide keys only. None of the five travels in an export, import or full backup; `test/full_backup_test.dart` L132-141 asserts it. An imported campaign starts with director mode off (director_mode_store.dart doc).
7. `LocalChanges.deletedSettings` is applied generically (`local_database_io.dart` L804-806; `memory_database.dart` L257-259) and needs no change.

## Today's behaviour per operation
Clear = row deleted; Keep = left as is; Carry = copied into the safety copy and written back on bring back.

| Key | Delete | Replace import | Restore to turn | Safety copy (kept / brought back) | Export / import / backup |
|---|---|---|---|---|---|
| history | clear | clear | clear | not carried | not carried |
| pending | clear | clear | clear | not carried | not carried |
| director mode | clear | keep | keep | not carried | not carried |
| defaults dismissed | clear | keep | keep | not carried | not carried |
| start state | clear | keep (a stale one is ignored by the `turn_id` check in `CampaignStartState.matching`) | keep (read when restoring to sequence 0) | carried (`start_states`), written back on bring back | not carried |

Merge import clears nothing.

## Per-campaign key sites the issue missed
Searched `lib/` for `putSetting`, `getSetting`, `deletedSettings`, `settings[`, and `_$id` / `:$id` key patterns. No further per-campaign settings keys exist. Other id-suffixed keys are not per-campaign: `safety_copy_<copyId>` (`safety_copies.dart` L144), `provider_api_key_<providerId>` and `provider_setup_<providerId>` (`secure_key_store.dart` L127-133, secure storage). `campaign_list` is one device-wide cache. So the five keys are the full set. One test gap: `test/campaign_deleter_test.dart` `_settingKeys` (L17-22) and its seed (L41-45) omit the start-state key.

## Existing tests
- `test/campaign_deleter_test.dart`: delete clears history, pending, director, dismissed (not start state) on both databases; `deleted settings are removed before settings are saved` (L117).
- `test/pending_turn_cleared_test.dart` (#555): `the deleter and the restore clear the same play keys` (L110-119, uses `playKeys`); restore and Replace clear play keys and keep director + dismissed; Merge keeps the pending turn; both databases.
- `test/safety_copies_test.dart`: `everything()` includes the start state; delete then bring back returns it; both databases.
- `test/undo_regenerate_test.dart` L189-268 and `test/undo_regenerate_page_test.dart`: start state saved with turn 1, used by Undo of the first turn.
- `test/full_backup_test.dart` L132-141: none of the five is exported.
- `test/campaign_portability_test.dart` L267-268, L393: history and pending are not exported or imported.
- `test/local_cache_test.dart` L29-31; `conversation_page_test.dart` L306, 373, 611, 614, 680; `resume_campaign_page_test.dart` L52 use the literal key strings, so formats must not change.

## Constraints
- Key strings are stored data; they stay byte-identical.
- Stored safety copies use the `start_states` JSON field; old copies must still bring back.
- The registry must not import the stores (they import the database API), to avoid cycles.
- Commands (README "Building and testing", "Local checks"): `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, and the gate `pwsh tools/check.ps1` (one gate at a time, #645). No CLAUDE.md or AGENTS.md in the repo.
