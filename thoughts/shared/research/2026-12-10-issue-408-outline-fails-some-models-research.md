---
date: 2026-12-10T22:24:18-05:00
researcher: mhouston-motzengineering
git_commit: fa57f83b3428764c6d1ee8a732d98f925a410336
branch: fix/issue-408-outline-fails-some-models
repository: AzeRPG
topic: "Issue #408: outline generation fails with some models (works with Haiku)"
tags: [research, codebase, outline, openrouter, outline_reply, location_proposals, issue-352]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #408, outline generation fails with some models

**Date**: 2026-12-10T22:24:18-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: fa57f83 (the commit the v0.1.0 APK was built from)
**Branch**: fix/issue-408-outline-fails-some-models
**Repository**: AzeRPG

## Research Question

In direct (OpenRouter) mode, why does outline generation fail with some models (Amazon Nova Lite is
suspected) when Claude Haiku works? Trace the whole path, list every point where an outline can be
refused, and decide whether #352 (PR #405) caused it.

## Summary

- **#352's place handling does not refuse outlines.** I fed 18 bad `location` shapes through the full
  direct-mode service path (stream, parse, `applyOutlinePlaces`, re-validate, save). Shapes tried:
  string, list, null, missing, kinds in the wrong case or not in the enum, `kind` as a list or
  number, bad `building_type`, extra fields, a 300-character name, a name that is only punctuation,
  and a duplicate name with another kind. Every one saved an outline. At worst the scene had no
  place. So plan decision 5 holds.
- **No structured-output parameter is sent.** The request has only `model`, `messages`,
  `temperature`, `max_tokens`, `stream` and `usage`. There is no `response_format`, JSON mode or
  tools, so no provider can reject the request for an unsupported setting
  (`openrouter_client.dart:219-227`).
- **Most likely root cause: the reply is cut off at the output token limit.** #352 made a tight
  budget tighter. `max_tokens` is the larger of the campaign's limit (default 2048) and
  `outlineOutputTokens`. At the default size (1 act × 2 scenes × 3 beats) that estimate is 2120
  tokens; before #352 it was 2040. #352 asks for a `location` object in every scene, which costs
  about 55-75 extra output tokens per scene, but it raised the budget by only 40 per scene. A
  realistic reply is about 2000 tokens as compact JSON and about 2550 pretty-printed (see the
  estimate below). So a wordier model, or one that indents its JSON, runs past 2120. Haiku is
  terse and fits. The user sees **"The reply was cut off at the output token limit"**.
- **Other refusals that are model-dependent but older than #352.** These all show the generic
  **"The model returned an outline that could not be used. Try again."**:
  - prose before the JSON, or text after it (including after a closing code fence);
  - the wrong number of acts, scenes or beats;
  - a beat with no `objective` (the only text field with no default);
  - a field that is not a string;
  - the leak check, for example director notes of "None" and a player summary that contains
    "none".
- **The exact error text would separate these causes, and nothing logs it.** "Cut off" points to
  the token budget. "Could not be used" points to the reply format. The service throws away
  `OutlineReplyError.problem`, which says which check failed. #352 also added a contract line that
  is not valid JSON (`"kind": "region", "settlement", ...`). Models that copy the template
  literally could be pushed into invalid JSON by it. That is plausible but not proven.

## Detailed Findings

### 1. The path (direct mode)

1. `OutlineReviewPage._generate` (`client/lib/screens/outline_review_page.dart:153-180`) calls
   `OutlineService.generate` with the defaults `_acts=1, _scenes=2, _beats=3` (`:51-53`). There is
   only one caller. The new-campaign flow and Windows use the same code.
2. `OutlineService.generate` (`client/lib/services/outlines/outline_service.dart:~128-189`):
   - validates the request;
   - reads the stored places;
   - builds a `LocationMap`;
   - calls `OutlineGenerator(_provider(...)).generate`.

   It maps `OutlineReplyError` and `OpenRouterException` to `OutlineException` (`:156-161`). Only
   `error.message` is kept, and the `problem` is dropped.
3. `_provider` (`outline_service.dart:518-566`) builds `ModelOutlineProvider`:
   - system message: `outlineSystemPrompt(...)` (contract, relationship instructions, places text,
     safety);
   - user message: `OutlineGenerator.buildPrompt` (`client/lib/engine/src/outline.dart:52+`);
   - `maxOutputTokens: max(settings.maxOutputTokens, outlineOutputTokens(request))`;
   - the reply is streamed through `OpenRouterClient.streamChat` and joined.
4. `streamChat` (`client/lib/services/openrouter_client.dart:207-310`) sends the request. The body
   has no `response_format`. It yields only `delta.content`, so reasoning deltas are ignored.
5. `readOutlineReply` (`client/lib/engine/src/outline_reply.dart:118-211`) does the following:
   - runs `stripCodeFence` then `pyJsonDecode`;
   - runs `_items` count checks;
   - runs the Act, Scene and Beat schema validation;
   - runs `_checkNoLeak`;
   - reads `_scenePlace` leniently;
   - builds the `OutlineDraft`.
