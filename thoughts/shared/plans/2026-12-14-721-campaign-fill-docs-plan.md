# Issue #721: docs and real-model playtest for campaign fill — implementation plan

Issue: https://github.com/mthous72/AzeRPG/issues/721 (child of epic #714). Branch from `dev/epic-714`; PR base `dev/epic-714`. Research: `thoughts/shared/research/2026-12-14-721-campaign-fill-docs-research.md`.

Scope: docs, short in-app helper text, and a playtest tool. No other code changes. Prompt changes the playtest shows are needed are reported in the playtest report, not made (unless a one-line trivial fix, see Decisions).

## Phase 1: README and docs
- `README.md`, under `## Features`, add a group **Starting a campaign** (after Characters):
  - A campaign can start from one character. **Fill in the rest** on the new campaign page asks the campaign's story model to write the empty fields (title, premise, story and tone, world rules, type, relationship start, play style) from the cards; you review them before they apply. It never overwrites text you typed.
  - **Expand** on a field builds on your text; **Clear** empties it and **Undo** brings it back (one step). On campaign settings, **Regenerate from cards** writes new story and tone, world rules and custom instructions from cards you pick; Save keeps them.
  - It runs only when you tap, uses the campaign's provider and model, never changes content limits, Explicit mode, heat level, engine rules or character cards, and is off in offline mode.
  - If it fails (no key, model declines, timeout, unreadable reply) a message says what to do and your text is kept. Cards are cut to 1,500 characters per field; lorebook entries and alternate greetings are not sent (state the real result of the playtest once known, see Phase 3). Cite #714, #715-#720.
- `docs/operations/testing-strategy.md`: add `## Campaign fill playtest` after the Recall playtest section: purpose, file, scenarios, request estimate, env table, PowerShell run block (Phase 3 steps), report location.
- `docs/product/user-journeys.md`: if it lists the new-campaign steps, add one line for Fill in the rest; otherwise leave it.

