# Clear rate-limit messages and a backup provider (#448) Plan

Last child of epic #449 (play with free inference providers). Builds on #442 (ADR-014,
`InferenceClient`), #443 (catalog with each provider's `rate_limit` / `quota` text), #445
(`plainWording`), #446 (provider and model per campaign and task, `ModelRouter`, room for a
backup) and #447 (`ModelRouter.readiness`). Records ADR-014 decision 10. The source repo's
`guides/failover-and-rate-limits.md` was read for ideas only; no code was copied.

## Research

- Before: `InferenceException.forStatus(429)` gave "X is limiting requests. Wait a moment and
  retry." (`provider_rate_limited`); the streamed path drained the error body unread and ignored
  headers; an `error` object inside a stream was always `provider_stream_error`.
- `DirectTurnProvider` makes up to two requests a turn: the check decision (adventure campaigns)
  and the narration stream. Narration is fed through `TurnReplyStream`, which may hold back a short
  lead-in, so "nothing shown" is not the same as "nothing received".
- `TurnTrace` / `turn_stream` carry the turn's diagnostics; `TurnEventStore` keeps them on the
  device.
- The catalog's limit text is on `CatalogProvider` only; the shared OpenRouter client is built
  without the catalog.

## Decisions

1. **What counts as a limit** (`services/rate_limits.dart`, conservative):
   - every 429 is a limit; a **quota** when its body names `quota`, `RESOURCE_EXHAUSTED`,
     "per day" / `per-day` / "daily" (OpenRouter's `free-models-per-day`), otherwise **rate**;
   - a 402 or 403 only when its body names a quota (`insufficient_quota`, "exceeded your current
     quota") or a rate limit; otherwise a 403 stays "rejected the key" and a 402 "out of credit"
     ("insufficient credits" alone is not a quota: it is paid credit);
   - an `error` object inside a stream only when its `code` is 429 or its code/type/status names a
     rate limit or quota.
   The body is read (at most 16 KB, only for 402/403/429) to classify, never shown or logged.
   Codes: `provider_rate_limited` (kept) and new `provider_quota_exhausted`.
2. **Retry-After**: whole seconds or an IMF-fixdate HTTP date (parsed by hand: no `dart:io`, so the
   web build still compiles); a past date is no wait; over a week or unreadable is ignored.
3. **Message** (`rateLimitMessage` in `user_messages.dart`): "Groq's free limit was reached: too
   many requests for now." / "Groq's free quota is used up for now.", then "Try again in 30
   seconds." (rounded up: seconds, minutes, "about N hours") or, unknown, "Wait a minute, then try
   again." / "Try again after it resets, or choose another provider.", then "Groq's free limits:
   <rate_limit>; <quota>." with `plainWording` (moved from the Providers page to
   `rate_limits.dart`, still exported by `providers_page.dart`).
4. **Catalog text reaches the message lazily.** The client builds the message without the catalog;
   `TaskModel.explain(error)` adds the catalog's limits, read only when a limit was reached (so a
   working turn never loads the catalog; the upgrade-fixture tests that check OpenRouter resolves
   without the catalog still hold). Applied to story turns, the outline, the story map, character
   generation and card repair. Custom providers have no catalog text.
