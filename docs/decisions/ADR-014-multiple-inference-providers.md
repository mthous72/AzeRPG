# ADR-014: Multiple Inference Providers

## Status

Accepted (2026-12-11). Issue [#442](https://github.com/mthous72/AzeRPG/issues/442); epic
[#449](https://github.com/mthous72/AzeRPG/issues/449). Amends
[ADR-007](ADR-007-user-owned-openrouter-keys.md), which named OpenRouter as the only provider.
(The epic calls this ADR-013; that number went to simple mode first.)

## Context

AzeRPG needs an OpenRouter key, and OpenRouter's free models allow 50 requests a day. Almost
every free provider listed by [Awesome Free AI APIs](https://github.com/RitOnchain/awesome-free-ai-apis)
(84 of 89) serves the OpenAI chat API, each at its own base URL. The app was built around
OpenRouter: a fixed base URL, the `X-Title` header, the key check at `GET /key`, usage asked for
with OpenRouter's `usage: {include: true}` body field, and the cost read from `usage.cost`.

## Decision

1. **A provider description.** `InferenceProvider` (`client/lib/services/inference_provider.dart`)
   gives a provider's id, name and base URL, and what it supports beyond the chat API:
   - `keyCheck`: OpenRouter's `GET /key`; otherwise an authenticated `GET /models`, or a
     one-token chat request for a provider with no model list;
   - `listsModels`: whether `GET /models` lists its models;
   - `reportsCost`: whether `usage.cost` is a price in US dollars;
   - `streamUsage`: how to ask for a streamed request's usage, as OpenRouter's `usage` field,
     the OpenAI `stream_options: {include_usage: true}` field, or not at all;
   - `extraHeaders`: headers only that provider is sent.

   OpenRouter is the built-in `InferenceProvider.openRouter`. The bundled catalog
   ([#443](https://github.com/mthous72/AzeRPG/issues/443)) and custom providers
   ([#447](https://github.com/mthous72/AzeRPG/issues/447)) add more descriptions.
2. **One chat client.** `InferenceClient` (`client/lib/services/inference_client.dart`) takes a
   description and a reader for that provider's key. It sends streaming and non-streaming chat
   completions, lists models, tests the key and reports usage, for any provider.
   `OpenRouterClient` is now the `InferenceClient` for OpenRouter, with the OpenRouter key from
   secure storage; every service that made requests through it (turns, outlines, character
   generation, card repair, the story map, the model list and the key test) takes an
   `InferenceClient`. Error messages name the provider, so OpenRouter's read exactly as before.
3. **Provider-only fields stay with their provider.** Some providers reject body fields they do
   not know. OpenRouter's `usage` field and `X-Title` header go only to OpenRouter; a provider
   that rejects `stream_options` too is asked for no usage. Token budgets and `max_tokens` values
   do not change (they belong to [#409](https://github.com/mthous72/AzeRPG/issues/409) and
   [#412](https://github.com/mthous72/AzeRPG/issues/412)).
4. **Cost where it is reported.** A cost is read only from a provider that `reportsCost`. When no
   request in a session reported a cost, the play screen shows `Session usage` with requests and
   tokens, and no dollar amount.
5. **Keys stay on the device and go only to their own provider.** The client reads the key with
   the reader it was given, at request time, and sends it only to its provider's base URL. The
   OpenRouter key is read only for OpenRouter. The rest of ADR-007 holds for every provider: keys
   are kept in platform secure storage, never logged, exported or put in crash reports, and no
   AzeRPG server exists to receive them (ADR-010).
6. **Provider mode is unchanged.** `ProviderMode` still chooses `offline` or `direct` by build
   type (#438). `direct` now means "a real model through an inference provider": the one each
   campaign and task names ([#446](https://github.com/mthous72/AzeRPG/issues/446), decision 8).
7. **A key for each provider** ([#444](https://github.com/mthous72/AzeRPG/issues/444)).
   `SecureKeyStore` saves, reads, replaces and deletes one key per provider ID, and says which
   providers have one without reading the keys. OpenRouter's key keeps its storage name,
   `openrouter_api_key`, so a key saved by an older version is used as it is, with no migration;
   other keys are stored as `provider_api_key_<id>`. A provider's setup values, such as
   Cloudflare's account ID, are kept next to its key (`provider_setup_<id>`) and checked as the
   catalog checks them. `SecureKeyStore.keyReaderFor(id)` reads one provider's key, and
   `AppServices.clientFor(provider)` gives each client the reader for its own provider only.
8. **A provider and model per campaign and task**
   ([#446](https://github.com/mthous72/AzeRPG/issues/446)). A campaign's `model_settings` hold a
   `provider` next to its `model`, for its story turns (with their checks and opening, and the
   story map), and optional `tasks.outline` / `tasks.characters` choices of their own. A missing
   `provider` means OpenRouter, always: every choice saved before is an OpenRouter model ID, and
   OpenRouter choices are still written without the field, so they are stored exactly as before.
   The engine never reads the provider. `ModelRouter` turns a choice into a client from
   `AppServices.clientFor` / `clientForCatalog` and the model to ask; a provider the app does not
   know, or one missing a setup value, fails before anything is sent, and a missing key fails at
   the client before anything is sent. The play screen checks the campaign's provider has a key
   before any turn and offers another provider when it has not.
9. **Custom providers** ([#447](https://github.com/mthous72/AzeRPG/issues/447)). A player can
   add an OpenAI-compatible server by name, base URL, optional key and model IDs (typed, or read
   from its `GET /models`), such as Ollama or LM Studio on the same computer. Its ID starts with
   `custom-`, which the catalog may not use, so the two never collide. The definition is user
   data in the database (`custom_inference_providers`) and is exported with campaigns; its key,
   when it has one, is in secure storage like every other key and is deleted with it. A
   provider saved without a key is sent no `Authorization` header and passes the "no key" check;
   one that needs a key and has none, or one that is no longer on the device, is caught before
   the turn. Base URLs are http or https with no user info; plain http to anything other than
   this device is allowed with a warning, as the key and story then travel unencrypted. The key
   test asks `GET /models` and falls back to a one-token chat request. Android needs no network
   security config: Dart's own HTTP client, which the app uses, does not apply Android's
   cleartext rule, and the release build's platform default is left as it is.
10. **Free limits and a backup provider**
    ([#448](https://github.com/mthous72/AzeRPG/issues/448)). Every 429 is a free limit, a quota
    when its body says so; a 402 or 403 is one only when its body names a quota or a rate limit,
    so a rejected key and an account out of credit keep their messages. The body is read only to
    classify the failure, never shown or logged. The player is told which provider, that a free
    limit was reached, when to retry when `Retry-After` says (seconds or an HTTP date), and the
    provider's free limits from the bundled catalog in plain words. A campaign's
    `model_settings` may name a `backup` provider and model for story turns (with their check
    and generated opening); the outline, character cards and story map have none. On a limit,
    before any narration has arrived, the turn sends the failed request again once on the
    backup, if it is ready (`ModelRouter.readiness`) and is not the same provider and model.
    Never a second switch, never after narration began. Turn events record the limit, the
    providers' IDs and what became of the backup. Older apps ignore `backup` (format unchanged).

## Consequences

- OpenRouter players see no change: the same requests, headers, key check, model list and cost.
- A provider whose `GET /models` needs no key can pass the key test with a wrong key; the test
  then shows only that the provider can be reached. The first turn's 401 still reports a rejected
  key.
- The one-token key check counts against a provider's free request limit.
- The model list keeps OpenRouter's item shape (`OpenRouterModel`); a provider's list without
  names or prices shows IDs with no price.
- **Web build:** most providers do not allow browser requests from another origin (CORS), so the
  web build may be unable to reach them. Fixing that is out of scope.
- Out of scope, as for the epic: providers with the Anthropic API, embeddings, image and speech
  models.

## Follow-up work

- [#443](https://github.com/mthous72/AzeRPG/issues/443): the bundled catalog of free providers
  and models, as `InferenceProvider` descriptions.
- [#444](https://github.com/mthous72/AzeRPG/issues/444) (done): a saved key for each provider; the
  OpenRouter key carries over.
- [#445](https://github.com/mthous72/AzeRPG/issues/445): the Providers page.
- [#446](https://github.com/mthous72/AzeRPG/issues/446) (done): choose a provider and model per
  campaign and task.
- [#447](https://github.com/mthous72/AzeRPG/issues/447) (done): a custom OpenAI-compatible
  provider.
- [#448](https://github.com/mthous72/AzeRPG/issues/448) (done): rate-limit messages and a backup
  provider.
