# Anthropic, OpenAI and xAI (Grok) as built-in providers (#508) Implementation Plan

## Overview

Add three paid providers, **Anthropic**, **OpenAI** and **xAI (Grok)**, as built-in providers next to
OpenRouter. Each gets a card in a new **Paid providers** group on **Tools › Providers** (Get a key,
save/test/remove key, Use for stories), model picking from a short suggested list plus the
provider's live list, light reasoning in the provider's own form, token usage, clear errors
(including a new refusal message), backup support, recall-playtest support and docs. OpenAI and
xAI go through the existing `InferenceClient` with a few new description fields. Anthropic gets a
native Messages API adapter, `AnthropicClient`, a subclass of `InferenceClient`, so `ModelRouter`
and every caller keep using one type.

Research: `thoughts/shared/research/2026-12-12-issue-508-major-providers-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Current State Analysis

- One chat client, `InferenceClient` (`lib/services/inference_client.dart`), speaks only OpenAI Chat
  Completions: `Authorization: Bearer`, `temperature` and `max_tokens` always sent (:386-400,
  :307-315), SSE `choices[0].delta.content`, `finish_reason == 'length'` → `provider_truncated`
  (:458-463). Light reasoning is `reasoning: {effort: 'minimal'}` **only when
  `provider.id == 'openrouter'`** (:394-396).
- `InferenceProvider` (`lib/services/inference_provider.dart:42-115`) has no field for the wire API,
  output-token field name, temperature support or reasoning form.
- Provider resolution: `ModelRouter._client` (`lib/services/model_router.dart:378-415`) is
  OpenRouter → custom (`custom-` ids) → bundled catalog → `provider_unknown`. `readiness` (:435),
  `providerName` (:455), `providerOptions` (:473), `modelsFor` (:503) follow the same three paths.
  There is no "built-in paid" path.
- The catalog (`assets/providers/free-providers.json`) is generated from a free-provider list and
  requires a tier and ≥1 free model (`provider_catalog.dart:92-103`); it holds no `anthropic`,
  `openai` or `xai` id today (checked 2026-12-12: 75 ids, none collide).
- Providers page: `_ProviderTile` (`lib/screens/providers_page.dart:322-594`) and
  `ProvidersController.saveKey/removeKey/testKey` (`lib/services/providers_controller.dart:253-321`)
  take a `CatalogProvider`; `load` (:208) only asks the key store about catalog and custom ids;
  `canPlay` (:125) knows OpenRouter, custom and catalog.
- Keys: `provider_api_key_<id>` in secure storage (`secure_key_store.dart:118-134`); ids are free
  strings, so **no DB schema or migration change** is needed (the provider id lives in campaign
  JSON `prompt_settings.model_settings.provider` and settings key
  `default_campaign_prompt_settings_v2`). Keys are never exported (`campaign_bundle.dart:53`
  whitelists settings). `DiagnosticLogger.redact` (`diagnostic_logger.dart:93-118`) masks `sk-…`
  (covers `sk-ant-…` and `sk-proj-…`), Bearer/Authorization, `api-key: …` (covers `x-api-key`) and
  32+ alphanumeric runs (covers the body of `xai-…`).
- Turns: the engine's default model comes from `TaskModel.defaultModel`
  (`direct_turn_provider.dart:170-174`), so a router-supplied default flows through unchanged; the
  campaign temperature (or the client's 0.7) is always passed (:258-262).
- Backup (#448) switches only on `InferenceException.isLimit` (`direct_turn_provider.dart:489`), via
  `ModelRouter.backupOf`, which reuses `_client`/`readiness`. Limit text says "free limit"
  (`user_messages.dart:40-59`), wrong for a paid account.
- Session usage: `SessionCost` already shows "Session usage · N requests · X tokens" when no cost
  is reported (`session_cost.dart:69-72`). `onUsage` is called for every chunk that carries a
  `usage` object (`inference_client.dart:442-446`).
- Recall playtest (`tool/playtest/recall_playtest_test.dart:614-629, 975-1010`) only accepts
  `openrouter` and catalog ids and builds plain `InferenceClient`s.
- ADR-014 Consequences (`docs/decisions/ADR-014-multiple-inference-providers.md:138`): "Out of
  scope, as for the epic: providers with the Anthropic API".

## Desired End State

- `InferenceProvider.anthropic`, `.openAi`, `.xai` exist; `lib/services/paid_providers.dart` lists
  them with their key URL, website, default model and suggested models.
- `AppServices.clientFor` returns an `AnthropicClient` for Anthropic and an `InferenceClient` for
  OpenAI/xAI; both read only `provider_api_key_<id>` and send it only to that provider's host.
- `ModelRouter` resolves `anthropic`/`openai`/`xai` before custom and catalog ids: client + default
  model, readiness, name, picker option (when a key is saved), suggested + live models, no catalog
  limits. A backup on any of them works as for other providers.
- The Providers page shows **Paid providers** with three cards; the key step's Continue, "Used for
  stories" and the filters work with them.
- Streams from all three: text, cut-off (`provider_truncated`), refusal (`provider_refused`), usage
  (reported once per request), limit/auth/credit errors with paid-account wording.
- Light reasoning: OpenAI/xAI `reasoning_effort` at the lowest value the model accepts; Anthropic
  `thinking` disabled / lowest effort; "Let the model reason" sends nothing (provider default).
- Recall playtest accepts `AZERPG_PLAYTEST_PROVIDER=anthropic|openai|xai` (and as backup).
- Docs: ADR-015 added, ADR-014 amended, `docs/platform-support.md` and the provider docs list the
  three providers and what each supports.
- **Invariant:** nothing changes for existing OpenRouter, catalog or custom users: same request
  bodies, headers, key checks, model lists, cost, page order, stored settings. Guarded by tests
  that pin today's request bodies byte-for-byte (field set) for OpenRouter, a catalog provider and
  a custom provider.

Verify with `pwsh tools/check.ps1` (format, analyze, tests) plus the manual steps per phase.

### Key Discoveries:
- `InferenceClient` methods are public and already overridden once (`OpenRouterClient`), so an
  Anthropic subclass behind the same type needs no change in `ModelRouter`, `TaskModel` or callers.
- `SseParser` yields `SseEvent(event, data)` (`sse_parser.dart:5-13`): Anthropic's named events
  (`message_start`, `content_block_delta`, `message_delta`, `error`, …) can be read directly.
- `streamErrorLimitKind` (`rate_limits.dart:45-60`) already classifies Anthropic's in-stream
  `{"error":{"type":"rate_limit_error"}}` as a rate limit (`rate_limit` in `type`).
- `limitKindOf` already reads 429 bodies, so OpenAI's `insufficient_quota` becomes a quota limit.
- The model picker for any non-OpenRouter provider is `_CatalogModelField` over
  `ModelRouter.modelsFor` (`provider_model_picker.dart:173-197`); `modelDetails` (:321-332) says
  "Not in the free list" for a non-free model, which needs a paid wording.
- `test/support/model_router.dart` `testRouter` builds a router through a real `AppServices` with a
  `MemoryDatabase` and `InMemorySecureKeyStore`: no real app data is touched; reuse it.

## What We're NOT Doing

- No bundled price table or cost display for the three providers: tokens only (see Decisions).
- No xAI Responses API and no OpenAI Responses API: Chat Completions only.
- No Anthropic OpenAI-compatibility endpoint.
- No web-build (CORS) support: no `anthropic-dangerous-direct-browser-access` header (web is not a
  supported platform, ADR-014 already says CORS is out of scope).
- No capability lookup from `/models` for reasoning; a small model-prefix table plus a one-time
  retry without the reasoning field instead.
- No light reasoning for outlines, story map or `generate()` callers (they do not ask for it
  today for OpenRouter either).
- No change to the catalog format, the refresh tool's sources or the custom-provider feature,
  beyond reserving the three ids.
- No prompt caching, tools, images, Google Gemini/Mistral/other paid vendors.
- No change to default output budget (2048) or the campaign temperature control itself.
- No Linear or GitHub updates from this plan.

## Implementation Approach

Make provider differences data on `InferenceProvider` (wire API, output-token field, whether
temperature is sent, reasoning form, refusal detection, usage semantics, paid account), with
defaults equal to today's behaviour so OpenRouter/catalog/custom descriptions are unchanged.
Put the three built-ins in one registry file. Phase so each step is testable alone:

1. Descriptions + OpenAI/xAI through `InferenceClient` + router branch (no UI).
2. Anthropic Messages adapter.
3. Providers page, controller and picker wording.
4. Playtest, docs/ADR, live verification.

Before coding, the implementer reads `M:\Software Development\Docs\SOP\Software_Development_Standards_Index.md`
and `Development_Best_Practices.md` per the global CLAUDE.md (they target .NET; where they
conflict with this Flutter repo's conventions, follow the repo and note it in the PR).

---

## Phase 1: Provider descriptions, OpenAI and xAI, router branch

### Overview
Describe the three providers, teach `InferenceClient` the OpenAI/xAI differences, route the new ids
in `ModelRouter`, and pin the invariant with tests. After this phase OpenAI and xAI play end to end
in tests (and in the app for a player whose key is already in storage, e.g. through a test build);
Anthropic resolves to a client that is replaced in Phase 2.

### Changes Required:

#### 1. Provider description
**File**: `lib/services/inference_provider.dart`
**Changes**: new enums and fields, all defaulting to today's behaviour; three constants; `withBaseUrl`
copies the new fields.

```dart
/// Which wire API the provider speaks.
enum InferenceApi { chatCompletions, anthropicMessages }

