# ADR-015: Built-in Paid Providers

## Status

Accepted (2026-12-12). Issue [#508](https://github.com/mthous72/AzeRPG/issues/508); plan
`thoughts/shared/plans/2026-12-12-issue-508-major-providers-plan.md`; research
`thoughts/shared/research/2026-12-12-issue-508-major-providers-research.md`. Amends
[ADR-014](ADR-014-multiple-inference-providers.md), which left providers with the Anthropic API
out of scope.

## Context

[ADR-014](ADR-014-multiple-inference-providers.md) let a player use OpenRouter, a free catalog
provider or a custom provider. Players with their own paid account at Anthropic, OpenAI or xAI
(Grok) could reach OpenAI and xAI only as a custom provider, with none of their differences
handled, and could not reach Anthropic at all: its native API is not OpenAI's, and its
OpenAI-compatible endpoint is documented as not production-ready, ignores `reasoning_effort` and
rejects the thinking settings the app needs for light reasoning (#481). Each of the three also
differs from the free providers: OpenAI's reasoning models reject `max_tokens` and a
non-default temperature, Claude 5.x models reject a temperature with thinking, xAI reports usage
on every stream chunk as a running total, and all three can refuse a reply. The bundled catalog
is generated from a list of free providers and needs a free tier and free models, so it cannot
hold them.

## Decision

1. **A registry of built-in paid providers.** `client/lib/services/paid_providers.dart` lists
   Anthropic (`anthropic`), OpenAI (`openai`) and xAI (`xai`) as `PaidProvider`s: the
   `InferenceProvider` description, the key page (**Get a key**), website, suggested models (the
   first is the default story model), a one-line note, and a filter for the provider's live
   model list. The descriptions are hand-written constants (`InferenceProvider.anthropic`,
   `.openAi`, `.xai`). The catalog format is unchanged; the refresh script
   (`tools/providers/refresh_catalog.py`) drops the three IDs, and a custom provider never gets
   one (`custom-` prefix, and the controller counts them as taken).
2. **Provider differences are description fields.** `InferenceProvider` gains `api`
   (`chatCompletions` or `anthropicMessages`), `outputTokenField` (`max_tokens` or
   `max_completion_tokens`), `sendsTemperature`, `reasoning` (`ReasoningControl`),
   `reportsRefusals`, `cumulativeUsage` and `paidAccount`. Every default is the behaviour before
   #508, so OpenRouter, catalog and custom providers get the same request bodies and headers;
   tests pin them (`client/test/paid_provider_requests_test.dart`). OpenRouter's light
   reasoning, which was an ID check in the client, is now `reasoning: openRouter`.
3. **Anthropic through its own Messages API.** `AnthropicClient`
   (`client/lib/services/anthropic_client.dart`) extends `InferenceClient`, so `ModelRouter`,
   `TaskModel` and every caller keep one type. It sends the key only in `x-api-key` with
   `anthropic-version: 2023-06-01` (one constant, `anthropicApiVersion`), never an
   `Authorization` header; joins the system messages into `system` and merges consecutive
   messages of one role; always sends `max_tokens`; reads the named stream events
   (`message_start`, `content_block_delta` text only, `message_delta`, `message_stop`, `error`);
   lists models with pagination (at most 5 pages) and `display_name`; tests a key with
   `GET /models?limit=1`. `buildInferenceClient` (`inference_client_factory.dart`) builds the
   right client for a description, for `AppServices.clientFor` and the recall playtest. The
   OpenAI-compatible endpoint was not used: it cannot turn thinking down. The pinned version is
   the long-stable one; the app never sends a temperature, so the newer version's stricter rule
   does not apply.
4. **Light reasoning in each provider's form.** `client/lib/services/reasoning_forms.dart` holds
   a small table by model ID: OpenAI `reasoning_effort` `none` (GPT-5.1 and later), `minimal`
   (GPT-5, -mini, -nano), `low` (o-series), nothing for other models; xAI `none` (grok-4.3),
   `low` (grok-4.5 to 4.7, grok-3-mini), nothing for non-reasoning models; Anthropic
   `thinking: {type: disabled}`, Sonnet 5.5 `between_tools` with `output_config.effort: low`,
   Opus 5.5 and 5.6, Sonnet 5.6 and Fable `output_config.effort: low`. It is asked where it was asked before (story
   turns, narrative checks, story summaries; since #517 a narrative check asks for it whatever
   the switch); with the campaign's reasoning switch on nothing is
   sent and each provider's default applies. A provider other than OpenRouter that answers 400 to
   a request with these fields is asked once more without them, and the model is remembered for
   the client's life: an unknown or newer model still plays. Nothing else is retried.
5. **Temperature and output limit.** No temperature is sent to Anthropic or OpenAI; xAI gets the
   campaign's. The card says "Temperature: not sent; the model uses its own". OpenAI gets
   `max_completion_tokens`; Anthropic and xAI `max_tokens`. The default output budget (2048) is
   unchanged.
6. **Refusals.** A refusal by a paid provider (Anthropic `stop_reason: refusal`; OpenAI or xAI
   `finish_reason: content_filter` or a `refusal` delta) ends the reply, after any text already
   shown, with `provider_refused`: "`<Provider>` declined to write this reply. Try rewording your
   action, or choose another model." It is not a limit, so the backup is not used. OpenRouter and
   free providers keep ending such a stream as before.
7. **Usage, not cost.** All three report tokens, shown as "Session usage · N requests · X tokens".
   No price table is bundled: prices change and a stale table would show wrong money. xAI's
   running total is kept and reported once per request (it is not asked for usage); Anthropic's
   input (with cache tokens) and output tokens are reported once at `message_stop`.
8. **Paid wording for limits and credit.** `InferenceException.forStatus` takes `paid`: a 429
   reads "`<Provider>`'s rate limit was reached" or "Your `<Provider>` quota or spending limit is
   used up. Add credit or raise the limit on `<Provider>`'s site, or choose another provider."; a
   402, and Anthropic's 400 whose body names the credit balance (read capped, never shown or
   logged), read "Your `<Provider>` account is out of credit. Add credit on `<Provider>`'s site,
   or choose another provider." (`provider_payment_required`). 529 and an in-stream
   `overloaded_error` are `provider_unavailable`. Free-provider wording is unchanged.
9. **Routing.** `ModelRouter` takes `clientForPaid` and resolves a stored ID in the order
   OpenRouter, paid provider, custom provider, catalog provider: client and default model,
   readiness (key saved), name, picker option (with a key), model list (suggested models, then
   the live list's chat models), no catalog limits. A paid provider can be a campaign's backup
   (#448). A router built without `clientForPaid` reports the three IDs as unknown.
10. **Providers page.** A **Paid providers** group sits after "Easy to start", before custom
    providers and the tiers, with one card per provider ("Paid · needs a card", **Get a key**,
    **Website**, the default story model, the temperature note, and the same key controls as
    other cards, extracted into `ProviderKeyControls`). **No card needed** and **Always free**
    hide the group; **Has a key** filters it. **Use for stories**, the key step's **Continue** and
    the model picker ("Paid (your account)") work with them.
11. **Keys.** `provider_api_key_anthropic`, `_openai` and `_xai` in secure storage, as for every
    provider (ADR-014 decision 7). No schema or settings migration: the IDs are strings in
    existing JSON. Keys are never exported; `DiagnosticLogger.redact` already masks `sk-ant-…`,
    `sk-proj-…`, `xai-…` and `x-api-key: …` (tests prove it).
12. **Web out of scope.** No `anthropic-dangerous-direct-browser-access` header and no CORS work:
    there is no web build (ADR-010).

## Consequences

- OpenRouter, catalog and custom provider players see no change: the same request bodies,
  headers, key checks, model lists, cost, page order and stored settings.
- A player with a paid key can play every task on Anthropic, OpenAI or xAI, see tokens per
  session, and use one as a backup.
- The light-reasoning table and suggested model IDs go stale as providers release models; each
  change is a one-line edit, and the 400 retry keeps play working meanwhile at the cost of one
  extra request per model per session.
- No dollars are shown for paid providers; players read their bill on the provider's site.
- An older app given a campaign that names a paid provider says it does not know the provider
  before the first turn.
- The live checks of #508 need keys for each provider; any not run are listed in the pull request
  as "not verified live".

## Revisit

- If Anthropic declares its OpenAI-compatible endpoint production-ready with thinking control,
  the adapter could be deleted.
- A fourth or fifth paid vendor may make a data file better than code constants.
- If players want a temperature on gpt-4.1-family models, or xAI rejects a temperature live.
- If a live test shows a light-reasoning value rejected (edit the table) or the retry firing
  often (read `/models` capabilities instead).
- If Anthropic adaptive thinking with the 2048 default output budget cuts replies off often with
  the reasoning switch on: raise the budget for that case or document a higher max output.
- If xAI rejects `max_tokens` live (flip one enum value), or shows no usage at all (switch to
  `stream_options`).
- If story quality or JSON adherence of a default model is poor after the live playtest (OpenAI
  next: `gpt-5.6-terra`; xAI: `grok-4.7`).
- If players ask for dollars: a follow-up issue (xAI's `/models` prices could feed a live price).
- If a live model filter hides a valid chat model, or suggested IDs go stale.
- If OpenRouter players need the refusal message (a deliberate change to the invariant).
- If live tests show `output_config` or `between_tools` need `anthropic-version` `2026-10-21`.
- When xAI announces a shutdown date for Chat Completions.
- If xAI's out-of-credit reply is a different status or body.
- If a provider lists models without a key (then test with a one-token request).
- If a web release is planned (CORS).
