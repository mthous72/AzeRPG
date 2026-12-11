# One chat client for any OpenAI-compatible provider (#442) Plan

First child of epic #449 (play with free inference providers). Records ADR-014.

## Research: where OpenRouter is built in

- `client/lib/services/openrouter_client.dart`: `OpenRouterClient` had the fixed base URL
  `https://openrouter.ai/api/v1` (overridable for tests and `AZERPG_OPENROUTER_BASE_URL` smoke
  runs), the `X-Title: AzeRPG` header, `testConnection()` on `GET /key`, `listModels()` on
  `GET /models`, `generate()` (non-streaming), `streamChat()`/`streamGenerate()` (SSE) with the
  OpenRouter-only body field `usage: {include: true}`, and `OpenRouterUsage.fromJson` reading
  `usage.cost`. Every error message says "OpenRouter". The key comes from
  `SecureKeyStore.readOpenRouterKey()`. No `transforms` or provider-routing fields are sent today.
- Callers that only need "a chat client": `DirectTurnProvider` (turns, checks, opening),
  `OutlineService`, `CharacterGenerator`, `OpenRouterCardRepairer`, `StoryMapBuilder`,
  `TurnStreamClient`, `OpenRouterConnectionController` (key test), `OpenRouterModelCatalog` and
  the model picker (model list), `user_messages.dart` (player-safe messages).
- `AppServices.openRouterClient` builds the single client; `ProviderMode.resolve` (#438) picks
  offline/direct by build type and is not touched.
- `SessionCost` always showed a dollar amount, counting unpriced requests as "not priced".
- Tests: ~41 test files build `OpenRouterClient(keyStore:, baseUrl:, httpClient:)`;
  `FakeOpenRouterClient implements OpenRouterClient`; `OpenRouterClient.statusError` is used by
  `json_http_clients_test.dart`.

## Decisions

1. **Provider description** `InferenceProvider` (new `inference_provider.dart`): `id`, `name`,
   `baseUrl`, `keyCheck` (`keyEndpoint` / `modelList` / `tinyRequest`), `listsModels`,
   `reportsCost`, `streamUsage` (`openRouter` / `streamOptions` / `none`), `extraHeaders`.
   Defaults describe a plain OpenAI-compatible provider (model-list key check, `stream_options`
   usage, no cost, no extra headers). `InferenceProvider.openRouter` is the built-in description;
   `withBaseUrl` points a description at a fake. Plain const data, so the catalog (#443) can be
   generated as `const InferenceProvider(...)` entries or parsed from JSON later.
2. **One client** `InferenceClient` (new `inference_client.dart`) takes the description plus a
   `ProviderKeyReader` (`Future<String?> Function()`), so the key-per-provider store (#444) only
   has to hand each client its own reader; a client can never reach another provider's key.
   It holds all request logic moved from `OpenRouterClient`, parameterised by the description.
3. **Thin rename, not a tree rename.** `OpenRouterClient` stays as a subclass that fixes the
   provider to OpenRouter and the key to `readOpenRouterKey`, with the same constructor, so the
   ~41 test files and `AppServices` are untouched. `OpenRouterException` / `OpenRouterUsage`
   remain as typedefs of `InferenceException` / `InferenceUsage`. Services now accept
   `InferenceClient` (parameter names such as `openRouter:` are left as they are; #446 renames
   them when it wires per-task providers). `OpenRouterModel` keeps its name: it already parses a
   generic `/models` item (only `id` is required).
4. **Body fields / headers.** `usage: {include: true}` and `X-Title` go only to providers whose
   description asks for them (only OpenRouter). Generic providers get
   `stream_options: {include_usage: true}`; `StreamUsageRequest.none` sends neither, for strict
   providers. Every other body field (model, messages, temperature, max_tokens, stream) and
   every token budget is unchanged.
5. **Key test fallback.** `/key` for OpenRouter; authenticated `GET /models` by default; a
   one-token chat request (`max_tokens: 1`, the client's model) for providers with no model list.
   401/403 = rejected, other failures = outage, as before.
6. **Cost.** `usage.cost` is read only when `reportsCost`. `SessionCost.hasCost` is false once
   requests exist and none was priced; the summary then reads
   `Session usage · N requests · Xk tokens` and the tooltip drops the OpenRouter wording. Mixed
   sessions keep today's "N not priced". Before any request it still says `$0.00 so far`
   (only OpenRouter is wired in the app until #446).
7. **Messages** name `provider.name`, so OpenRouter's text is byte-for-byte the same.
8. **ADR number**: ADR-014 (ADR-013 is simple mode). ADR-007 gets an amendment note.

## Changes

- New: `client/lib/services/inference_provider.dart`, `client/lib/services/inference_client.dart`,
  `client/test/inference_client_test.dart`, `docs/decisions/ADR-014-multiple-inference-providers.md`.
- `openrouter_client.dart`: now the OpenRouter subclass, typedefs, `configuredOpenRouterBaseUrl`,
  static `statusError`; re-exports `inference_client.dart`.
- Services/screens retyped to `InferenceClient` / `InferenceException` / `InferenceUsage`.
- `session_cost.dart`, `conversation_page.dart` (`_SessionCostBar`): tokens-only display.
- `test/support/fakes.dart`: `FakeOpenRouterClient implements InferenceClient` (+ `provider`).
- `test/session_cost_test.dart`: unpriced test now mixed; new tokens-only test.
- Docs: ADR-007 amendment, `docs/architecture/llm-orchestration.md`, the dev skill's key rule.

## Tests (`inference_client_test.dart`)

- A fake second provider at `https://free.example/v1` streams a whole direct turn through
  `TurnStreamClient`; every request goes to that URL with that provider's key; usage arrives
  with no cost.
- OpenRouter-only `usage` and `X-Title` go to OpenRouter only; the second provider gets
  `stream_options`; a `none` provider gets neither.
- Usage without cost works; a non-cost provider's `cost` is ignored; OpenRouter's cost is read.
- Key test: `/key` for OpenRouter, `/models` fallback, one-token fallback, rejection and outage.
- No key → nothing sent; no model list → `provider_unsupported` without a request.

## Deferred

- #443 catalog (descriptions for free providers), #444 per-provider keys (and the key reader for
  them), #445 Providers page and wording ("OpenRouter settings", connect banner), #446 choosing a
  provider/model per campaign and task (and renaming `openRouter:` parameters,
  `openRouterClient`, showing tokens-only from the start), #447 custom providers, #448 rate-limit
  fallback. Web CORS is noted in ADR-014 and out of scope.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root (pub get, format, analyze, tests).