/// Which body field carries the output token limit.
enum OutputTokenField { maxTokens, maxCompletionTokens }

/// How light reasoning (#481) is asked for, in the provider's own form.
enum ReasoningControl { none, openRouter, openAiEffort, xaiEffort, anthropicThinking }

// New fields (defaults keep every existing provider as it is):
final InferenceApi api;                 // default chatCompletions
final OutputTokenField outputTokenField; // default maxTokens
final bool sendsTemperature;            // default true
final ReasoningControl reasoning;        // default none
final bool reportsRefusals;             // default false: content_filter/refusal → provider_refused
final bool cumulativeUsage;             // default false: true → keep last usage, report once
final bool paidAccount;                 // default false: limit text names the account, not a free limit

static const openRouter = InferenceProvider(
  ..., reasoning: ReasoningControl.openRouter); // replaces the id check in streamChat

static const anthropic = InferenceProvider(
  id: 'anthropic', name: 'Anthropic', baseUrl: 'https://api.anthropic.com/v1',
  api: InferenceApi.anthropicMessages, keyCheck: KeyCheck.modelList,
  streamUsage: StreamUsageRequest.none, sendsTemperature: false,
  reasoning: ReasoningControl.anthropicThinking, reportsRefusals: true, paidAccount: true);

static const openAi = InferenceProvider(
  id: 'openai', name: 'OpenAI', baseUrl: 'https://api.openai.com/v1',
  outputTokenField: OutputTokenField.maxCompletionTokens, sendsTemperature: false,
  reasoning: ReasoningControl.openAiEffort, reportsRefusals: true, paidAccount: true);
  // streamUsage: streamOptions (default)

static const xai = InferenceProvider(
  id: 'xai', name: 'xAI (Grok)', baseUrl: 'https://api.x.ai/v1',
  streamUsage: StreamUsageRequest.none, cumulativeUsage: true,
  reasoning: ReasoningControl.xaiEffort, reportsRefusals: true, paidAccount: true);
  // outputTokenField: maxTokens, sendsTemperature: true (defaults)
