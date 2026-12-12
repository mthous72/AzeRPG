---
date: 2026-12-12T08:10:01-05:00
researcher: mhouston-motzengineering
git_commit: 7c1b1f18f67927902db22af34f03b113c761a883
branch: test/issue-488-recall
repository: AzeRPG
topic: "Issue #488: check that early details are remembered 30+ turns later (prompt-only recall checks and a real-model recall playtest)"
tags: [research, codebase, long-campaign, fixtures, direct-turn-provider, model-router, inference-client, last-prompt, playtest, epic-476]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #488, recall tests for early details

**Date**: 2026-12-12T08:10:01-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 7c1b1f18f67927902db22af34f03b113c761a883
**Branch**: test/issue-488-recall (worktree based on `dev/epic-476-context`: #471 and #472 merged)
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Issue #488 asks for two things:

1. **Prompt-only recall checks** (no model): extend `fixtures/campaigns/long-campaign/` with about 6 planted details from turns 1-5, each with a later question and an answer needle; the baseline records whether each answer reaches the prompt asked 30+ turns later, and in which message and layer. Existing probes unchanged.
2. **Real-model recall playtest** (manual, costs credits): play a campaign through the real `DirectTurnProvider` with a key from an env var (e.g. `AZERPG_PLAYTEST_KEY`), isolated storage, provider and model chosen by the runner, keyword-scored recall plus in-prompt check, a Markdown report under `thoughts/shared/playtests/`, a cost guard with `--yes`. Runs from the dev branch and from `origin/main` (pre-epic).

This document maps what exists today for each part.

## Summary

- The long fixture is data (`script.json`) replayed by `LongCampaign.playInto` through `DeviceTurnEngine.save` with a fixed clock/IDs (`FixtureEnv`). The test builds **one** next prompt, for `next_action`, and records each probe's first message/layer by plain substring search of `LastPrompt` layers. Probes already have optional `introduced_turn` / `recalled_turn` / `note` fields the loader ignores.
- Two of the issue's six example details already exist as probes: `gate-password` (turn 3, world fact "Saltglass is the password of the Silver Gate") and `maren-debt` (turn 5, Ari's memory "Ari owes Maren forty silver crowns"). Turns 1-5 hold no minor non-cast character, promise, hidden object or NPC secret.
- Prompt selection depends on the player's action: #472's names-in-play reads `playerInput` plus recent turns (`device_turn_engine.dart:218`, `_namesInPlay` at `:1063`), so each late question changes the prompt it is asked in. `nextPrompt` is hard-wired to `nextAction`.
- The engine/provider chain **imports Flutter**: `direct_turn_provider.dart` -> `model_router.dart` -> `provider_catalog.dart` (`package:flutter/services.dart`) and `secure_key_store.dart` (`flutter_secure_storage`); `engine_campaign.dart`/`engine_state_store.dart` -> `local_database.dart` -> `local_database_io.dart` (`package:flutter/foundation.dart`, `path_provider`, `sqflite_common_ffi`). A plain `dart run` entry point over these files is not possible as they stand; `flutter test <file>` is the existing way to run such code.
- `DirectTurnProvider(store:, openRouter: InferenceClient)` wraps one client in `SingleClientModels` (no `ModelRouter`, no key store, no backup). `InferenceClient(provider:, readKey: () async => key, model:)` takes the key as a closure, so an env-var key needs no secure storage. `TurnPromptSent` (dev only) and `TurnUsage` (both branches) come out of `stream()`.
- `flutter test` installs a mock `HttpOverrides` (every request returns 400) **when the test binding is initialised**, which `useIsolatedAppStorage()` does. A real-network test must not initialise the binding.
- `origin/main` is not "dev minus the epic": the dev branch forked at `e03036e` (#470), and main has since gained #477 (card greeting rewritten by the model), #479, #481 (`lightReasoning`, keep a cut-off story) and #483. Main lacks `TurnPromptSent`, `LastPrompt`, `long_campaign.dart`, the fixture folder and names-in-play.

## Detailed Findings

### 1. The long fixture campaign

**Files** (`fixtures/campaigns/long-campaign/`, README at `fixtures/campaigns/README.md`):

| File | Written by | Holds |
|---|---|---|
| `script.json` (1141 lines) | hand | `format`, `campaign_id`, `characters` (Ari user; Edrin, Brann, Cora NPCs), `campaign` row, `opening.reply`, 40 `turns` (`player_input` + `reply` with `narration` and `proposals`), `next_action`, `probes` |
| `baseline.json` | the test | `next_action`, `total_tokens`, `messages[]` (`role`, `tokens`, `layers[]` of `name`/`tokens`), `probes{id: {in_prompt, message, layer}}` |
| `next-prompt.txt` | the test | `TurnPrompt.text` of the next prompt |
| `long-campaign.azerpg.json` | the test | `CampaignPorter` export bundle (not compared) |

Files are LF-only (`.gitattributes`). Rewrite with `UPDATE_LONG_CAMPAIGN=1 flutter test test/long_campaign_test.dart` (PowerShell form in the README and the test header).

**Probe shape** (`script.json:1055`): `id`, `introduced_turn`, optional `recalled_turn`, `kind` (`world_fact`, `memory`, `relationship`, `known_place`, `hidden_place`, `event`), `hidden`, `needle` (exact stored text), `note`. `Probe.fromJson` (`client/test/support/long_campaign.dart:157`) reads only `id`, `kind`, `hidden`, `needle`, so extra JSON fields are tolerated.

**Current probes and baseline** (`baseline.json`): first-storm (t1, out), silver-gate (t2, out), gate-password (t3, msg 1 `scene`), maren-arrives (t3, out), edrin-trust (t4, msg 1 `scene`), maren-debt (t5, **out**), lighthouse-fire (t6, msg 1 `scene`), drowned-chapel (t7 hidden, msg 0 `engine`), brann-oath (t8, msg 1 `scene`), cora-route (t9, out). Total 5530 tokens; messages: system (engine/sx5/rules/safety), user (campaign/character/scene), user (`Story so far`/`Recent turns`), user (action text).

**Turns 1-5 as written**: t1 Harbour Office location + move + world fact (winter storms); t2 Silver Gate location; t3 world fact (Saltglass password), narration introduces Maren; t4 relationship Edrin->Ari; t5 Ari's memory (debt to Maren). Turn 6 onward: Gull Point, lighthouse, logbook, Brann's oath, Cora's channel, journey along the Cinder Road to the abbey and back (t11-t40).

**Loader** (`client/test/support/long_campaign.dart`):
- `LongCampaign.load()` reads `../fixtures/campaigns/long-campaign/script.json` relative to `client/`.
- `playInto(LocalDatabaseApi)` puts characters and campaign rows, then saves the opening (turn 0, `OpeningSource.generated`) and each turn through `DeviceTurnEngine(store, env: FixtureEnv()).save(...)`; throws naming the turn if any proposal was rejected/dropped (`trace.*Rejected`, `replyProblem`). The engine is remembered per database in an `Expando`.
- `nextPrompt(database)` calls `engine.prompt(... playerInput: nextAction, sx5Instructions: Sx5Framework.builtIn.instructions, defaults: ModelOverrides(defaultModel, ...))`. There is no parameter for another action.
- `turnId(n)` = `long-campaign-tNN`. `FixtureEnv` advances a clock one minute per read from 2026-01-01 and counts UUID-shaped IDs; each `engine.prompt` call reads the clock too, so a second prompt from the same engine sees a later time (relevant if several question prompts are built from one replay).

**Test** (`client/test/long_campaign_test.dart`): four tests: replay accepts every proposal and every probe needle appears in stored text (`_stored`: all tables except turns/snapshots as JSON, plus turn narrations); prompt deterministic across two replays; hidden probes never in a `user` message; baseline + `next-prompt.txt` match (or rewritten under `UPDATE_LONG_CAMPAIGN`). `_where` returns the first message/layer whose `content` contains the needle; layer names come from `LastPrompt` (`last_prompt.dart:72` lists the known headings incl. `Story so far`, `Recent turns`). It calls `useIsolatedAppStorage()` and uses `MemoryDatabase`.

**README rule** (`fixtures/campaigns/README.md`, "Growing the script"): do not change existing turns or probes casually; add turns or probes and say why in the PR. #474 (lorebook in `characters`) and #475 (scripted summary replies) are planned as further data extensions. #473 (sticky facts, in progress elsewhere) changes fact selection and rewrites this baseline.

### 2. Running the real engine headless

**DirectTurnProvider** (`client/lib/services/turns/direct_turn_provider.dart:51`):
- Constructor: `store` (`LocalTurnStore?`), `openRouter` (`InferenceClient?`, wrapped as `SingleClientModels`), `models` (`TaskModels?`), `sx5` (`Sx5Loader?`, default `Sx5Loader()` which returns `Sx5Framework.builtIn` when no `AZERPG_SX5_SOURCE_URL` define is set, `sx5_loader.dart:104`), `narrativeChecks` (default false).
- `stream(trace, campaignId:, playerInput:, turnId:, opening:)` yields `TurnNarration` chunks, `TurnStateOutcome`, `TurnUsage` per request, and (dev only) one `TurnPromptSent(prompt)` before sending (`:206`). It loads turns from the store, builds the prompt with `DeviceTurnEngine(store).prompt`, streams via `route.client.streamChat`, then `engine.save`s the reply (proposals applied).
- Opening on dev: a card greeting is saved without a model (`:93-112`); otherwise the model writes the opening. On main (#477) the greeting is rewritten by the model.
- Failures surface as `TurnStreamException`; free-limit handling (#448) switches to `models.backupFor`, which is `TurnBackup.none` under `SingleClientModels`, so a limit fails the turn.

**ModelRouter** (`client/lib/services/model_router.dart:227`): requires `SecureKeyStore keyStore`, `loadCatalog`, an OpenRouter client, custom providers; reads keys via `_keyStore.readOpenRouterKey()` / `providersWithKeys` (`:422`, `:486`). `SingleClientModels` (`:132`) bypasses all of it: `forCampaign` returns `TaskModel(client, defaultModel: client.model)`.

**InferenceClient** (`client/lib/services/inference_client.dart:174`): `InferenceClient({required InferenceProvider provider, required ProviderKeyReader readKey, http.Client? httpClient, model = defaultModel, temperature, maxOutputTokens, Duration? timeout})`. `ProviderKeyReader = Future<String?> Function()` (`:166`). `timeout` defaults to `NetworkTimeouts.standard.openRouter` (30 s per response and per gap between stream parts). `streamChat` (`:364`) posts `model`, `messages`, `temperature`, `max_tokens`, `stream: true` and the provider's usage request; `onUsage` reports `InferenceUsage` (prompt/completion tokens, cost when the provider reports it).
- `OpenRouterClient` (`openrouter_client.dart:28`) is a subclass that reads the key from `SecureKeyStore`; not needed when `InferenceClient` is built directly with `InferenceProvider.openRouter`.
- `InferenceProvider` (`inference_provider.dart:42`): `id`, `name`, `baseUrl`, `keyCheck`, `reportsCost`, `streamUsage`, `extraHeaders`, `needsKey`. `InferenceProvider.openRouter` reports cost; others default `reportsCost: false` (tokens only).
- Catalog providers: `client/assets/providers/free-providers.json`, parsed by `ProviderCatalog.fromJson` (`provider_catalog.dart:225`); `CatalogProvider.toInferenceProvider(setup:)` gives the `InferenceProvider`. The app loads it through `rootBundle` (`:302`). Custom providers (#447) become `InferenceProvider`s via `CustomProvider.toInferenceProvider()`; the app builds clients in `AppServices.clientFor` / `clientForCatalog` / `clientForCustom` (`app_services.dart:121-162`).

**Defaults** (`campaign_prompt_settings.dart:41-43`): `defaultModel = 'anthropic/claude-haiku-5.5'`, temperature 0.7, max output 2048.

**Flutter dependency** (transitive import closure of `direct_turn_provider.dart`, `inference_client.dart`, `last_prompt.dart`, `local_database_api.dart`: 87 files): `package:flutter` via `local_database_io.dart` and `provider_catalog.dart`; `flutter_secure_storage` via `secure_key_store.dart`; `path_provider`, `sqflite_common_ffi` via `local_database_io.dart`. Entry: `model_router.dart` imports `provider_catalog`, `custom_providers`, `secure_key_store`; `engine_campaign.dart` and `engine_state_store.dart` import `local_database.dart`, which re-exports `local_database_io.dart`. `lib/engine/` itself has no Flutter import.

**flutter test and the network**: `TestWidgetsFlutterBinding.initInstances` calls `setupHttpOverrides()` when `overrideHttpClient` (Flutter SDK `flutter_test/lib/src/binding.dart:1296`), which makes all HTTP return 400. `useIsolatedAppStorage()` calls `TestWidgetsFlutterBinding.ensureInitialized()` (`client/test/support/app_storage.dart`). A plain `test()` without the binding has package:test's default 30 s timeout per test.

**Opt-in test precedent**: `client/test/upgrade_fixture_writer_test.dart` is skipped unless `FIXTURE_OUT` is set; `long_campaign_test.dart` switches behaviour on `UPDATE_LONG_CAMPAIGN`. `flutter test` has no pass-through argv; inputs come from `Platform.environment` or `--dart-define` (`String.fromEnvironment`).

**Isolated storage**:
- `MemoryDatabase` (`client/test/support/memory_database.dart`) implements `LocalDatabaseApi` in memory; `LocalTurnStore(database, recapLabel: 'Recap')` runs on it. Exists on main too.
- `LocalDatabase.open` guards: `local_database_io.dart:169-171` checks `FLUTTER_TEST == 'true'`; `checkIsolatedFolder` in `app_storage.dart` refuses temp folders under the real data root (#389). `tools/check.ps1:156-190` runs `flutter test` with `APPDATA`/`XDG_DATA_HOME` pointed at a decoy folder and fails if decoys move (#391).
- With `MemoryDatabase` + a closure key reader, nothing opens `LocalDatabase`, `path_provider` or `SecureKeyStore`.

**Cost/usage**: `TurnUsage` (`turn_provider.dart:60`): `model`, `promptTokens`, `completionTokens`, `cost?`. `SessionCost.add` (`client/lib/services/conversation/session_cost.dart`) sums them, counts unpriced requests, and has `formatDollars`/`formatTokens`. Pre-run estimation: `OpenRouterModel` parses `pricing.prompt` / `pricing.completion` (`openrouter_models.dart:70-76`); `openrouter_models.dart:5` defines the prompt size the per-turn cost estimate assumes; `OpenRouterModelCatalog.refresh()` fetches `/models`.

### 3. Running against origin/main

- Fork point `e03036e`. Main-only since then: #477, #479, #481, #483 (25 files differ in `client/lib`). Notable for a playtest: `streamChat(..., lightReasoning:)` sends `reasoning: {effort: minimal}` to OpenRouter unless the campaign's `prompt_settings.reasoning` is true; a reply cut off at the output limit after narration began is kept (`trace.cutOff`); the opening rewrites a card greeting with the model; `DeviceTurnEngine.prompt` has an extra `openingGreeting` parameter.
- Same on both: `DirectTurnProvider` constructor, `DeviceTurnEngine(store, env:)`, `save(...)` signature, `ChatMessage(role, content)`/`TurnPrompt.text` (`engine/src/context.dart`), `TurnUsage`, `InferenceClient` constructor, `MemoryDatabase`, `EngineEnv`.
- Main lacks: `TurnPromptSent`, `LastPrompt`/`PromptMessage` layers, `test/support/long_campaign.dart`, the `fixtures/campaigns/` folder.
- Branch-agnostic prompt capture: `InferenceClient` accepts any `http.Client`; the request body JSON holds `messages` (role/content) exactly as sent. Alternatively, `DeviceTurnEngine(store).prompt(...)` can be called with the same inputs before the turn (signature differs on main by `openingGreeting`).

### 4. Tools, scripts and thoughts conventions

- `client/tool/` holds only `configure_windows_runner.ps1`. Repo `tools/`: `check.ps1`, `fake_openrouter.py` (stdlib fake OpenRouter, scenarios by key), `providers/refresh_catalog.py`, `srd/`, `art/`, `build_linux.sh`, `git-hooks/pre-push` (runs `check.ps1 -FromHook`).
- `check.ps1` quality gate: `flutter pub get`, `dart format --set-exit-if-changed .` (whole `client/`, so `client/tool/*.dart` is formatted-checked), `flutter analyze` (whole package; `analysis_options.yaml` excludes only `build/**`, `android/**`), `flutter test --reporter failures-only` (default target `test/` only).
- `thoughts/shared/` has `research/` and `plans/` only; no `playtests/` yet. Research docs use the YAML frontmatter above and `YYYY-MM-DD-issue-NNN-topic-research.md` names.

## Code References

- `fixtures/campaigns/README.md` - fixture rules and rewrite commands
- `fixtures/campaigns/long-campaign/script.json:1054-1141` - next action and probes
- `client/test/support/long_campaign.dart:57-82` - `playInto`; `:131-152` - `nextPrompt`; `:157` - `Probe.fromJson`; `:174` - `FixtureEnv`
- `client/test/long_campaign_test.dart:39-79` - `_summary` / `_where`; `:122-147` - baseline compare / rewrite
- `client/lib/services/turns/direct_turn_provider.dart:51-61` - constructor; `:203-206` - prompt + `TurnPromptSent`
- `client/lib/services/turns/device_turn_engine.dart:218` - names in play from `playerInput`
- `client/lib/services/model_router.dart:132-149` - `SingleClientModels`; `:227-248` - `ModelRouter` needs `SecureKeyStore`
- `client/lib/services/inference_client.dart:166-186` - key reader and constructor; `:364-398` - `streamChat` body
- `client/lib/services/inference_provider.dart:93-102` - `InferenceProvider.openRouter`
- `client/lib/services/provider_catalog.dart:8,302` - Flutter import, `rootBundle` load
- `client/lib/services/local_database_io.dart:169-171` - `FLUTTER_TEST` guard
- `client/test/support/app_storage.dart` - `useIsolatedAppStorage` (initialises the test binding)
- `client/lib/services/turns/turn_provider.dart:60,96` - `TurnUsage`, `TurnPromptSent`
- `client/lib/services/conversation/session_cost.dart` - `SessionCost`
- `client/test/upgrade_fixture_writer_test.dart:1-26` - env-gated test precedent
- `tools/check.ps1:150-190` - quality gate and APPDATA decoys

## Architecture Documentation

- Fixtures are data; the loader and test turn them into a replay and a measured prompt. Prompt placement is measured by substring search over named layers.
- Provider access is injected: services take `TaskModels`; `SingleClientModels` is the test seam; clients take a key-reader closure and an `http.Client`.
- Storage is injected via `LocalDatabaseApi`; tests use `MemoryDatabase` or an isolated temp folder, and the gate verifies the real data root is untouched.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md` and `thoughts/shared/plans/2026-12-11-issue-471-last-prompt-view-plan.md` - origin of `TurnPromptSent`, `LastPrompt` and the long fixture.
- `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md`, `thoughts/shared/plans/2026-12-12-issue-472-keyword-facts-plan.md` - names-in-play selection.
- `thoughts/shared/research/2026-12-10-issue-389-openrouter-key-windows-research.md`, `2026-12-10-issue-391-tests-delete-app-data-research.md` - why tests must not touch `%APPDATA%`.

## Related Research

See the #471 and #472 documents above.

## Open Questions

1. Planting the new details (minor non-cast character, promise, hidden object, NPC secret) in turns 1-5 means editing existing turns, which changes `next-prompt.txt`, token counts and possibly existing probe placement. Is that acceptable as a documented one-time change, or must details go in new turns (then not "turns 1-5"), or should `gate-password` and `maren-debt` count as two of the six?
2. Should each late question be its own hypothetical turn-41 prompt (one replay, several `nextPrompt(action)` calls), or appended as played turns 41+ (which changes the existing `next_action` baseline)?
3. Where should the playtest live: `client/tool/*_test.dart` run by explicit path (outside `flutter test`'s default `test/`), or `client/test/` skipped unless `AZERPG_PLAYTEST_KEY` is set? "Command line" provider/model/`--yes` must become env vars or `--dart-define` under `flutter test`.
4. Should the dev-vs-main comparison accept main's extra non-epic changes (#477 opening, #481 light reasoning), or run against the fork point `e03036e` instead?
5. How is the cost estimate priced for non-OpenRouter providers that report no cost: tokens only?
6. How should #473's baseline rewrite (in flight) be sequenced with this PR's baseline changes?
