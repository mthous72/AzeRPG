# Issue #586: remove the caches left over from the backend

## Overview
`ConversationCache` history and `CampaignListCache` copy the local database's own data back into the same database (settings table). Their backend was retired (#303/#304). Remove the copies; keep the pending turn, which is real state.

## Current state
- `ConversationController._reload` (`conversation_controller.dart`) writes `saveHistory` after every successful load, and on a load failure reads `readHistory` as an offline fallback. Both use the same database that just failed.
- `ResumeCampaignPage._load` saves the campaign list after each load, reads it on failure; `_deleteOnce` calls `forget`; `main.dart:340` calls `remember` on create.
- `SecureStorageCacheStore` is used only by tests (~150 sites) as an in-memory `LocalCacheStore`.

## Phase 1: conversation history copy
- Delete `ConversationHistory`, `readHistory`, `saveHistory` and `historyKey` from `conversation_cache.dart`; `ConversationCache` keeps only `readPending`/`savePending`.
- `_reload`: drop the `saveHistory` call (keep the `savePending` when no turn is pending). In the load-failure branch, drop the cached fallback; keep the pending turn already read at the top, status `offline`, message "<reason>." without "Showing saved history."
- Update tests that read or write history (`full_backup_test`, `pending_turn_cleared_test`, `conversation_page_test`, `page_services_test`, `resume`/`campaign_opening` tests) to the new behaviour.
- Success: `flutter test` on those files passes; no `campaign_history` write on reload (new test asserts the settings row is not created).

## Phase 2: campaign list cache
- Delete `CampaignListCache` from `local_cache.dart`, its uses in `resume_campaign_page.dart` (save/load/forget) and `main.dart` (`remember`). Offline load failure shows an empty list with the existing offline state.
- Rewrite `local_cache_test.dart` and `resume_campaign_page_test.dart` cases for the cached list; the `full_backup_test` list-key fixture goes.
- `CampaignSettingKeys.history` stays in the registry so deleting a campaign and exports still clear old rows left by earlier versions.

## Phase 3: docs and gate
- Update `docs/platform-support.md` / `docs/architecture` wording that mentions the cached list or history.
- `pwsh tools/check.ps1` passes.

## Decisions Made Autonomously
1. **Remove vs keep only the pending turn** — Remove history and list; keep pending (the ticket's own alternative). Revisit if offline play-from-cache is wanted again.
2. **Offline fallback** — With the copy gone, a failed load shows an empty list or history plus the error, not stale data. The copies lived in the same database, so they could not help when it failed. Revisit if users report an empty screen on load errors.
3. **`SecureStorageCacheStore`** — Left in place: it is a test double used in ~150 tests and the ticket only notes it; removing it is churn with no runtime effect. Revisit as a separate test-helper cleanup.
4. **Old rows** — Existing `history`/`campaign_list` settings rows are not migrated or deleted at startup; they are harmless and removed with the campaign. Revisit if database size matters.
