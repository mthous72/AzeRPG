# Issue #499: light reasoning for story summaries and the recall playtest — Implementation Plan

## Overview

#481 asks OpenRouter for the least reasoning a model allows on story turns (`reasoning: {"effort": "minimal"}`), with a campaign switch to let the model reason as it likes. Story summary requests (#475) don't get it yet: in the free-model playtest (#498) 8 of 10 summaries were cut off after 6,000-7,000 reasoning tokens and none was saved. Give summary requests the campaign's reasoning setting, and give the recall playtest an `AZERPG_PLAYTEST_REASONING` setting (light by default, `model` for the model's own), recorded in the estimate and the report. A cut-off summary is still refused.

## Current State Analysis

- `InferenceClient.streamChat(..., bool lightReasoning = false)` (`client/lib/services/inference_client.dart:373-397`) adds `'reasoning': {'effort': 'minimal'}` to the body only when `lightReasoning` and the provider is OpenRouter. A chunk with `finish_reason: "length"` yields its text, then throws `InferenceException(code: InferenceClient.truncatedCode)`.
- `DirectTurnProvider.stream` (`client/lib/services/turns/direct_turn_provider.dart:189-195`) computes `lightReasoning = !CampaignPromptSettings.fromJson(campaign row's prompt_settings).modelSettings.reasoning` and passes it to the check and story-turn requests, but `_startSummary` / `_summarize` (`:336-386`) call `task.client.streamChat` without it.
- `_summarize` collects the reply with `_collect`; a stream error (including `provider_truncated`) completes it with an error, `StorySummarizer.update` catches it and returns `failed`: nothing saved, logged with `category: provider_truncated`. So the cut-off refusal already holds; no test covers it yet.
- The recall playtest (`client/tool/playtest/recall_playtest_test.dart`) plays through the real `DirectTurnProvider` with a campaign row that has no `prompt_settings`, so on this branch its story turns already get light reasoning (the default) and summaries do not; nothing reports it and nothing can choose the model's own. It must still run when copied to the fork point `e03036e`, where `CampaignModelSettings` has no `reasoning` and `streamChat` no `lightReasoning`.
- `tools/fake_openrouter.py` never logs request bodies; the playtest's `_Recorder` sees every chat request body.

## Desired End State

- Summary requests carry the campaign's reasoning setting: `reasoning: {"effort": "minimal"}` on OpenRouter by default, no field when the campaign's switch is on. Covered by tests, with a test that a cut-off summary reply saves nothing.
- `AZERPG_PLAYTEST_REASONING=light|model` (default `light`); anything else fails the run before any request. `model` stores `model_settings.reasoning: true` in the playtest campaign's `prompt_settings`, as the app's switch does. The estimate and the report state the setting, and the report counts the turn and summary requests that asked for light reasoning (from the recorded bodies). At `e03036e` the setting is reported as unsupported and nothing is written to the campaign.
- Docs: `llm-orchestration.md` summary paragraph, `platform-support.md` #475 paragraph, `observability.md` `reasoning` row, `testing-strategy.md` playtest table and text.

### Key Discoveries:
- `direct_turn_provider.dart:189-195` already reads the setting once per turn; `_startSummary` runs after the save in the same `stream` call, so the same value can be passed down.
- `CampaignModelSettings.fromJson` reads `reasoning` (`campaign_prompt_settings.dart:160`); a `model_settings` map with only `reasoning` leaves model, temperature and max output null (the defaults), so `model` changes nothing else.
- The playtest already reads newer members dynamically (`_settled`, `_summaryUsage`) with `on NoSuchMethodError`; the same works for `CampaignModelSettings().reasoning`.

## What We're NOT Doing