5. **Stored shape.** `model_settings.backup: {provider, model}` (a `ModelChoice`; null model = the
   provider's default), a field of its own rather than `tasks.backup`: a task is "what this job
   uses", a backup is "what to fall back to". Left out when there is none, so every older
   campaign, default settings and export is byte-for-byte the same. A non-object reads as none; a
   bad provider ID reads as OpenRouter, as for tasks. The engine never reads it
   (`enginePromptSettings` rebuilds `model_settings`). **Export format unchanged (5)**: older apps
   ignore the field and play on the campaign's provider alone. The settings service keeps it, and
   `campaign_model_changed` logs `backup_provider` (an ID).
6. **Scope of the backup: story turns only**, with their check decision and generated opening. The
   outline, character cards and the story map have no backup: the player starts them, can retry,
   and they get the clear message. One backup per campaign (default settings carry one too, copied
   into new campaigns).
7. **When the backup is used** (`DirectTurnProvider._switchOrFail`): only for a limit; only once a
   turn (a second limit, on the backup, fails with "This turn had switched to X after Y reached
   its free limit."); only when **nothing** of the narration has been received (`raw` empty, which
   is stricter than "nothing shown"); only when `ModelRouter.backupFor` says ready: readiness is
   `ready` and the provider resolves to a client (a missing Cloudflare account ID is not ready);
   never the same provider and model (a backup on the same provider with another model is
   allowed, as Groq's limits are per model). The failed request (check or narration) is sent again
   with the same prompt on the backup's client and model; the campaign's temperature and output
   limit are kept. A switch during the check moves the narration too. Usage reported before the
   failure is still yielded.
8. **What the player sees.** No backup / same: the limit message. Backup not ready: the message
   plus "The backup, Cerebras, cannot play now (no key saved, or not on this device), so it was
   not tried." Narration already started: the message plus "The story had already begun, so the
   backup was not used. Try the turn again." Switch: a state outcome before the narration, "Groq's
   free limit was reached, so this turn is played with OpenRouter." (live only; not saved).
9. **Turn events** (`turn_stream`): new `provider` on every turn; with a limit, `limit`
   (`rate`/`quota`), `limit_provider`, `retry_after_s`, `backup` (`none`, `same_as_turns`,
   `not_ready`, `narration_started`, `used`, `limited`) and `backup_provider`. IDs and fixed words
   only: no key, body or prompt text.
10. **UI.** Campaign settings and the play screen's Model dialog show a fourth picker, "Backup for
    story turns: provider", with "No backup" first, and a one-line explanation. It appears only
    with the provider router, i.e. Advanced features on; simple mode is unchanged (no picker).
    The picker lists providers that can play (as #446); a chosen backup without a key shows the
    existing "no key saved" warning.
11. **Never a loop.** The retry is a bounded `while` that `_switchOrFail` lets go round once; the
    player's own Retry starts again on the campaign's provider.

## Changes

- New: `lib/services/rate_limits.dart`, `test/rate_limits_test.dart`.
- `inference_client.dart` (`limit`, `retryAfter`, `limitReached`, `withLimits`, body read for
  402/403/429, in-stream limits), `user_messages.dart` (`rateLimitMessage`, `waitWording`),
  `campaign_prompt_settings.dart` (`backup`), `campaign_model_settings_service.dart`,
  `model_router.dart` (`TaskModel.explain`, `BackupState`, `TurnBackup`, `backupFor`/`backupOf`,
  `limitsFor`), `turns/direct_turn_provider.dart` (switch), `turns/turn_provider.dart` (trace),
  `turn_stream_client.dart` (event fields), `outline_service.dart`, `story_map_builder.dart`,
  `character_generator.dart`, `card_repair.dart` (explain), `campaign_settings_form.dart`,
  `campaign_model_fields.dart` (picker), `providers_page.dart` (`plainWording` moved).
- Tests: `client_diagnostics_test.dart` (429 wording), `provider_model_picker_test.dart` (backup
  picker, none without the router).
- Docs: ADR-014 decision 10, `observability.md`, `llm-orchestration.md`, `portable-bundle.md`,
  `release-recovery-smoke.md`.

## Tests

- Classification: 429 rate / quota bodies, 402/403 only with quota or rate-limit words, in-stream
  errors; Retry-After seconds, HTTP date, past, unreadable, over a week; wait wording; message.
- Client: 429 with and without Retry-After, quota body (non-streamed 403), plain 403 stays auth,
  in-stream 429; the provider's body never in the message.
- Stored: old JSON reads with no backup and writes unchanged; round-trip; damaged; engine never
  sees it; settings service, export and import carry it.
- Router: none, same (default model equals the turns' model), not ready (no key, unknown,
  Cloudflare without account ID), ready; same provider with another model; single client none.
- App (real `AppServices`, bundled catalog, fake HTTP, in-memory stores): 429 + Retry-After and no
  backup (message, catalog text, nothing saved, event); OpenRouter daily quota (quota message, 50
  requests a day); backup plays the turn once (same prompt, backup key and model, one turn saved,
  event `used`, no keys or input in the event); backup limited too (two requests, no third);
  backup not ready (one request); same choice (one request); limit after narration started (no
  retry, narration once, nothing saved, `narration_started`); 503 never switches; a check request
  switches once and the narration follows on the backup.
- Widgets (missed taps fatal): choose OpenRouter as Groq's backup and save; "No backup" clears it;
  no backup field without the router (simple mode).

## Deferred

- A backup for the outline, character cards and story map.
- Waiting and retrying the same provider after a short `Retry-After` (the player retries).
- Remembering a provider's limit across turns (cool-down), so the next turn goes to the backup
  first.
- Showing which provider played each saved turn (turns record the model only).
- Quota detection from provider-specific headers (`x-ratelimit-remaining-*`).

## Manual test

1. Advanced features on. Providers: save a Groq key (free) and an OpenRouter key.
2. Campaign settings (or the campaign's Model button): Story turns = Groq; Backup for story turns
   = OpenRouter (or another keyed provider). Save.
3. Provoke a 429: Groq's free tier allows 30 requests a minute on most models; send turns quickly
   (an adventure campaign makes two requests a turn), or pick a Groq model with a lower limit.
   Alternatively point a custom provider at a local fake that answers 429 (e.g.
   `python tools/fake_openrouter.py` with key `sk-smoke-rate_limit-1` for OpenRouter).
4. With the backup: the turn plays, with "Groq's free limit was reached, so this turn is played
   with OpenRouter." Tools > Turn events: `limit: rate`, `limit_provider: groq`, `backup: used`.
5. Set Backup = No backup and provoke it again: the message names Groq, says when to retry if Groq
   sent `Retry-After`, and quotes Groq's free limits. Turn events: `backup: none`.
6. Backup = a provider with no key: the message adds that the backup was not tried
   (`backup: not_ready`).
7. Simple mode: no backup picker; an OpenRouter campaign that runs out of its 50 free requests a
   day shows "OpenRouter's free quota is used up for now..." with its limits.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root.