6. `OutlineGenerator.generate` (`outline.dart:35-50`) checks the campaign id, mode and brief. A reply
   cannot set these: the engine sets them.
7. Back in the service (`outline_service.dart:162-188`):
   - `applyOutlinePlaces` (`client/lib/engine/src/location_proposals.dart:705-778`);
   - `withChange` adds `location_id` to each scene;
   - `OutlineDraft.validate(changed.json)` re-validates;
   - one `applyChanges` transaction saves the outline row and the place rows.

   None of this is inside a try. An error here would show "That did not work…" through
   `describeFailure`, but no probe reached it.

### 2. Every refusal point, the reply shape that triggers it, and what the user sees

| # | Where | Trigger | User sees |
|---|-------|---------|-----------|
| 1 | `outline_service.dart` request validation | invalid sizes or brief (not reply-related) | "Check the outline brief and sizes, then try again." |
| 2 | `_provider` | no OpenRouter client | "Direct mode is not configured" |
| 3 | `streamChat` HTTP status (`statusError`, `openrouter_client.dart:~315-340`) | 400 from OpenRouter, e.g. `max_tokens` above the model's output cap for a large outline (estimate is capped at 32768) | "OpenRouter request failed" (401/402/429/5xx have their own messages) |
| 4 | stream chunk with `error` (`:259-262`) | the provider fails mid-stream | "OpenRouter returned a provider error" |
| 5 | `finish_reason == 'length'` (`:279-284`) | **reply longer than `max_tokens`**; reasoning tokens also count against it on reasoning models | **"The reply was cut off at the output token limit"** |
| 6 | idle timeout or disconnect (`:296-306`) | a slow model stalls | "OpenRouter stopped responding" / "OpenRouter stream disconnected" |
| 7 | `pyJsonDecode(stripCodeFence(raw))` (`outline_reply.dart:125-129`) | prose before the JSON; text after the JSON or after a closing fence (`stripCodeFence` only strips a fence that wraps the whole reply, `turn_output.dart:49-58`); truncated JSON; comments, trailing commas or single quotes; a literal copy of the contract's invalid `"kind": "region", "settlement", ...` line | "The model returned an outline that could not be used. Try again." |
| 8 | `payload is! Map` (`:130-132`) | top-level array | same |
| 9 | `_items` (`:214-225`) | `acts`/`scenes`/`beats` missing or not a list of objects; **count ≠ requested** | same |
| 10 | `Act/Scene/Beat.schema.validate`, caught as `ValidationError` (`:206-210`) | `title` missing or not a string; **beat `objective` missing** (passed raw, not through `_text`); non-string text; outcome `label` missing; over-length fields | same |
| 11 | `possible_outcomes` check (`:160-165`) | not a list of objects (null or missing is fine) | same |
| 12 | `_checkNoLeak` (`:252-261`) | the player summary contains the (lower-cased) director notes, e.g. notes "None" or "-" | same |
| 13 | `OutlineDraft.validate` (`:191-204`) | cross-reference checks (engine-built, not expected from a reply) | same |
| 14 | `OutlineGenerator.generate` (`outline.dart:41-48`) | campaign, mode or brief mismatch (not reachable from a reply) | `InvalidInputError`, shown through `describeFailure` |
| 15 | `applyOutlinePlaces` | **never refuses**: a bad place gives that scene `location_id: null` (catches `_Rejection`, `EngineValueError`, `LocationMapError`) | — |
| 16 | `OutlineDraft.validate(changed.json)` + `applyChanges` (`outline_service.dart:183-188`) | not triggered by any probe | "That did not work…" (`describeFailure`) |

### 3. What #352 changed (`git diff 8a0ab6d..fa57f83 -- client/lib`)

- **Contract** (`outline_reply.dart:23-27, 39-41`). It adds a `location` object to each scene
  (`name`, `kind`, `building_type`, `description`) and three lines of rules. The `kind` and
  `building_type` lines list choices inline (`"kind": "region", "settlement", ... or "other",`),
  so the example template is no longer valid JSON.
- **Places in the system prompt.** Up to 20 place lines are added when the campaign has places.
  A new campaign has none: `outlinePlacesText` returns `''`.
- **Token estimate** (`outline_reply.dart:94-99`). The scene term went from 120 to 160 (+40 per
  scene). At the default size the estimate is 2040 → 2120, so `max_tokens` went 2048 → 2120.
- **Parser.** `readOutlineReply` adds only the lenient `_scenePlace`. Every refusal in rows 7-13
  is unchanged from before #352.
- **Service.** It adds `applyOutlinePlaces` (never throws), re-validation and a single
  transaction save. The probes show these succeed for every place shape tried.

### 4. Probe results (throwaway test, now deleted)

`client/test/zz_issue408_probe_test.dart` drove `OutlineService.generate` in direct mode with a
`MockClient` SSE stream (the same harness as `test/outline_service_test.dart`), for 1 act × 2
scenes × 3 beats. Results:

- **Outline saved.** These shapes all produced an outline:
  - the exact Haiku-like reply;
  - `kind` capitalised (places dropped);
  - `kind` not in the enum ("city", "tower");
  - `building_type` on a non-building;
  - `building_type` not in the enum;
  - `kind` null or missing;
  - `kind` copied literally from the contract;
  - `kind` as a list or number;
  - `location` as a string (places kept);
  - `location` missing or null;
  - extra location fields;
  - a name that is not a string, or is empty;
  - the same name with another kind;
  - a 300-character name with a 5000-character description;
  - a name that is only punctuation;
  - `location` as a list;
  - `place` used instead of `location`;
  - the whole reply in a ```` ```json ```` fence;
  - `possible_outcomes: null`.
- **Refused** (`outline_invalid_reply`). These shapes were refused:
  - a fence followed by trailing prose;
  - prose before the JSON;
  - a beat `objective` of null;
  - director notes "None" with a player summary that contains "None";
  - a beat `title` given as a number;
  - truncated JSON.

The existing `test/outline_service_test.dart` and `test/engine/outline_reply_test.dart` pass (51
tests).

### 5. Output size estimate

This is a synthetic reply with 1 act × 2 scenes × 3 beats, about 20 words per text field, and
characters ÷ 4 as the token count:

| | 2 outcomes per beat | 3 outcomes per beat |
|---|---|---|
| no `location` (pre-#352), compact / indented | ~1890 / ~2400 | ~2350 / ~3010 |
| with `location` (#352), compact / indented | ~2000 / ~2560 | ~2460 / ~3160 |

The budget is 2048 before #352 and 2120 after. Compact JSON with 2 outcomes per beat now sits
about 6% under the limit, down from about 8%. Indented JSON, or 3 outcomes per beat, is over the
limit either way. That makes the budget a weakness that predates #352 and that #352 made worse.
Whether Nova Lite or Muse Ember actually indents or writes longer fields has not been observed.

## Code References

- `client/lib/engine/src/outline_reply.dart:19-41`: the output contract; lines 25-26 are not valid JSON.
- `client/lib/engine/src/outline_reply.dart:94-99`: `outlineOutputTokens`.
- `client/lib/engine/src/outline_reply.dart:118-211`: `readOutlineReply`, all reply refusals.
- `client/lib/engine/src/outline_reply.dart:166-169`: beat `objective` is passed raw (no `_text` default).
- `client/lib/engine/src/outline_reply.dart:252-261`: `_checkNoLeak`.
- `client/lib/engine/src/turn_output.dart:46-58`: `stripCodeFence` (a whole-reply fence only).
- `client/lib/services/outlines/outline_service.dart:156-161`: error mapping that drops `problem`.
- `client/lib/services/outlines/outline_service.dart:530-563`: OpenRouter call and `max_tokens`.
- `client/lib/services/openrouter_client.dart:219-227`: request body (no `response_format`).
- `client/lib/services/openrouter_client.dart:279-284`: `finish_reason == 'length'` becomes `provider_truncated`.
- `client/lib/engine/src/location_proposals.dart:705-778`: `applyOutlinePlaces` (lenient).
- `client/lib/screens/outline_review_page.dart:51-53, 99-101, 153-180`: defaults, error text, generate.
- `client/lib/engine/src/models.dart:26` and `client/lib/services/campaign_prompt_settings.dart:42`: `defaultMaxOutputTokens = 2048`.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-352-outline-scene-locations-plan.md`:
  - line 198 sets the scene estimate from 120 to 160;
  - line 586 notes "output estimate by 40 tokens per scene";
  - line 621 is decision 5 (a bad place never refuses the outline). The code matches decision 5.
- `thoughts/shared/research/2026-12-10-issue-352-outline-scene-locations-research.md`: the #352
  research.
- Issue #407: Nova Lite turn replies' places are not parsed, while Muse Ember's are. That is a
  separate path (`applyLocationProposals`), but it is a second sign that Nova formats structured
  output differently.

## Open Questions

1. What error text does the user see with the failing model: "The reply was cut off at the output
   token limit" (token budget) or "The model returned an outline that could not be used" (reply
   format)? This decides between the hypotheses.
2. Which models fail exactly (Nova Lite? Muse Ember?), and does a raw reply from one of them show
   indentation, prose or fences, wrong counts, or a missing beat `objective`?
3. Did these models produce outlines before #352 (for example on a build from 8a0ab6d)? If they
   did, truncation or the invalid-JSON contract line is the likely trigger. If they did not, the
   cause predates #352.
4. What outline size and campaign `max_output_tokens` did the user choose? A larger size can also
   exceed a model's output cap (Nova Lite is about 5k), which OpenRouter may reject with a 400
   ("OpenRouter request failed").
5. Is "Meta Muse Ember" a reasoning model? If it is, reasoning tokens count against `max_tokens`
   and make truncation more likely.
6. Does Windows fail the same way, and does the offline template work? The code path is the same
   Dart code on both platforms, and the offline template uses no model, so both are expected:
   Windows the same, and the offline template working.