- No change to `InferenceClient`, the reasoning effort, the switch's UI text, the cut-off rules or the summary's output limit.
- No change to `tools/fake_openrouter.py` (it must not log bodies); the playtest report counts the field instead.
- No real-provider run (no keys may be used here); the comparison with #498 stays a manual item.
- Nothing in campaign facts, names in play or lorebook code (#474 runs in parallel).

## Implementation Approach

Thread `lightReasoning` from `stream` through `_startSummary` into `_summarize`'s `streamChat`. In the playtest, parse the variable in `_Settings`, detect support dynamically, write `prompt_settings` only for `model` where supported, and extend `_Recorder` to note each chat request's `reasoning` field for the report.

## Phase 1: Summary requests use the campaign's reasoning setting

### Changes Required:

#### 1. Direct provider
**File**: `client/lib/services/turns/direct_turn_provider.dart`
**Changes**: `_startSummary` and `_summarize` take `required bool lightReasoning` and pass it to `streamChat`; `stream` passes its `lightReasoning`. Comment that a cut-off reply still fails (`_collect` ends with the error).

#### 2. Tests
**File**: `client/test/story_summary_turns_test.dart`
**Changes**: the summary request asks OpenRouter for minimal reasoning; with the campaign's switch on, neither request carries the field; a summary reply cut off at the output limit after text arrived saves nothing, logs `failed` / `provider_truncated`, and is asked again after the next turn.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/story_summary_turns_test.dart` passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] A real OpenRouter reasoning model's summary is saved where #498's were cut off

---

## Phase 2: Reasoning in the recall playtest

### Changes Required:

**File**: `client/tool/playtest/recall_playtest_test.dart`
**Changes**: `AZERPG_PLAYTEST_REASONING` in `_Settings` (+ `problem` for an unknown value); `_reasoningSupported()` read dynamically; `model` writes `prompt_settings.model_settings.reasoning: true` into the campaign row when supported; `_Recorder` records each chat request's `reasoning` field; the estimate prints the setting; the report adds a `Reasoning` row and a Totals line counting light-reasoning turn and summary requests. Header comment updated.

### Success Criteria:

#### Automated Verification:
- [x] `flutter analyze tool` clean
- [x] Without a key the playtest skips (pre-flight passes)
- [x] Fake-server dry run (light) on this branch completes; the report counts every OpenRouter turn and summary request as light
- [x] Fake-server dry run with `AZERPG_PLAYTEST_REASONING=model` completes with no request carrying the field
- [x] Fake-server dry run at `e03036e` (temporary detached worktree, removed and pruned) completes and reports the setting as unsupported

#### Manual Verification:
- [ ] Free-model run (`meta/muse-ember-1.1:free`, backup agnes-ai `agnes-3.0-flash`, max output 8192) repeated with light reasoning and compared with #498's report

---

## Phase 3: Docs

**Files**: `docs/architecture/llm-orchestration.md`, `docs/platform-support.md`, `docs/operations/observability.md`, `docs/operations/testing-strategy.md`.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes (docs checks included)

#### Manual Verification:
- [ ] Docs read correctly to the owner

## Testing Strategy

Unit tests through the real `DirectTurnProvider` with a `MockClient` that records bodies (as #481's tests do); playtest dry runs against `tools/fake_openrouter.py` with the `sk-smoke-ok-dry` key only.

## Decisions Made Autonomously

| Question | Choice | Rationale | Revisit if |
|---|---|---|---|
| Where the summary's setting comes from | The value `stream` already read for the turn | One read per turn; the summary starts right after the save, from the same campaign | The setting ever changes mid-turn in a way that matters |
| How the playtest turns on the model's own reasoning | Store `model_settings.reasoning: true` in the campaign row's `prompt_settings`, as the app's switch does | Uses the app's own read path; nothing playtest-only in `lib/` | `DirectTurnProvider` stops reading the row |
| How to verify the request body in a dry run | Count the `reasoning` field from the playtest's recorder, reported in Totals; the fake server stays body-blind | The fake server must never log bodies; the recorder already sees them | The fake server gains a safe field-level log |
| Behaviour at `e03036e` | Detect `CampaignModelSettings.reasoning` dynamically; report "unsupported (before #481)", write nothing | The file must run there unchanged | The fork point changes |
| Unknown `AZERPG_PLAYTEST_REASONING` value | Fail before any request (`problem`) | A typo should not silently spend a run on the wrong setting | — |
| platform-support.md has no #481 text | Add one sentence to the #475 paragraph on summary reasoning | The task asks to update it where #475 is described | #481 gets its own section there |

## References

- Issue #499, #481, #475, #498
- `client/lib/services/turns/direct_turn_provider.dart:189-195, 336-386`
- `client/test/device_turn_engine_test.dart:146-188` (#481's tests)