## Phase 2: in-app help text (no help page exists; help is inline)
- `client/lib/screens/campaign_creation_page.dart` `_fillButton()` (about L729): add a `Text` (bodySmall) under the button: "Writes the empty fields from your cards. Your own text is never replaced." Key `campaign-fill-help`.
- `client/lib/screens/campaign_settings_page.dart` near `settings-regenerate` (about L507): helper line "Writes new text from the cards you choose. Review it, then Save to keep it." Key `settings-regenerate-help`; shown only when the button is.
- `client/lib/screens/widgets/campaign_expandable_field.dart`: add `Tooltip`s to the buttons without changing keys or Semantics labels: Expand "Add detail to your text", Clear "Empty this field. Undo brings it back."
- Failure text already exists (#720); document it in the README only, do not reword. If the playtest shows a message is wrong, record it, do not change it.
- Tests: extend `client/test/campaign_creation_fill_test.dart` and `client/test/campaign_settings_fill_test.dart` with `find.byKey` assertions for the two helper keys (present with a generator; absent offline). Existing expand/clear tests must still pass.

## Phase 3: the real-model playtest
New file `client/tool/playtest/campaign_fill_playtest_test.dart`, modelled on `features_playtest_test.dart` (same header style, `// ignore_for_file: avoid_print`, `_Recorder`, key redaction, report writer, `-raw.md`). Outside `test/`, so `flutter test`, `tools/check.ps1` and the pre-push hook never run it; runs only by explicit path from `client/`.

Setup: OpenRouter client via `buildInferenceClient` with the key in `InMemorySecureKeyStore`; `CampaignFillGenerator(testRouter(keys, defaults: CampaignModelSettings(model: model), httpClient: recorder))` (check `test/support/model_router.dart` for the signature first). Env: `AZERPG_PLAYTEST_KEY`, `_MODEL`, `_CONFIRM`, `_OUT` (default `../thoughts/shared/playtests`), `_BASE_URL`, `_ONLY`, `_MAX_OUTPUT` (raise for reasoning models). Without CONFIRM=yes: print the estimate and `markTestSkipped`. A pre-flight test asserts the scenario table adds up to `_expectedRequests`.

Scenarios (real `CampaignFillGenerator`, same calls the pages make):
- **S1 one-character start** (3 requests): one player card (Ari), short description, nothing else. (1) `fillEmpty` for the seven new-campaign fields. (2) `suggest(premise)` as Expand on the filled premise. (3) `suggest(worldRules)` as Expand on a short player-typed rule ("Magic has a cost."). Clear and Undo: Clear premise in the held form map, assert empty; run `fillEmpty` again (request 4) and assert only the cleared field is refilled and the others are byte-identical; restore the old premise (Undo) and assert equal. So S1 is 4 requests.
  Objective checks: every value non-empty; campaign_type and play_style are engine values; no protected keys; Expand output keeps the player's text details; player-typed fields unchanged by `fillEmpty`; lengths; finish reason and tokens from the recorder.
- **S2 long card** (3 requests): an NPC card (Edrin) with a description of about 3,500 characters with planted details past character 1,500 (T1 a scar on the left hand from the Siege of Vael, T2 a debt of 40 silver to the ferryman); 3 lorebook entries (L1 the tide-bell rings only at neap tide, L2 the salt-guild password, L3 a sunken chapel under the old pier); 3 alternate greetings (A1 a lighthouse keeper named Maren, A2 a stolen map, A3 a winter setting); a first message with one detail (F1). (5) `fillEmpty` baseline, what the app does today. (6) The same request with extra context: the `_Recorder` rewrites that one request body (as REASONING_FIELD does) to append the cut tail, lorebook entries and all alternate greetings as an `extra_context` key. (7) `regenerate` of story and tone, world rules, custom instructions, baseline (the settings page path).
  Objective checks: whether each planted detail appears in the sent prompt (baseline vs extra) and in the output (case-insensitive keyword each); a missed-detail table per run; output length differences.
- Second provider: not planned (harness is OpenRouter-only). Free vs paid is the model ID.

Request estimate: S1 4 + S2 3 = 7 requests, at most 10 with the single retry (10 s wait, as in the features playtest); about 7 x 4,000 prompt and 7 x 600 completion tokens: cents on a paid model, free on `:free`. Two models: at most 20 requests.

Report: `thoughts/shared/playtests/2026-12-14-campaign-fill-<model-slug>.md` (+ `-raw.md` with every request body and reply, key redacted). Sections: settings and estimate vs actual; S1 outputs quoted in full with the objective checks and room for a reader's usability judgement; S2 planted-detail matrix (baseline vs extra context); What the generator misses; Would extra context help (per detail class, with evidence); Prompt or code changes needed (reported only); failures and retries; tokens and cost.

Run steps (from `client/` in the worktree, PowerShell; key lives only in this shell's env and is removed after):
1. `flutter test tool/playtest/campaign_fill_playtest_test.dart` with no key: expect a skip, and the pre-flight test passes.
2. Dry run against the fake server: from the repo root `python tools/fake_openrouter.py --port 8765` (note its process id, stop only that one); `$env:AZERPG_PLAYTEST_KEY='sk-smoke-ok-dry'; $env:AZERPG_PLAYTEST_BASE_URL='http://127.0.0.1:8765/api/v1'; $env:AZERPG_PLAYTEST_CONFIRM='yes'; $env:AZERPG_PLAYTEST_OUT="$env:TEMP\fill-dry"`; run; confirm a report is produced and unreadable fake replies are reported, not fatal; clear the env.
3. Real runs: `$env:AZERPG_PLAYTEST_KEY=(Get-Content "$env:USERPROFILE\.azerpg-playtest-key" -Raw).Trim()` (never echoed). Run once without CONFIRM for the estimate, then `$env:AZERPG_PLAYTEST_CONFIRM='yes'` and run on the paid default; then set `$env:AZERPG_PLAYTEST_MODEL='<a :free model, for example google/gemma-4-31b-it:free>'` and `$env:AZERPG_PLAYTEST_MAX_OUTPUT='4096'` and run again. Finish with `Remove-Item Env:AZERPG_PLAYTEST_*`.
4. Read both reports, write the judgement sections, put the findings in the README card-limit sentence and the PR body. Confirm neither report nor raw file contains the key: a script that prints only a match count.

## Verification (from `client/`)
- `dart format --set-exit-if-changed lib test tool`
- `flutter analyze`
- `flutter test test/campaign_creation_fill_test.dart test/campaign_settings_fill_test.dart test/campaign_fill_generator_test.dart`, then the full `flutter test` (confirm it skips `tool/`).
- `flutter test tool/playtest/campaign_fill_playtest_test.dart` (skips) and the dry run in step 2.
- Both reports exist under `thoughts/shared/playtests/`; README links resolve.
- Optional manual: the new campaign page shows the helper line; settings shows it with a generator and hides it offline.

## Decisions Made Autonomously
1. **Where is in-app help?** Question: the issue asks for in-app help but the app has no help page. Choice: short helper lines and tooltips beside the controls. Rationale: that is how other features are explained here (hints, helperText, ErrorText); a help page would be new UI beyond a docs issue. Revisit if you want a real help screen.
2. **Second provider.** Question: free and paid providers, and the second (Agnes) key. Choice: OpenRouter only; free vs paid by `AZERPG_PLAYTEST_MODEL`. Rationale: the features-playtest harness is OpenRouter-only, and `.azerpg-playtest-backup-key` is documented for Google AI Studio, not confirmed as Agnes, and would need the recall harness's router wiring. Revisit if a direct paid-provider run is wanted: copy the recall playtest's provider setup.
3. **How to test "extra context would help".** Choice: the recorder appends the missing tail, lorebook and alternate greetings to one variant request, with no app code change. Rationale: answers the question without touching the generator; changing what is sent is a follow-up the report recommends. Revisit when acting on the report.
4. **Request count.** Choice: 7 requests per model, 2 models, at most 20 total with retries. Rationale: Fill in the rest is one request for all fields, so seven calls cover every scenario; cents of cost. Revisit to repeat runs for variance (single samples are anecdotal).
5. **Clear and Undo.** Choice: checked on the held form data, no model request beyond the refill. Rationale: they are client-side; widget tests already cover the UI. Revisit if you want a widget-level playtest.
6. **Prompt changes.** Choice: reported in the playtest report, not made; only a one-line trivial wording fix would be made, with a test. Rationale: #721 is docs and playtest; prompt edits change shipped behaviour. Revisit after reading the report, as a new issue.
7. **Key handling.** Choice: the key is read from `C:\Users\Matthew Houston\.azerpg-playtest-key` into the shell env only for the run, never printed, then removed. Rationale: the playtest header's convention and the saved memory on playtest keys. Revisit if keys move.
