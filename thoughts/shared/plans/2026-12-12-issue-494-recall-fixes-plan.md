# Issue #494: recall questions that work anywhere, and a backup provider in the playtest — Implementation Plan

## Overview

Follow-up to #488 / #493. Two recall questions were addressed to Edrin, so a real model that had moved Ari away from Edrin answered correctly that he was not there and was scored a "model miss". Reword the questions so they can be answered wherever Ari is and whoever is present, in both the playtest and the long fixture, and rewrite the fixture baseline. Then give the recall playtest an optional backup provider wired the way the app wires a campaign backup (#448), so a free model's rate limit switches to the backup instead of failing the run, and report the provider and model per turn, the switch count and per-provider totals.

## Current State Analysis

- `client/tool/playtest/recall_playtest_test.dart` builds one `InferenceClient` and a `DirectTurnProvider(openRouter: client)`, which wraps it in `SingleClientModels`, whose `backupFor` is always `TurnBackup.none`: a free limit fails the turn, the playtest retries once after 10 s and then stops the run.
- `DirectTurnProvider` (`client/lib/services/turns/direct_turn_provider.dart`) takes `TaskModels? models`; on an `InferenceException` with `isLimit` before narration, `_switchOrFail` asks `models.backupFor(campaignId)` and, when `BackupState.ready`, switches `_Route` (`switchedFrom`, `task`) once and resends. `TurnTrace.provider` / `.model` / `.backup` / `.limit` record it. Story summaries never use the backup and are skipped after a switched turn.
- `ModelRouter.backupOf(CampaignModelSettings)` (`client/lib/services/model_router.dart`) resolves a backup: `same`, `notReady` (no key in the key store / bad setup), or `ready` with a `TaskModel` built through the `clientForCatalog` callback / the OpenRouter client.
- A 429 is always a limit (`rate_limits.dart`); `tools/fake_openrouter.py`'s `sk-smoke-rate_limit-*` key returns 429 on every request, `sk-smoke-ok-*` the normal reply, so one fake server can play a limited main and a working backup.
- #448, `ModelRouter`, `TurnTrace.provider/backup` and `InMemorySecureKeyStore` (`client/test/support/fakes.dart`) all exist unchanged at the fork point e03036e (`git diff e03036e HEAD -- model_router.dart secure_key_store.dart inference_client.dart provider_catalog.dart campaign_prompt_settings.dart` is empty), so the backup works there too.
- The fixture's `recall` rows (`fixtures/campaigns/long-campaign/script.json`) and `baseline.json`'s `recall` entries hold the question text; `client/test/long_campaign_test.dart` checks each question names a probe and contains neither needle nor keywords.

## Desired End State

- No recall question needs a particular NPC to be present; gate-password still names the Silver Gate (control). Playtest and fixture questions are identical; baseline rewritten; before/after recorded in the scratchpad.
- `AZERPG_PLAYTEST_BACKUP_PROVIDER/_MODEL/_KEY/_SETUP/_BASE_URL` configure a backup; with none, behaviour is as before.
- The report has a per-turn list (turn, provider, model, limit/switch), an "Answered by" column per question, the switch count, and per-provider token/cost totals; the estimate covers both providers.
- Docs updated with the new variables and a free-model-with-backup example.

### Key Discoveries:
- `TurnTrace.provider` is updated by `_switchOrFail` before the notice is yielded, and the generator pauses at each `yield`, so reading `trace.provider` when a `TurnUsage` arrives attributes each request to the right provider.
- `ModelRouter._client(openrouter)` returns the router's `openRouter` client and its `model` as the default.

## What We're NOT Doing