```

#### 2. Reasoning forms
**File**: `lib/services/reasoning_forms.dart` (new)
**Changes**: one pure function giving the body fields for light reasoning, by control and model id
(ids compared lower-case, any `provider/` prefix ignored). Empty map = send nothing.

```dart
Map<String, Object> lightReasoningFields(ReasoningControl control, String model) => switch (control) {
  ReasoningControl.none => const {},
  ReasoningControl.openRouter => const {'reasoning': {'effort': 'minimal'}},
  ReasoningControl.openAiEffort => switch (openAiLightestEffort(model)) {
      final effort? => {'reasoning_effort': effort}, null => const {} },
  ReasoningControl.xaiEffort => switch (xaiLightestEffort(model)) {
      final effort? => {'reasoning_effort': effort}, null => const {} },
  ReasoningControl.anthropicThinking => anthropicLightThinking(model),
};
```

Tables (documented in the file with the date checked and doc URLs from the research):
- `openAiLightestEffort`: `gpt-5.<n>…` with n ≥ 1 → `none`; `gpt-5`, `gpt-5-mini`, `gpt-5-nano`
  (and dated snapshots) → `minimal`; `gpt-5-pro…` → null; `o1…`, `o3…`, `o4…` → `low`; anything
  else (gpt-4.x, chatgpt-…) → null.
- `xaiLightestEffort`: `grok-4.3…` → `none`; `…non-reasoning…` → null; `grok-4.5…`, `grok-4.6…`,
  `grok-4.7…`, `grok-3-mini…` → `low`; anything else → null.
- `anthropicLightThinking`: `claude-opus-5-5…`, `claude-fable-…` → `{'output_config': {'effort':
  'low'}}`; `claude-sonnet-5-5…` → `{'thinking': {'type': 'between_tools'}, 'output_config':
  {'effort': 'low'}}`; any other `claude-…` → `{'thinking': {'type': 'disabled'}}`.

#### 3. Chat client for OpenAI/xAI differences
**File**: `lib/services/inference_client.dart`
**Changes**:
- Build the chat body in one helper `_chatBody(...)` used by `streamChat` and `generate`:
  `temperature` only when `provider.sendsTemperature`; the output limit under `max_tokens` or
  `max_completion_tokens` per `provider.outputTokenField`; light reasoning fields from
  `lightReasoningFields(provider.reasoning, model)` when `lightReasoning` (streamChat only, as
  today). For OpenRouter/catalog/custom the produced map equals today's.
- Reasoning retry: when the body carried light-reasoning fields **and** the provider is not
  OpenRouter (`provider.reasoning != ReasoningControl.openRouter`) and the response is 400 before
  any byte of the stream, send the request once more without those fields and remember the model
  in a per-client `Set<String> _noLightReasoning` so later requests skip the fields. Nothing else
  retries.
- Refusals when `provider.reportsRefusals`: a `delta.refusal` string or `finish_reason ==
  'content_filter'` → after yielding any content, throw `InferenceException('$_name declined to
  write this reply. Try rewording your action, or choose another model.', code: refusedCode)` with
  `static const refusedCode = 'provider_refused'`.
- Usage when `provider.cumulativeUsage`: keep the last `InferenceUsage` seen and call `onUsage`
  once, at `[DONE]`/end of stream or just before throwing truncated/refused. Otherwise unchanged
  (called per chunk with usage, as today).
- Paid wording: pass `provider.paidAccount` into `InferenceException.forStatus` /
  `limitReached` (new optional named `paid` flag, default false).

**File**: `lib/services/user_messages.dart`
**Changes**: `rateLimitMessage(..., paid: false)`; with `paid: true`: rate → "`$provider`'s rate
limit was reached: too many requests for now."; quota → "Your `$provider` quota or spending limit
is used up. Add credit or raise the limit on `$provider`'s site, or choose another provider." The
retry-after sentence is kept. Default wording unchanged.

#### 4. Built-in paid provider registry
**File**: `lib/services/paid_providers.dart` (new)
**Changes**:

```dart
class SuggestedModel { const SuggestedModel(this.id, this.name, {this.contextLength}); ... }

class PaidProvider {
  const PaidProvider({required this.provider, required this.keysUrl, required this.website,
      required this.defaultModel, required this.suggested, required this.notes});
  final InferenceProvider provider;
  String get id => provider.id;
  String get name => provider.name;
  final String keysUrl;      // Get a key
  final String website;
  final String defaultModel; // suggested.first.id
  final List<SuggestedModel> suggested;
  final String notes;        // one short line for the card
  /// Whether a live `/models` id is a chat model worth offering.
  bool offers(String modelId) => ...; // per-provider filter below
}

const paidProviders = [anthropicPaid, openAiPaid, xaiPaid];
PaidProvider? paidProvider(String id);
const paidProviderIds = {'anthropic', 'openai', 'xai'};
```

- Anthropic: keys `https://platform.claude.com/settings/keys` (verify when building; fall back to
  `https://console.anthropic.com/settings/keys` if it redirects), default `claude-haiku-5-5`,
  suggested Haiku 5.5, Sonnet 5.5, Opus 5.5; live filter: id starts with `claude-`.
- OpenAI: keys `https://platform.openai.com/api-keys`, default `gpt-5.4-mini`, suggested
  gpt-5.4-mini, gpt-5.6-luna, gpt-5.6-terra, gpt-4.1-mini; live filter: id starts with `gpt-`,
  `o1`, `o3`, `o4` or `chatgpt-` and contains none of `audio`, `realtime`, `transcribe`, `tts`,
  `image`, `embedding`, `search`, `moderation`, `codex`.
- xAI: keys `https://console.x.ai`, default `grok-4.3`, suggested grok-4.3, grok-4.7,
  grok-4.20-0309-non-reasoning; live filter: id starts with `grok-` and contains none of `image`,
  `imagine`, `video`.
- Model ids and the effort tables are re-checked against each provider's docs when building; any
  change is a one-line edit here or in `reasoning_forms.dart`.

#### 5. Client construction
**File**: `lib/services/app_services.dart`
**Changes**: `clientFor` keeps the OpenRouter branch; for `provider.api ==
InferenceApi.anthropicMessages` it returns `AnthropicClient` (Phase 2; in Phase 1 a plain
`InferenceClient`, which is never reached by a test that streams); otherwise as today. New
`clientForPaid(PaidProvider p) => clientFor(p.provider)` with `model: p.defaultModel` passed
through a new optional `model` parameter of `clientFor` (default unchanged). The router gets
`clientForPaid`.

#### 6. Router branch
**File**: `lib/services/model_router.dart`
**Changes**: new optional constructor parameter `InferenceClient Function(PaidProvider)?
clientForPaid` (null → paid ids resolve as unknown, so old test wiring is unaffected). Order in
every lookup: OpenRouter → paid → custom → catalog.
- `_client`: paid → `(clientForPaid(p), p.defaultModel)`.
- `readiness`: paid → key saved ? ready : noKey (and unknown when `clientForPaid` is null).
- `providerName`: paid → `p.name`.
- `providerOptions`: paid ids join `names` (keys checked with the rest); sort unchanged
  (OpenRouter first, then by name).
- `limitsFor`: paid → `ProviderLimits.none`.
- `modelsFor`: paid → suggested models first (`ModelOption(..., paid: true)`), then live models the
  filter `offers`, deduped by id; live errors → `liveError`; returned with `paid: true`.

**File**: `lib/services/model_router.dart` (`ModelOption`, `ProviderModelList`)
**Changes**: add `bool paid = false` to both.

#### 7. Reserve the ids against the catalog
**File**: `tools/providers/refresh_catalog.py`
**Changes**: drop source entries whose id is `anthropic`, `openai` or `xai` (documented beside the
existing Anthropic-API exclusion).
**File**: `lib/services/providers_controller.dart`
**Changes**: `_takenIds` includes `paidProviderIds` (a custom provider can never be slugged to
`anthropic`; custom ids are `custom-…` already, this is belt and braces).

#### 8. Tests
- `test/inference_client_test.dart` (extend) / `test/paid_provider_requests_test.dart` (new), all
  with `MockClient` and `InMemorySecureKeyStore`:
  - **Invariant:** the exact JSON body keys and values of `streamChat` (with and without
    `lightReasoning`) and `generate` for `InferenceProvider.openRouter`, a catalog provider
    (`testCatalog()` Groq) and a custom provider are unchanged (`temperature`, `max_tokens`,
    `stream`, `reasoning` only for OpenRouter, `usage`/`stream_options` as before); headers
    unchanged.
  - OpenAI body: `max_completion_tokens`, no `temperature`, `stream_options`, `reasoning_effort`
    `none` for `gpt-5.4-mini`, absent for `gpt-4.1-mini`, absent when reasoning is on.
  - xAI body: `max_tokens`, `temperature`, no `stream_options`, `reasoning_effort` `none` for
    grok-4.3, `low` for grok-4.7, absent for `…-non-reasoning`.
  - 400 then success: the second request has no reasoning field; a third request for the same
    model skips it at once; OpenRouter never retries.
  - Refusal: `finish_reason: content_filter` and `delta.refusal` → content yielded then
    `provider_refused`; for a catalog provider the same stream ends normally (invariant).
  - xAI cumulative usage on three chunks → `onUsage` called once with the last values.
  - Paid wording for 429 (rate and `insufficient_quota`) and 402; free wording unchanged for
    OpenRouter/catalog.
- `test/reasoning_forms_test.dart` (new): every table row, `provider/` prefix and case handling.
- `test/paid_providers_test.dart` (new): registry ids match `InferenceProvider.idPattern`, unique,
  disjoint from the bundled catalog ids (loads `assets/providers/free-providers.json`) and never
  `custom-`; default model is `suggested.first`; live filters keep/drop sample ids.
- `test/provider_model_choice_test.dart` / `test/support/model_router.dart`: `testRouter` passes
  `clientForPaid: services.clientForPaid`. New cases: paid id resolves with default model;
  readiness noKey→ready after `writeProviderKey('openai', …)`; `providerOptions` includes OpenAI
  only with a key and keeps OpenRouter first; `modelsFor('openai')` = suggested then filtered live
  (embedding/tts ids dropped); backup on xAI when turns' OpenRouter hits a 429 (`backupOf` ready);
  a router built without `clientForPaid` reports `anthropic` as unknown.
- `test/credential_boundaries_test.dart` (extend): OpenAI/xAI keys are sent only to their own
  hosts, as `Authorization: Bearer`, and never to OpenRouter or a catalog host.
- `test/diagnostic_logger_test.dart` (or the existing redaction test file): `sk-ant-api03-…`,
  `sk-proj-…`, `xai-…` and `x-api-key: …` are redacted.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes (format, analyze, all tests, APPDATA decoy check): `pwsh tools/check.ps1`
- [x] New/changed tests pass alone: `cd client; flutter test test/inference_client_test.dart test/paid_provider_requests_test.dart test/reasoning_forms_test.dart test/paid_providers_test.dart test/provider_model_choice_test.dart test/credential_boundaries_test.dart`
- [x] Invariant tests for OpenRouter/catalog/custom request bodies pass unchanged
- [x] `python tools/providers/refresh_catalog.py --help` (or its test, if any) still runs

#### Manual Verification:
- [ ] None needed beyond review: no UI yet. (Optional, if the user has an OpenAI or xAI key: a
      debug run with the key written by Phase 3 UI is deferred to Phase 3.)

**Implementation Note**: After automated verification passes, pause for the human to confirm
before Phase 2.

---

## Phase 2: Anthropic Messages adapter

### Overview
`AnthropicClient extends InferenceClient` speaks the native Messages API for key tests, model lists,
`generate` (characters, card repair, lorebook) and `streamChat` (turns, checks, summaries,
outlines, story map). `AppServices.clientFor` returns it for `InferenceApi.anthropicMessages`.

### Changes Required:

#### 1. The adapter
**File**: `lib/services/anthropic_client.dart` (new)
**Changes**:
- Headers: `x-api-key: <key>`, `anthropic-version: 2023-06-01` (constant
  `anthropicApiVersion`), `content-type: application/json`. **Never** an `Authorization` header.
- Messages: every `system` message's content joined (blank line) into top-level `system`; the
  rest mapped in order with consecutive same-role messages merged (blank line). If the first
  non-system message is not `user`, prepend nothing and let the API reject (cannot happen with
  today's prompts; asserted in a test).
- Body: `model`, `system`, `messages`, `max_tokens` (always), `stream: true` (streamChat); no
  `temperature`/`top_p`/`top_k`; light reasoning fields from `lightReasoningFields` when asked.
  Same one-time 400 retry without reasoning fields and per-client memory as Phase 1 (shared helper
  or duplicated small logic in the subclass).
- `testConnection`: authenticated `GET $baseUrl/models?limit=1`; 401/403 → false; other errors
  throw as today.
- `listModels`: `GET $baseUrl/models?limit=1000`, follow `has_more`/`last_id` with `after_id` up to
  5 pages; item → `OpenRouterModel(id, name: display_name ?? id, contextLength: max_input_tokens)`.
- `generate`: non-streaming `POST $baseUrl/messages`; joins `content[]` items of `type: text`;
  `stop_reason: refusal` → `provider_refused`; empty → the existing "returned no generated content".
- `streamChat` SSE by `event.event`:
  - `message_start` → remember `message.usage.input_tokens` (+ `cache_read_input_tokens`,
    `cache_creation_input_tokens` when present).
  - `content_block_delta` with `delta.type == 'text_delta'` → yield `delta.text`; other delta types
    (thinking, signature) ignored.
  - `message_delta` → `usage.output_tokens` (cumulative) and `delta.stop_reason`.
  - `message_stop` → report usage once via `onUsage` (cost null), then by stop reason:
    `max_tokens` or `model_context_window_exceeded` → throw `truncatedCode`; `refusal` → throw
    `refusedCode`; anything else → end.
  - `ping`, `content_block_start/stop` → ignored. `error` → `streamErrorLimitKind(error)` → limit;
    `overloaded_error` → `provider_unavailable` text; else `provider_stream_error`.
  - Stream ends without `message_stop` → `provider_disconnected` (as the base's catch-all).
  - Same timeout/malformed/disconnect handling as the base class.
- HTTP errors: reuse `InferenceException.forStatus(..., paid: true)`; additionally read the body of
  a 400 (capped 16 KiB, never shown or logged) and map a body naming `credit balance` to the 402
  message (`provider_payment_required`). 529 falls into `>= 500` (unavailable).

#### 2. Wiring
**File**: `lib/services/app_services.dart`
**Changes**: `clientFor` returns `AnthropicClient(provider: …, readKey: keyStore.keyReaderFor(id),
httpClient: httpClient, model: …, timeout: timeouts.openRouter)` for `anthropicMessages`.
Expose a top-level `InferenceClient buildInferenceClient(InferenceProvider, {required
ProviderKeyReader readKey, http.Client? httpClient, String? model, double? temperature, int?
maxOutputTokens, Duration? timeout})` in `lib/services/inference_client_factory.dart` (new) that
both `AppServices.clientFor` (non-OpenRouter branch) and the playtest use.

#### 3. Tests
**File**: `test/anthropic_client_test.dart` (new), `MockClient` + `test/support/sse.dart`:
- Request: URL `…/v1/messages`, headers `x-api-key`, `anthropic-version`, no `Authorization`;
  `system` hoisted; three consecutive user messages merged into one; no `temperature`;
  `max_tokens` present; light reasoning `thinking.disabled` for Haiku 5.5, `output_config.effort
  low` for Opus 5.5, nothing when reasoning on.
- Stream: text deltas yielded in order; thinking deltas ignored; usage reported once with input +
  output; `max_tokens` → content then `provider_truncated` with usage reported; `refusal` →
  `provider_refused`; `error` event `rate_limit_error` → limit (backup-eligible);
  `overloaded_error` → unavailable; missing `message_stop` → disconnected; malformed JSON →
  malformed.
- HTTP: 401 → `provider_auth`; 429 → rate limit with `retry-after`; 400 "credit balance is too
  low" → `provider_payment_required`; 400 for reasoning field → one retry without it.
- `testConnection` true/false; `listModels` follows pagination and reads `display_name`.
- `generate` joins text blocks.
- Through `DirectTurnProvider` (reuse `test/support/turn_stream.dart` patterns): a turn with an
  Anthropic campaign streams narration, records usage, keeps a cut-off reply (#481), and a summary
  (#475) is written using the Anthropic client.
- `test/credential_boundaries_test.dart`: Anthropic key only in `x-api-key`, only to
  `api.anthropic.com`.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh tools/check.ps1`
- [x] `cd client; flutter test test/anthropic_client_test.dart test/credential_boundaries_test.dart test/turn_providers_test.dart`
- [x] Invariant tests from Phase 1 still pass unchanged

#### Manual Verification:
- [ ] (Only if the user has an Anthropic key; they may not.) Deferred to Phase 4's live checks.

**Implementation Note**: Pause for human confirmation before Phase 3.

---

## Phase 3: Providers page, controller and picker

### Overview
The player-facing part: a **Paid providers** group with three cards that save/test/remove keys and
offer Use for stories; the key step, filters and picker understand paid providers.

### Changes Required:

#### 1. Controller
**File**: `lib/services/providers_controller.dart`
**Changes**:
- New optional constructor parameter `InferenceClient Function(PaidProvider)? paidClientFor`
  (app: `services.clientForPaid`); `supportsPaid => paidClientFor != null`;
  `List<PaidProvider> get paidProviders`.
- `load`: include `paidProviderIds` in `providersWithKeys`.
- Id-based key actions used by both card kinds: `saveKeyFor(String id, String key)`,
  `removeKeyFor(String id)`; the existing `saveKey(CatalogProvider, …)`/`removeKey(CatalogProvider)`
  delegate to them (signatures and behaviour unchanged).
- `testPaid(PaidProvider p) => _test(p.id, p.name, () async => paidClientFor!(p), close: true,
  missingSetup: () => 'Save the key again')`.
- `canPlay`: a paid id plays when its key is saved.
- `providerNameOf(id)` helper used by `_ContinueButton._nameOf` (paid names included).

#### 2. Shared key controls
**File**: `lib/screens/widgets/provider_key_controls.dart` (new)
**Changes**: extract from `_ProviderTile` the key field, Save/Replace, Test, Remove (with its
confirm dialog), error line and `UseForStoriesButton` into `ProviderKeyControls(id, name,
controller, onSave, onTest, onRemove)`, keeping every widget `Key` (`provider-key-$id`,
`provider-save-$id`, `provider-test-$id`, `provider-remove-$id`, `provider-remove-confirm`) and
every message text. `_ProviderTile` uses it (no visible change).

#### 3. Paid providers section
**File**: `lib/screens/widgets/paid_provider_widgets.dart` (new)
**Changes**: `PaidProvidersSection(controller, open)` with heading **Paid providers**
(`Key('providers-paid')`) and the line "Your own account with the provider. You pay it for what you
use; AzeRPG shows the tokens each session used." One `PaidProviderTile` per provider
(`Key('provider-tile-<id>')`): summary "Paid · needs a card"; badges Used for stories and key
status; facts: default story model, "Temperature: not sent; the model uses its own" for Anthropic
and OpenAI, the provider's `notes`; **Get a key** (`provider-get-key-<id>`) opens `keysUrl`,
**Website**; then `ProviderKeyControls`.

**File**: `lib/screens/providers_page.dart`
**Changes**: right page order becomes Easy to start → **Paid providers** (when
`controller.supportsPaid` and the filters allow: "Has a key" filters cards by key; "No card
needed" and "Always free" hide the whole group) → custom providers → tiers. `_ContinueButton._nameOf`
uses the controller helper. Intro text unchanged.

**File**: `lib/main.dart` (`ProvidersController(...)` at :561)
**Changes**: pass `paidClientFor: services.clientForPaid`.

#### 4. Picker wording
**File**: `lib/screens/widgets/provider_model_picker.dart`
**Changes**: `modelDetails`: `model.paid` → "Paid (your account)" instead of "Not in the free
list"; live-error line for a paid list: "Showing the models AzeRPG suggests. $error".

### Tests
- `test/providers_page_test.dart` (extend; uses its existing fake key store and link opener):
  the Paid providers heading and three cards appear after Easy to start; save → status "Key saved"
  and the first saved key makes it "Used for stories" when none can play; Test with a `MockClient`
  answering 200/401 → "Key tested OK"/"Key rejected"; Remove with confirm; Get a key opens the
  right URL; "No card needed" hides the group; "Has a key" shows only paid cards with keys;
  Continue enables after an xAI key. Existing catalog/OpenRouter/custom expectations unchanged
  (invariant: their keys, order and texts).
- `test/provider_model_picker_test.dart`: an OpenAI campaign lists suggested models first with
  "Paid (your account)"; live list error text.
- `test/custom_providers_test.dart`: a custom provider named "OpenAI" gets a `custom-openai` id
  (no clash).

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh tools/check.ps1`
- [x] `cd client; flutter test test/providers_page_test.dart test/provider_model_picker_test.dart test/custom_providers_test.dart test/custom_providers_page_test.dart test/key_before_campaign_test.dart`

#### Manual Verification (desktop debug run, `flutter run -d windows --dart-define=AZERPG_PROVIDER_MODE=direct`):
- [ ] Tools › Providers shows Paid providers with Anthropic, OpenAI, xAI (Grok); layout fine in
      light and dark themes and at a narrow window width.
- [ ] Get a key opens each provider's key page in the browser.
- [ ] Saving a fake key (e.g. `sk-test`) then Test key shows "Key rejected" with the provider's
      name; Remove asks first and removes.
- [ ] OpenRouter, Easy to start and custom-provider cards look and behave as before.

**Implementation Note**: Pause for human confirmation before Phase 4.

---

## Phase 4: Recall playtest, docs and live verification

### Overview
Let the recall playtest run with the new ids, write the ADR and docs, and verify live with real
keys where the user has them.

### Changes Required:

#### 1. Playtest
**File**: `tool/playtest/recall_playtest_test.dart`
**Changes**: `_provider()` resolves `paidProvider(id)?.provider` before the catalog (also for
`_BACKUP_PROVIDER`); `clientFor` uses `buildInferenceClient` (so Anthropic gets `AnthropicClient`);
the router gets `clientForPaid`; default `_MODEL` for a paid provider is its `defaultModel` when
`AZERPG_PLAYTEST_MODEL` is unset; `_price()` stays "price unknown (tokens only)". Keys still go into
`InMemorySecureKeyStore` only. Header comment lists the new ids.

#### 2. ADRs
**File**: `docs/decisions/ADR-015-built-in-paid-providers.md` (new)
**Changes**: context (#508), decisions (registry; `InferenceProvider` fields; Anthropic native
adapter as an `InferenceClient` subclass and why not the compat endpoint; `anthropic-version`
pin; light-reasoning tables + one-time 400 retry; temperature not sent to Anthropic/OpenAI;
output field per provider; refusal code; tokens-only usage; paid limit wording; id reservation;
web out of scope), consequences, and the "revisit" list from Decisions Made Autonomously below.
**File**: `docs/decisions/ADR-014-multiple-inference-providers.md`
**Changes**: Consequences line :138 becomes "Out of scope, as for the epic: embeddings, image and
speech models. Providers with the Anthropic API were added by ADR-015 (#508)."; add a decision 12
pointer to ADR-015.

#### 3. Docs
- `docs/platform-support.md`: Provider modes `direct` row and text name "OpenRouter, a paid
  provider (Anthropic, OpenAI, xAI), a free catalog provider or a custom provider"; the Tools ›
  Providers section (~:520-542) describes the Paid providers group; a table "Paid providers"
  listing for each: API, default model, key check, light reasoning form, temperature sent?,
  usage, cost (tokens only), refusal handling, web build not supported.
- `docs/architecture/llm-orchestration.md`, `docs/architecture/system-overview.md`: the provider
  resolution order and the Anthropic adapter.
- `docs/operations/observability.md`: new code `provider_refused`; `provider_payment_required`
  now also from Anthropic's 400 "credit balance".
- `docs/operations/testing-strategy.md`: playtest accepts `anthropic`, `openai`, `xai`.
- `docs/architecture/portable-bundle.md`: a campaign naming a paid provider exports its id, never
  the key; an older app shows the unknown-provider message.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh tools/check.ps1`
- [x] Playtest is skipped without a key: `cd client; flutter test tool/playtest/recall_playtest_test.dart` (no `AZERPG_PLAYTEST_KEY`)
- [x] With a fake OpenAI-compatible server (`python tools/fake_openrouter.py`):
      `AZERPG_PLAYTEST_KEY=x AZERPG_PLAYTEST_PROVIDER=openai AZERPG_PLAYTEST_BASE_URL=http://127.0.0.1:<port>/api/v1 flutter test tool/playtest/recall_playtest_test.dart` completes (same for `xai`)
- [x] `docs/decisions/ADR-015-built-in-paid-providers.md` exists and ADR-014 links it

#### Manual Verification (live; needs keys):
The user has an OpenRouter key; they may **not** have Anthropic, OpenAI or xAI keys. Each block
below runs only for a provider whose key the user has; any block not run is listed as "not
verified live" in the PR.
- [ ] OpenRouter regression (key available): a turn, a cut-off reply with a low max output, a
      summary and the session usage bar behave exactly as before.
- [ ] For each of Anthropic / OpenAI / xAI with a key:
  - [ ] Save + Test key → "Key tested OK"; a wrong key → "Key rejected".
  - [ ] Use for stories, new campaign, play 3 turns in direct mode; narration streams.
  - [ ] Advanced mode: session usage bar shows requests and tokens; tokens roughly match the
        provider's console (xAI: not doubled).
  - [ ] Max output 64 → the cut-off reply is kept with the cut-off notice (#481).
  - [ ] Story summaries on: a summary is written (#475); outline and a generated character card
        work (watch Anthropic for truncation from default thinking).
  - [ ] Reasoning switch on, then off: both play; with it off, the request carries the light form
        (check with the Last prompt view / turn event log, not the key).
  - [ ] Backup: set the paid provider as backup of an OpenRouter campaign and force a 429 on the
        primary (e.g. a rate-limited free model) → the turn switches with the notice.
  - [ ] Recall playtest: `AZERPG_PLAYTEST_KEY=<key> AZERPG_PLAYTEST_PROVIDER=<id> flutter test tool/playtest/recall_playtest_test.dart` passes.
- [ ] Export a campaign that uses a paid provider: the bundle holds the provider id, no key; the
      diagnostic log after an auth error shows no key text.
- [ ] If any light-reasoning value or `max_completion_tokens`/`max_tokens` choice is rejected live,
      fix the table/constant (one line) and record it in ADR-015.

---

## Testing Strategy

### Unit Tests:
- Request shaping per provider (body fields, headers), the invariant for OpenRouter/catalog/custom.
- Reasoning tables and the one-time 400 retry.
- Anthropic SSE parsing: text, usage, stop reasons, errors, pagination of `/models`.
- Router resolution order, readiness, options, model lists, backup on a paid provider.
- Registry sanity (ids, no collision with the bundled catalog), redaction of all key shapes.

### Integration Tests:
- `DirectTurnProvider` over a mocked Anthropic stream: narration, usage events, cut-off kept,
  summary written; over a mocked OpenAI stream: refusal surfaces `provider_refused`.
- Providers page widget tests for the paid group with the existing in-memory key store.
- All tests use `InMemorySecureKeyStore`, `MemoryDatabase` and `MockClient`; none read or write
  `%APPDATA%` (the check script's decoy check enforces it).

### Manual Testing Steps:
1. Run the Phase 3 UI checks on Windows desktop.
2. Run the Phase 4 live checks for each provider with a key (OpenRouter regression always).
3. Run the recall playtest per provider with a key.

## Performance Considerations

- One extra request only when a model rejects the light-reasoning field, once per model per client.
- Anthropic `/models` pagination is capped at 5 pages; model lists load only in the picker.
- No extra work on turns for OpenRouter/catalog/custom.

## Migration Notes

- No schema change, no settings migration: new provider ids are strings in existing JSON; keys use
  the existing `provider_api_key_<id>` names. Downgrade: an older app shows "This choice names a
  provider AzeRPG does not know (anthropic)" before the turn, as for any unknown id.
- Rollback: revert the PR; saved paid keys stay in secure storage unused and harmless.

## Decisions Made Autonomously

1. **Anthropic transport (research OQ1).** Choice: native Messages API adapter
   (`AnthropicClient extends InferenceClient`). Rationale: the OpenAI-compat endpoint is
   documented as not production-ready, ignores `reasoning_effort`, rejects adaptive thinking and
   still 400s on temperature, so issue point 5 (light reasoning) cannot be met through it; a
   subclass keeps one type for `ModelRouter` and all callers. Revisit if Anthropic declares the
   compat endpoint production-ready with thinking control, which would let the adapter be deleted.
2. **Where the built-ins live (OQ2).** Choice: hand-written `InferenceProvider` constants plus a
   `paid_providers.dart` registry and a new router branch (OpenRouter → paid → custom → catalog);
   the catalog format is untouched and the refresh script drops the three ids. Rationale: the
   catalog is generated from a free-only source that requires a tier and free models. Revisit if a
   fourth/fifth paid vendor is added (a data file may then beat code constants).
3. **Temperature (OQ3).** Choice: not sent to Anthropic or OpenAI (`sendsTemperature: false`);
   sent to xAI; the paid card says "Temperature: not sent; the model uses its own" and docs say
   so; the campaign temperature control is unchanged. Rationale: Claude 5.x and OpenAI reasoning
   models reject non-default temperature; per-model handling adds risk for little story value.
   Revisit if players want temperature on gpt-4.1-family models, or if xAI rejects it live.
4. **Lightest reasoning per provider (OQ4).** Choice: a small bundled model-prefix table
   (`reasoning_forms.dart`): OpenAI `none` (gpt-5.1+), `minimal` (gpt-5 base), `low` (o-series),
   omitted otherwise; xAI `none` (grok-4.3), `low` (4.5–4.7, grok-3-mini), omitted for
   non-reasoning ids; Anthropic `thinking: disabled`, Sonnet 5.5 `between_tools` + effort `low`,
   Opus 5.5/Fable effort `low`. On a 400, retry once without the field and remember the model.
   Rationale: no extra `/models` request per turn; the retry makes unknown/future models safe.
   Revisit if live tests show a value rejected (edit the table) or the retry fires often (then read
   `/models` capabilities instead).
5. **"Reasoning back on" (OQ5).** Choice: send nothing; each provider's default applies.
   Rationale: matches OpenRouter's behaviour today and the setting's meaning ("let the model
   reason"). Revisit if Anthropic adaptive thinking with the 2048 default output budget causes
   frequent cut-offs; then raise the budget for that case or document a higher max output.
6. **Output token field (OQ6).** Choice: OpenAI `max_completion_tokens`; xAI and Anthropic
   `max_tokens`; default budget 2048 unchanged. Rationale: OpenAI deprecates `max_tokens` and
   rejects it on reasoning models; xAI's docs do not state the newer field; Anthropic requires
   `max_tokens`. Revisit if xAI rejects `max_tokens` live (flip one enum value) or cut-offs are
   common.
7. **Default story models (OQ7).** Choice: Anthropic `claude-haiku-5-5`, OpenAI `gpt-5.4-mini`,
   xAI `grok-4.3`. Rationale: cheapest current tier that writes well and accepts the lightest
   reasoning (`disabled`/`none`); Haiku 5.5 matches the app's OpenRouter default. Revisit after the
   live playtest if story quality or JSON adherence is poor (OpenAI next choice: `gpt-5.6-terra`;
   xAI: `grok-4.7`).
8. **Cost (OQ8, issue point 6).** Choice: tokens only, no bundled price table; the existing
   "Session usage · N requests · X tokens" text is used. Rationale: prices change, Haiku 5.5 is
   priced "from" (tiers), and a stale table would show players wrong money; tokens are exact.
   Revisit with a follow-up issue if players ask for dollars (xAI's `/models` prices could feed a
   live price without a table).
9. **Model lists (OQ9).** Choice: suggested models first (3–4 per provider, default first), then
   the live `/models` list filtered to chat models (OpenAI by id prefix and excluded words, xAI
   `grok-` minus image/video, Anthropic `claude-`); Anthropic list paginated (limit 1000, ≤5 pages)
   using `display_name`. Rationale: the live lists hold many non-chat models. Revisit if a filter
   hides a valid chat model (adjust words) or suggested ids go stale.
10. **Refusals (OQ10).** Choice: new code `provider_refused` with "`<Provider>` declined to write
    this reply. Try rewording your action, or choose another model."; raised only for the three
    paid providers (Anthropic `stop_reason: refusal`, OpenAI/xAI `finish_reason: content_filter` or
    a `refusal` delta), after any text already streamed; not a limit, so no backup switch.
    Rationale: the issue asks for a clear refusal message; gating keeps OpenRouter/catalog
    behaviour unchanged. Revisit if OpenRouter players need the same message (would change the
    invariant deliberately).
11. **`anthropic-version` (OQ11).** Choice: pin `2023-06-01` in one constant. Rationale: the
    long-stable version; the app never sends temperature, so the newer version's stricter rule is
    moot. Revisit if live tests show `output_config`/`between_tools` need `2026-10-21`; switch the
    constant and re-run the Anthropic tests.
12. **xAI Chat Completions deprecation (OQ12).** Choice: build on Chat Completions. Rationale: it
    still works with no shutdown date and reuses the shared client; Responses would need a third
    wire format. Revisit when xAI announces a shutdown date.
13. **Errors (OQ13).** Choice: reuse `forStatus` with a new `paid` flag for wording ("rate limit
    was reached" / "quota or spending limit is used up… add credit"); Anthropic 400 bodies are read
    (capped, never shown/logged) only to map "credit balance" to the out-of-credit message; 529 and
    in-stream `overloaded_error` → unavailable. Rationale: smallest change that gives clear text;
    free-provider wording unchanged. Revisit if xAI's credit-exhausted reply is found to be a
    different status/body.
14. **Key test (OQ14).** Choice: authenticated `GET /models` for all three (Anthropic with
    `x-api-key` + `anthropic-version`, `?limit=1`). Rationale: free and does not use quota.
    Revisit if a provider lists models without a key (then use a one-token request).
15. **Web build/CORS (OQ15).** Choice: out of scope; no browser-access header. Rationale: web is
    not a supported platform and ADR-014 already leaves CORS out. Revisit if a web release is
    planned.
16. **Redaction (OQ16).** Choice: no code change; add tests proving `sk-ant-…`, `sk-proj-…`,
    `xai-…` and `x-api-key: …` are masked. Rationale: current patterns already cover them. Revisit
    if a test fails (add an explicit `xai-` pattern).
17. **Playtest (OQ17).** Choice: accept the three ids (main and backup), build clients through the
    shared `buildInferenceClient`, default model = provider default, price stays "tokens only".
    Rationale: matches Decision 8 and keeps keys in memory only. Revisit with Decision 8.
18. **ADR (OQ18).** Choice: new ADR-015 for the paid providers; ADR-014's out-of-scope line amended
    to point at it. Rationale: the change is a new decision, not a tweak of ADR-014's catalog
    design. Revisit: none expected.
19. **Usage double counting on xAI (found while planning).** Choice: xAI asks for no usage field
    (`StreamUsageRequest.none`) and the client keeps the last usage seen and reports it once
    (`cumulativeUsage: true`); other providers unchanged. Rationale: xAI's docs show usage on
    stream chunks, and reporting each would inflate session tokens. Revisit if live xAI shows no
    usage at all (switch to `streamOptions`).
20. **"Paid providers" placement and filters (UI judgment).** Choice: after "Easy to start",
    before custom providers; "No card needed" and "Always free" hide the group; "Has a key"
    filters it. Rationale: paid cards are the next most likely pick and should stay apart from the
    free catalog, as the issue asks. Revisit after user feedback on the page.
21. **Light reasoning scope (UI/behaviour judgment).** Choice: only story turns, narrative checks
    and summaries ask for light reasoning (as today); outlines, story map and `generate()` send the
    provider default. Rationale: keeps OpenRouter behaviour identical and matches the issue
    (turns + summaries). Revisit if Anthropic outlines/character cards get cut off by default
    thinking in the live check.
22. **Shared key controls (refactor judgment).** Choice: extract the key field and buttons from
    `_ProviderTile` into `ProviderKeyControls`, keeping all widget keys and texts, and add id-based
    `saveKeyFor`/`removeKeyFor` with the old methods delegating. Rationale: avoids duplicating the
    key UI for paid cards without changing existing tests. Revisit if the extraction breaks an
    existing widget test (then duplicate instead).
23. **Live verification without keys.** Choice: live checks are per provider and only run where the
    user has a key; unrun blocks are listed as "not verified live" in the PR; automated coverage
    uses mocked streams. Rationale: the user has an OpenRouter key and may not have the others.
    Revisit when keys are available: run Phase 4's manual block before closing #508.

## References

- Issue: GitHub mthous72/AzeRPG #508
- Research: `thoughts/shared/research/2026-12-12-issue-508-major-providers-research.md`
- Epic plans: `thoughts/shared/plans/2026-12-11-issue-442-provider-neutral-client-plan.md` …
  `2026-12-11-issue-449-one-providers-page-plan.md`; `2026-12-11-issue-447-custom-providers-plan.md`
- Light reasoning: `thoughts/shared/plans/2026-12-12-issue-499-summary-reasoning-plan.md`
- Recall playtest: `thoughts/shared/plans/2026-12-12-issue-488-recall-tests-plan.md`
- Similar implementation: `lib/services/openrouter_client.dart` (subclass of `InferenceClient`),
  `lib/services/model_router.dart:378-415` (resolution order)
