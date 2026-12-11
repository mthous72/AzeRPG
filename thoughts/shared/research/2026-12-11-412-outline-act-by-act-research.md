---
date: 2026-12-11T07:23:59-05:00
researcher: mhouston-motzengineering
git_commit: 18e41e7f0e9decaf1a5f1e3f7d7f455d427b14d4
branch: feat/issue-412-outline-act-by-act
repository: AzeRPG
topic: "#412 write outlines act by act, 10k output tokens per act"
tags: [research, codebase, outlines, outline_reply, outline_service, openrouter, diagnostics]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: #412 write outlines act by act, 10k output tokens per act

**Date**: 2026-12-11T07:23:59-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 18e41e7f0e9decaf1a5f1e3f7d7f455d427b14d4
**Branch**: feat/issue-412-outline-act-by-act
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

GitHub issue #412 (epic #409): in direct mode, write the outline one act at a time, each act its own
request with up to 10,000 output tokens, each later request given the acts already written. Acts are
combined and saved in one transaction; any act failing saves nothing; scene places (#352) work across
acts and reuse earlier names; the user sees progress ("Writing act 2 of 3"); the offline template is
unchanged. Tests: 3-act outline from three replies, a failure in act 2, the token limit per request.

## Summary

- Today direct mode sends **one** streamed request for the whole outline. Its `max_tokens` is
  `max(settings.maxOutputTokens, outlineOutputTokens(request))`
  (`client/lib/services/outlines/outline_service.dart:671-699`). The estimate is
  `400 + 80·acts + 160·scenes + 220·beats`, capped at 32768 by a literal
  (`client/lib/engine/src/outline_reply.dart:94-101`).
- The pipeline is `OutlineService._generate` -> `OutlineGenerator(provider).generate(campaign, request)`
  (`engine/src/outline.dart:40-55`) -> `ModelOutlineProvider.generate(prompt, request)`
  (`outline_reply.dart:425-436`) -> `complete(prompt, request)` closure (stream to string) ->
  `readOutlineReply(raw, request)` (`outline_reply.dart:173-279`), which builds the whole
  `OutlineDraft` with engine-made IDs and links. It returns a `GeneratedOutline(draft, scenePlaces, repairs)`.
- The single save stays in `_generate`. It runs `applyOutlinePlaces` over every scene in order, then sets
  version/previous_version, re-validates with `OutlineDraft.validate`, and runs one
  `_database.applyChanges` for the outline row plus the place rows (`outline_service.dart:208-239`).
- The UI has one caller (`screens/outline_review_page.dart:160`). It shows only a button label "Generating…"
  and gives no progress. There is no cancellation. Leaving the page does not stop the save.
  The client has no progress-callback or progress-stream pattern today.
- #408 (closed, commit 74b0633) changed the reply parser (lenient repairs, `reply_json.dart`) and added the
  `outline_generated` diagnostics event. Its commit message says "Token budgets are unchanged; they are
  handled in a separate issue". That issue is #412. Streaming the outline reply came earlier (#232 / #355).

## Detailed Findings

### 1. Token budget (to be replaced)
- `outlineOutputTokens(OutlineParameters)` is at `client/lib/engine/src/outline_reply.dart:94-101`.
- Its only production use is `outline_service.dart:674`:
  `needed = outlineOutputTokens(request)`, then
  `maxOutputTokens: settings.maxOutputTokens > needed ? settings.maxOutputTokens : needed` (:692-694).
  This is the "campaign limit above budget is kept" rule.
- `settings` comes from `effectiveModelSettings(campaign, defaults: ModelOverrides(model, temperature,
  maxOutputTokens from OpenRouterClient))` (:663-670). The function is in `engine/src/context.dart:209-221`
  and `ModelOverrides` in `context.dart:48-58`.
- The device and campaign limits:
  - `maxOutputTokensLimit = 32768`, `minOutputTokens = 128` and `defaultMaxOutputTokens = 2048` are in
    `client/lib/services/campaign_prompt_settings.dart:42,49,50`.
  - The engine validates `max_output_tokens` as `IntType(ge:128, le:32768)` (`engine/src/models.dart:259`).
  - `engine_campaign.dart:125-139` nulls an out-of-range stored value.
  - `OpenRouterClient.maxOutputTokens` defaults to 2048 (`openrouter_client.dart:82,95`), and
    `app_services.dart:90-95` does not override it.
  - So a campaign limit can never exceed 32768, and 10,000 is within the range.
- `streamChat` sends `'max_tokens': maxOutputTokens ?? this.maxOutputTokens` with no clamping
  (`openrouter_client.dart:208-229`).
- Model catalog: `OpenRouterModel` (`services/openrouter_models.dart:15-100`) reads only id, name, pricing
  and `context_length`. `top_provider.max_completion_tokens` is not read anywhere. `contextLength` is
  used for display only. No request is clamped to a model's output cap.
  #408 research noted that Nova Lite caps output at about 5k and may return a 400 for a larger `max_tokens`.
- Tests that pin the current budget:
  - `client/test/engine/outline_reply_test.dart:605-614` (the small, usual and largest budgets; the largest is 32768).
  - `client/test/outline_service_test.dart:193-208` (a small outline sends `max_tokens == 2048`, and a
    3x4x6 outline gets a larger value).

### 2. Reply contract and parser (whole outline only)
- `outlineOutputContract` (`outline_reply.dart:18-40`) describes `{"acts":[...], "generation_notes":[...]}`
  and says "Give exactly the number of acts, scenes per act and beats per scene asked for."
  It also tells the model to reuse an existing place's name for a scene.
- `outlineInstructions` (:44-48) = director role + contract.
- `outlineSystemPrompt(campaign, {relationship, contentLimits, places, cast})` (:77-92) builds the system
  message in this order: instructions, `relationshipOutlineInstructions`, places text, cast text,
  `[safety]` + content boundaries/limits.
- `readOutlineReply(raw, request, {env})` (:173-279):
  - `campaignId` is required.
  - `readReplyObject` (`engine/src/reply_json.dart:31-46`) strips fences and prose (repair
    `surrounding_text_removed`).
  - One wrapper object is removed if its inner value has `acts`.
  - Then a nested loop runs over `_items(reply,'acts',…,request.actCount)`,
    `_items(act,'scenes',…,scenesPerAct)` and `_items(scene,'beats',…,beatsPerScene)`. Too few items is
    refused, and extras are trimmed (`_items`, :284-301).
  - Each Act/Scene/Beat is made by `X.schema.validate(...)`, which gives it a new UUID from `env.newId()`
    (`models.dart:183-184`, `schema.dart:24-32`).
  - Links are appended in code (`scene_ids`, `beat_ids`), and `active_beat_id` is the first beat.
  - `_scenePlace` reads a scene's `location` leniently into `scenePlaces[sceneId]`.
  - The leak check (`_checkNoLeak`, :414-421) works per beat and per outcome. It refuses a player summary
    that contains that item's own director notes. No check spans acts or the whole outline.
  - It ends with `OutlineDraft.validate({campaign_id, version:1, mode, brief, acts, scenes, beats,
    generation_notes})`. A `ValidationError` becomes `OutlineReplyError` (`outline_invalid_reply`).
    The error's `problem` names fields and counts and never quotes the reply.
- Repairs are recorded in a `Set<String>` that `outlineReplyRepairs` (:105-115) lists. The service logs
  them sorted and comma-joined.
- `ModelOutlineProvider(complete, {env})` (:425-436) calls
  `complete: Future<String> Function(String prompt, OutlineRequest request)`.

### 3. Engine interfaces and the generator's checks (`engine/src/outline.dart`)
- `GeneratedOutline(draft, {scenePlaces, repairs})` is at :11-25. The `scenePlaces` key is a scene ID, and
  each value is a location proposal's `updates` (name/kind/building_type/description).
- `abstract interface class OutlineProvider { Future<GeneratedOutline> generate(String prompt, OutlineRequest request); }` is at :28-30.
- `OutlineGenerator.generate(campaign, request)` (:40-55):
  - It copies the request with `campaign_id`.
  - It calls `provider.generate(buildPrompt(campaign, asked), asked)`.
  - Its only checks: `draft.campaignId == campaign.id`, plus `draft.mode`/`draft.brief` equal to the
    request's. A failure throws `InvalidInputError`, "mismatched request metadata".
  - It does no count checks and no re-validation.
- `OutlineGenerator.buildPrompt` (:57-73) is static and builds the user message:
  - campaign title and premise;
  - mode and brief;
  - `Acts: N; scenes per act: N; beats per scene: N`;
  - a mode line;
  - constraints;
  - "Keep player summaries free of director-only information."
  It has no cast, places or prior-act text.
- The offline providers are used when the mode is not direct (`outline_service.dart:651-657`):
  - `DeterministicOutlineProvider` (`outline.dart:90-170`) builds act titles "Act N", and its places
    cycle through 8 templates.
  - `RelationshipOutlineProvider` (`engine/src/campaign_type.dart:174-275`) maps acts, scenes and beats
    onto a 5-stage arc, with `_stageAt(index, count)` at :166.
  - Both ignore the prompt.
- `OutlineRequest` / `OutlineParameters` (`models.dart:859-894`) have these fields:
  - `mode`;
  - `brief` (1..10000);
  - `act_count` (1..`maxOutlineActs` = 3, `models.dart:25`);
  - `scenes_per_act` (1..8);
  - `beats_per_scene` (1..12);
  - `constraints`;
  - nullable `campaign_id`.
  `copyWith` goes through `schema.updated`.
- `OutlineDraft._checkOutline` (`models.dart:930-965`) checks:
  - version and previous_version;
  - IDs unique within acts, scenes and beats;
  - every act `scene_ids` is present and every scene `beat_ids` is present;
  - `parent_beat_id` validity.
  Scene `after` requires `active_beat_id ∈ beat_ids`. It does not check counts or orphans.

### 4. Relationship campaigns
- `relationshipOutlineInstructions` (`engine/src/campaign_type.dart:45-50`) is a fixed constant. It says
  "Acts are stages of the relationship" and gives the example arc meeting → trust → test → turning point →
  resolution.
- It does not depend on the act count or position, and it names no per-act stage.
- The service sets `relationship = campaignTypeOf(row) == CampaignType.relationship`
  (`outline_service.dart:192`).

### 5. Places (#352) across the outline
- `outlinePlacesText(LocationMap?)` (`engine/src/location_proposals.dart:1447-1455`) lists up to 20 stored
  places (`maxPlacesInOutlinePrompt`, :32), hidden ones included. The service builds it once from `stored`
  places before generation (`outline_service.dart:182-188, 199`). It does not include places that the
  outline itself names.
- `applyOutlinePlaces(proposals, {existing, env})` (`location_proposals.dart:764-836`):
  - `proposals` is one entry per scene, in order, or null.
  - It matches by `locationKey(name)` (names and aliases; `locations.dart:303,522`).
  - It creates new places as `source: play`, `visibility: director`.
  - It rebuilds the map after each created place, so a later scene with the same name reuses the place an
    earlier scene created. This is the existing cross-scene and cross-act dedupe.
  - It runs `layOutMap` once at the end.
  - A bad place gives that scene no place and never fails the outline.
- The service applies it once over `generated.draft.scenes` (in scene order) with `generated.scenePlaces`
  (:212-217), then writes `location_id` per scene (:226-229).

### 6. Cast (#411)
- `_readCast(row)` (`outline_service.dart:600-643`) runs once in direct mode. `outlineCastText(cast)`
  (`engine/src/outline_cast.dart:146-153`) is computed once in `_generate` (:194-199) and passed into
  `_provider(...)`, which closes over it for the system prompt.
- Cards are pruned to at most 3,000 characters each, with at most `2 + maxCampaignNpcs` cards.
- The #411 plan notes there is no input-token budget against `contextLength`: "revisit in #412 if per-act
  requests hit context limits".

### 7. Service flow and save (`outline_service.dart`)
- `generate(campaignId, parameters)` (:136-153) wraps `_generate` with a Stopwatch and a `fields` map. It
  logs exactly one `outline_generated` event: outcome `ok`, or `error` with a category, on
  `OutlineException` or any other error (`client_unexpected`).
- `_generate` (:155-240):
  - It reads the campaign and validates `OutlineRequest` (`requestInvalid`).
  - It records the counts and the model.
  - It reads the stored places, then the campaign row: relationship, content limits, and the cast in
    direct mode.
  - It runs `OutlineGenerator(_provider(...)).generate`.
  - It maps `OutlineReplyError` to `OutlineException(code: outline_invalid_reply)` and records `problem`.
    It maps `OpenRouterException` to `OutlineException(code, httpStatus)`.
  - Then come the places, the version, the re-validation and a single `applyChanges`. Nothing is written
    before that point, so any throw during generation saves nothing.
- `_provider` (:651-700) returns the offline providers, or throws `directNotConfigured`, or builds the
  `ModelOutlineProvider` closure. That closure streams `openRouter.streamChat(messages: [system, user],
  model, temperature, maxOutputTokens)` into a `StringBuffer`.

### 8. OpenRouter streaming, truncation, cancellation (`services/openrouter_client.dart`)
- `streamChat` is at :208-310. It applies an idle timeout to the response stream (:249), and a
  `TimeoutException` becomes `provider_timeout`.
- `finish_reason == 'length'` throws `provider_truncated` "The reply was cut off at the output token limit"
  (:279-284).
- Other codes:
  - `provider_malformed_stream`
  - `provider_stream_error`
  - `provider_disconnected`
  - `provider_key_missing`
  - status mapping (:314-335): `provider_auth`, `provider_payment_required`, `provider_rate_limited`,
    `provider_unavailable` and `provider_rejected`.
- There is no cancellation token. A request is cancelled only by cancelling the stream subscription
  (doc comment :178-180).
- The optional `onUsage` callback gives prompt and completion tokens. The outline does not use it.

### 9. UI caller and progress patterns
- The only caller is `client/lib/screens/outline_review_page.dart:154-177` (`_generate`). It goes through
  `_run('Generating…', …)` (:105-121), a StatefulWidget with fields `_working` (String?) and `_error`.
- `_run` does the following:
  - The Generate button shows `_working ?? 'Generate outline'` and is disabled while busy (:500-502).
    The inputs are disabled too (:426, 453, 469).
  - A static note says "A large outline can take a minute or more." (:484-487).
  - Errors are shown with `ErrorText` (:494, 578).
  - On success it shows "Outline version N is ready to review." (:174).
- No PopScope. `dispose` (:75-78) only disposes `_brief`. Work after an `await` checks `mounted`.
  If the user leaves, generation still finishes and saves.
- The page is reached from `conversation_page.dart:175-178` and `resume_campaign_page.dart:359-360`. The
  service comes from `app_services.dart:108` via `main.dart:172,207`.
- Existing progress patterns:
  - There is no `onProgress`, `Stream<Progress>` or "X of Y" text anywhere in `client/lib`.
  - The closest are:
    - `places_page.dart:121-153`: a non-dismissible dialog with `PopScope(canPop:false)`, a spinner
      and "Reading the story so far…" (key `story-map-progress`). Its comment says "The request cannot
      be cancelled, so neither can this". It serves `StoryMapBuilder.propose`
      (`services/places/story_map_builder.dart:142`), which is one request with no progress.
    - `character_setup_page.dart:388-393`: a LinearProgressIndicator plus "Working…".
    - `ConversationController` (`services/conversation/conversation_controller.dart`): `TurnStatus` with
      ChangeNotifier, and `cancel()` (:393-400), which cancels the stream subscription.

### 10. Diagnostics
- `outlineGeneratedEvent = 'outline_generated'` is at `client/lib/services/crash/turn_events.dart:17`.
  It is kept on the device through the `keptTurnEvents` name allowlist (:21-25). There is no per-field
  allowlist.
- Its fields are logged by `_logGenerated` (`outline_service.dart:242-268`):
  - outcome, category, http_status, problem;
  - provider_mode, model;
  - act_count, scenes_per_act, beats_per_scene;
  - repairs, places_named, cast_cards;
  - duration_ms.
- The field table in `docs/operations/observability.md:157-187` is maintained by hand, and line 269 lists
  the kept events.
- `screens/turn_events_page.dart:67-71` titles an outline event from outcome and category only.
- The event never logs reply text, the brief, titles, place names or campaign IDs.

### 11. Test harness
- `client/test/outline_service_test.dart`:
  - It uses a real `OpenRouterClient` over `MockClient.streaming` (:110-129).
  - Each request body is decoded into `requests`, so a test can assert `max_tokens` or the messages per
    request.
  - Replies come from a `replies` list consumed in order (`replies[next++]`) as 40-character SSE deltas
    (`test/support/sse.dart`), or from a `respond` callback.
  - That gives three replies over three requests, and a failure on the second one.
  - Diagnostics tests start at about :703 and use `DiagnosticLogger(sink: records.add)` (:721-739).
- `client/test/support/outline_replies.dart` holds the reply fixtures (added by #408).
  `test/support/fakes.dart:124-190` `FakeOpenRouterClient` returns an empty stream.
- Other outline tests:
  - `test/engine/outline_reply_test.dart`
  - `outline_review_page_test.dart`
  - `outline_edits`, `outline_progress_turns` and `outline_places_visibility`
  - `engine/outline_{cast,places,position,progress}_test.dart`
- `tools/fake_openrouter.py` picks a scenario from the key prefix `sk-smoke-<scenario>` (:47-52).
  - Every `ok` reply is the same prose `REPLY` (:46,149-155). That is not a valid outline.
  - It does not inspect prompts for outlines, and only `flaky` varies by attempt (:165-169).
  - Nothing in Dart uses it. It serves manual smoke runs (docs and README).

## Code References
- `client/lib/engine/src/outline_reply.dart:18-40` - outline output contract (whole outline)
- `client/lib/engine/src/outline_reply.dart:77-92` - `outlineSystemPrompt`
- `client/lib/engine/src/outline_reply.dart:94-101` - `outlineOutputTokens` (the budget to replace)
- `client/lib/engine/src/outline_reply.dart:173-279` - `readOutlineReply`
- `client/lib/engine/src/outline_reply.dart:425-436` - `ModelOutlineProvider`
- `client/lib/engine/src/outline.dart:11-73` - `GeneratedOutline`, `OutlineProvider`, `OutlineGenerator` (+`buildPrompt`)
- `client/lib/engine/src/campaign_type.dart:45-50,166,174-275` - relationship instructions and template
- `client/lib/engine/src/models.dart:25,859-965` - `maxOutlineActs`, request schema, `_checkOutline`
- `client/lib/engine/src/reply_json.dart:31-97` - `readReplyObject`
- `client/lib/engine/src/location_proposals.dart:764-836,1447-1455` - `applyOutlinePlaces`, `outlinePlacesText`
- `client/lib/engine/src/outline_cast.dart:146-153` - `outlineCastText`
- `client/lib/services/outlines/outline_service.dart:136-240,242-268,651-700` - generate, log, provider closure
- `client/lib/services/openrouter_client.dart:178-180,208-310,314-335` - streamChat, errors
- `client/lib/services/campaign_prompt_settings.dart:42-50` - token limits
- `client/lib/services/openrouter_models.dart:15-100` - model catalog (no output cap)
- `client/lib/screens/outline_review_page.dart:105-121,154-177,484-511` - UI generate and waiting state
- `client/lib/screens/places_page.dart:121-153` - progress dialog pattern
- `client/lib/services/crash/turn_events.dart:17-25` - event name and kept list
- `docs/operations/observability.md:157-187,269` - event field docs
- `client/test/outline_service_test.dart:110-129,193-208,703+` - fake streams, max tokens, diagnostics tests
- `client/test/engine/outline_reply_test.dart:605-614` - budget tests
- `tools/fake_openrouter.py:46-52,149-169` - smoke fake

## Architecture Documentation
- Model writes text; engine builds structure. IDs, links, statuses and `active_beat_id` are made in
  `readOutlineReply` and never taken from the reply.
- Generation is side-effect free until one `applyChanges` at the end of `_generate`. This is what makes the
  "nothing saved on failure" rule hold today.
- Prompt parts are split this way: the system message holds instructions, relationship, places, cast and
  safety (built in the closure, from strings computed once per `generate`). The user message is
  `OutlineGenerator.buildPrompt`.
- The engine/service split is described in ADR-009. `OutlineProvider` is an engine interface, and the
  network closure lives in the service.
- Each `generate` emits one diagnostics event carrying counters accumulated in `fields`.

## Historical Context (from thoughts/)
- `thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md` and
  `thoughts/shared/plans/2026-12-10-issue-408-outline-fails-some-models-plan.md`:
  - The likely failure was truncation. At the default size the estimate is only about 6% above a compact
    reply, and reasoning tokens count against `max_tokens`.
  - Nova Lite's output cap is about 5k.
  - Decisions: no retry, no JSON mode or `response_format`; trim extras, refuse too few.
  - Token work was deferred. The plan suggested adding `max_tokens` and `reply_chars` to the event later.
  - #408 commit 74b0633 changed `outline_reply.dart`, the new `reply_json.dart`, `outline.dart` (7 lines),
    `outline_service.dart` (+73: diagnostics wrapper), `turn_events.dart`, the observability doc and the tests.
- `thoughts/shared/plans/2026-12-10-410-max-three-acts-plan.md`: left `outlineOutputTokens` and the 32768
  cap alone because "#412 replaces the token budget". Saved outlines with more than 3 acts must still load.
- `thoughts/shared/plans/2026-12-11-411-outline-cast-cards-plan.md`: the cast text is built once for reuse
  per act. There is no context-length budget yet.
- `thoughts/shared/research/2026-12-10-issue-352-outline-scene-locations-research.md`: a bad place never
  refuses an outline.
- No thoughts doc covers epic #409 or #412 directly.

## Related Research
- `thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md`
- `thoughts/shared/research/2026-12-10-410-max-three-acts-research.md`
- `thoughts/shared/research/2026-12-11-411-outline-cast-cards-research.md`
- `thoughts/shared/research/2026-12-10-issue-352-outline-scene-locations-research.md`

## Open Questions
1. **Act reply contract.** Should each act reply be a single act object, or `{"acts":[one act]}` so the
   existing wrapper and `_items` logic can be reused? Where do `generation_notes` go: per act, merged?
2. **Prior-act context.** What form should "acts already written" take: the full JSON of earlier acts,
   including director notes, or a summary? Should the places named in earlier acts be appended to the
   places text so the model reuses them? `outlinePlacesText` is built only from stored places today.
3. **Per-act user prompt.** `buildPrompt` says `Acts: N`, and the contract says "exactly the number of
   acts". How should the per-act prompt word "act k of N" without the model writing N acts?
4. **Interface shape.** Should the per-act loop live in the service closure or in an engine-level
   provider? Should `OutlineGenerator`'s mismatch checks run per act or on the merged draft? The engine
   may also need a public function that merges acts into one validated draft.
5. **Budget rule.** Should the 10,000 tokens be a flat per-act budget (with
   `max(campaign limit, 10000)`), and should it be clamped to a model's own output cap? The catalog does
   not read `max_completion_tokens`, so models capped below 10k (e.g. Nova Lite, about 5k) may reject
   the request.
6. **Diagnostics.** Should `outline_generated` stay one event per `generate` (and gain fields such as
   `acts_written`, `failed_act`, `max_tokens`), or should there be one event per act? Either change needs
   the `observability.md` table updated.
7. **Progress API.** Should progress be an `onProgress(act, total)` callback, a `Stream`, or a
   `ValueNotifier`? The client has no existing progress pattern. How should the review page show it (the
   button label or a dialog like `places_page`)?
8. **Cancellation and leaving the page.** Should generation stop between acts when the page is disposed?
   Today it runs on and saves.
9. **Relationship campaigns.** Should the per-act prompt name the arc stage for act k (the way
   `_stageAt` does for the template), or keep the fixed instructions?
10. **Context length.** The system prompt (cast up to about 6k tokens, places) plus the earlier acts
    grows each request, and nothing checks it against `contextLength`.
11. **Smoke fake.** Should `tools/fake_openrouter.py` gain a valid per-act outline reply, or is it out of scope?