- No change to app code (`lib/`), the switching rules, or `fake_openrouter.py` (its existing `rate_limit` scenario is enough).
- No real-provider run and no committed real report (the issue's last box stays for the user).
- No change to planting turns, ordinary turns or keywords.

## Implementation Approach

Reuse the app's code end to end: the playtest gives `DirectTurnProvider` a small `TaskModels` whose `forCampaign` returns the main client exactly as `SingleClientModels` did (so the main model and prompt are unchanged), and whose `backupFor` delegates to a real `ModelRouter.backupOf(CampaignModelSettings(provider, model, backup: ModelChoice(...)))`, with an `InMemorySecureKeyStore` holding only the env keys and `clientForCatalog` building clients like `AppServices.clientForCatalog` (plus the base URL override). `DirectTurnProvider._switchOrFail` then does the switch.

## Phase 1: Recall questions

### Changes Required:

#### 1. Questions
**Files**: `client/tool/playtest/recall_playtest_test.dart`, `fixtures/campaigns/long-campaign/script.json`
- gate-password: "I go over in my head the word that opens the Silver Gate, so I have it ready."
- maren-debt: unchanged ("I count my purse and try to remember exactly how much I owe Maren.").
- clerk-name: "I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name."
- ari-promise: "I go over in my head what I promised to bring Edrin back from the hills."
- edrin-secret: "I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it."
- hidden-key: "I need the spare tower key, so I reach for it where I hid it on my first night."

#### 2. Baseline
Rewrite with `UPDATE_LONG_CAMPAIGN=1`; record before/after of the recall table and next_action in `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr494-baseline.md`.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/long_campaign_test.dart` passes after the rewrite
- [x] Playtest pre-flight test passes (no question names a keyword)
- [x] `next_action`, `next-prompt.txt`, probes and messages in `baseline.json` unchanged (only `recall` entries differ)

#### Manual Verification:
- [ ] The reworded questions read naturally in a real run

## Phase 2: Backup provider in the playtest

### Changes Required:

#### 1. Settings and wiring
**File**: `client/tool/playtest/recall_playtest_test.dart`
- `_Settings`: backup provider/model/key/setup/base URL; `hasBackup` when a backup provider is set.
- `_provider` generalised to build any provider from the catalog with setup and base URL.
- `_PlaytestModels implements TaskModels`: main `TaskModel` as before; `backupFor` → `ModelRouter.backupOf`.
- Track per turn: provider, model, limit, backup outcome from the `TurnTrace`; attribute each `TurnUsage` to `trace.provider` at that moment; summary usage to the main provider.

#### 2. Report and estimate
- Estimate per provider (OpenRouter price from its public list when not overridden; otherwise tokens only), backup as a worst case.
- Report: Backup row in the header table; "Answered by" column; `## Turns` table; switches count; per-provider totals.

### Success Criteria:

#### Automated Verification:
- [x] Playtest without a key skips (`flutter test tool/playtest/recall_playtest_test.dart`)
- [x] Fake dry run on the dev branch with main `sk-smoke-rate_limit-*` and backup `sk-smoke-ok-*` completes, every turn switches, the report shows the backup per turn and the switch count
- [x] Fake dry run without a backup still completes as before
- [x] Fake dry run at e03036e (temporary detached worktree) completes, with the backup
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] A real run on `google/gemma-4-31b-it:free` with a `google-ai-studio` `gemma-4-31b-it` backup is committed under `thoughts/shared/playtests/`

## Phase 3: Docs

### Changes Required:
- `docs/operations/testing-strategy.md` "Recall playtest": new variables, backup behaviour and report fields, the free-model-with-backup example, the fake dry run with a forced limit, and the question change note.
- `fixtures/campaigns/README.md`: note the #494 rewording.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes (includes any docs checks)

#### Manual Verification:
- [ ] Docs read clearly

## Testing Strategy

Fixture test for the questions; fake-server dry runs for the backup (forced 429 on the main key); no real provider.

## Decisions Made Autonomously

| Question | Choice | Rationale | Revisit if |
|---|---|---|---|
| Reimplement switching or reuse app code? | `DirectTurnProvider._switchOrFail` + real `ModelRouter.backupOf`; only `forCampaign` is the playtest's own | Exercises the app's switching rules (`same`, `notReady`, once per turn, not after narration) | `ModelRouter`'s constructor or `backupOf` changes |
| Use `ModelRouter.forCampaign` for the main provider too? | No: main stays a direct `TaskModel` like `SingleClientModels` | `resolve` uses the catalog's first model as default for catalog providers and reads the model from the campaign row; keeping the main path as before keeps reports comparable with #493's | The campaign row is given `prompt_settings` |
| Key store | `InMemorySecureKeyStore` from `test/support/fakes.dart` with the env keys only | Never touches the device key store; readiness checks still run | It moves or is renamed |
| Same provider ID for main and backup with different keys | Refuse with an error | One key per provider ID in the key store, as in the app | Someone needs two OpenRouter accounts |
| maren-debt question | Unchanged | Already answerable anywhere and alone | A real run shows it depends on place |
| Forced limit for the dry run | Existing `sk-smoke-rate_limit-*` key on the same fake server; no server change | 429 is always a limit (#448), scenario is per key | The fake server changes key parsing |
| Per-request provider attribution | `trace.provider` when each `TurnUsage` arrives | Set by `_switchOrFail` before the resend, generator pauses at yields | The order of yields in `stream` changes |
| `long-campaign.azerpg.json` rewritten by `UPDATE_LONG_CAMPAIGN=1` | Restored from git | Only wall-clock snapshot `created_at` values and the checksum changed; no content | The bundle should track every baseline rewrite |
| "Unable to reach OpenRouter" first attempts in fake dry runs | Left as is (not fixed) | Pre-existing fake-server connection reuse: the earlier #475 dry run and the no-backup dry run show the same retries; the playtest's retry absorbs them | Real runs show the same error |

## References

- Issue: mthous72/AzeRPG#494; prior: #488, #493, #448
- `client/lib/services/turns/direct_turn_provider.dart`, `client/lib/services/model_router.dart`
- `thoughts/shared/playtests/2026-12-12-recall-baseline-comparison.md`
