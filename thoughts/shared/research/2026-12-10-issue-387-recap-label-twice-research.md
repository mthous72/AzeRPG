---
date: 2026-12-10T15:41:40-05:00
researcher: mhouston-motzengineering
git_commit: 3fa3e09efedd8b2049c42e2c4dd2363822138077
branch: fix/issue-387-recap-label-twice
repository: AzeRPG
topic: "ISSUE-387: the play screen shows \"Recap: Recap:\""
tags: [research, codebase, recap, local-recap, local-turn-store, conversation-page, campaign-bundle, conversation-cache]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-387 — the play screen shows "Recap: Recap:"

**Date**: 2026-12-10T15:41:40-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 3fa3e09 (origin/main, merge of PR #386)
**Branch**: fix/issue-387-recap-label-twice
**Repository**: AzeRPG (mthous72/AzeRPG)

Paths are relative to the repository root. Every line number is at commit 3fa3e09, which is on
`origin/main`, so `https://github.com/mthous72/AzeRPG/blob/3fa3e09efedd8b2049c42e2c4dd2363822138077/<path>#L<line>`
is a permalink for any of them.

## Research Question

GitHub issue #387: in direct mode the play screen shows `Recap: Recap: 2 turns recorded. …`, and
offline mode shows `Recap: Offline recap: …`. The stored recap text carries a label (from
`LocalRecap.build`'s `label`), and the play screen adds a second one. Map every place the stored
recap text is produced and every place it is displayed or consumed, whether the label is used by
anything other than display (such as model prompts), and whether saved databases and bundles
already hold labelled recaps.

## Summary

- The recap text is produced in exactly one function, `LocalRecap.build`
  (`client/lib/services/local_recap.dart:23-65`). Its first sentence is
  `'$label: $count turn(s) recorded.'` (line 31). The label comes from
  `LocalTurnStore.recapLabel`, which `TurnStreamClient` sets to `'Recap'` for direct mode
  (`client/lib/services/turn_stream_client.dart:48`) and `'Offline recap'` for offline mode
  (line 61). The no-turns text `LocalRecap.empty` = `'No turns have been played yet.'` has no label
  (local_recap.dart:10).
- The text is written in three stored places: the `recaps` table row (`summary`), a `recap` field
  on every turn row, and the key-value conversation cache (`campaign_history_<id>` JSON `recap`).
  Exported bundles carry both the `recaps` row and the per-turn `recap` field.
- The text is displayed in exactly one widget: `Text('Recap: ${controller.recap}')` at
  `client/lib/screens/conversation_page.dart:345`. The resume screen has no recap widget of its
  own: it opens `ConversationPage` (`client/lib/screens/resume_campaign_page.dart:342`), so it shows
  the same line.
- The stored label is not sent to the model. The prompt's `[Story so far]` section is built by the
  engine's `ContinuityGenerator` from turn narrations (`client/lib/engine/src/turn_history.dart:58-75`,
  `client/lib/engine/src/continuity.dart:22-51`), not from `LocalRecap`. The device engine builds
  `Turn`s from only `id`, `player_input`, `narration`
  (`client/lib/services/turns/device_turn_engine.dart:991-1013`), so the per-turn `recap` field is
  never read by the engine. No code in `client/lib` reads a turn row's `recap` field.
- Saved databases and committed upgrade bundles already contain labelled recaps (for example
  `"summary":"Offline recap: 3 turns recorded. …"` in `fixtures/upgrade/bundles/*.azerpg.json`).
  A stored recap is reused as-is until a new turn is played (`local_turn_store.dart:126-135`), so
  a storage-only change leaves old labelled text on screen until the next turn, unless the stored
  rows are rewritten or the label is stripped when read.

## Detailed Findings

### Where the recap text is built

- `LocalRecap.build(turns, {required String label, int seed = 0})`
  (`client/lib/services/local_recap.dart:23-65`). Empty turns return `LocalRecap.empty` (line 28).
  Otherwise the parts are: `'$label: $count turn(s) recorded.'` (line 31), an opener sentence
  (lines 39-42), `Along the way: …` (43-50), `Most recently…` (51-63), joined with spaces (64).
  The doc comment says "Summarizes [turns] … under [label] (for example "Offline recap")".
- `LocalTurnStore` holds `recapLabel` (required) and `recapSeed`
  (`client/lib/services/turns/local_turn_store.dart:13-25`; doc: "Starts each recap, such as
  "Offline recap"."). It calls `LocalRecap.build` in two places:
  - `saveTurn` (line 97-98), on every saved turn.
  - `_storeRecap` (line 141), when `loadRecap` finds no stored recap covering the latest turn.
- `TurnStreamClient` constructor passes the label through `_store(...)`
  (`client/lib/services/turn_stream_client.dart:48`, `:61`, `:80-85`):
  `ProviderMode.direct` → `'Recap'`, `ProviderMode.offline` → `'Offline recap'`.
- History: the `Offline recap` label arrived with the offline runtime (15862a6, #95); stored recaps
  with #101 (31a11fc); the `recapLabel` parameter with the per-mode provider split (3d52bdc, #153).
  The `'Recap: ${controller.recap}'` widget text was last moved in 910dca8 (#155).

### Where it is stored

1. **`recaps` table** — one row per campaign, `id` = campaign id, payload
   `{campaign_id, summary, through_sequence}`
   (`client/lib/services/local_repositories.dart:76-146`; table DDL
   `client/lib/services/local_database_io.dart:117-119`, created at schema v3, lines 52-54).
   Written by `saveTurn` (local_turn_store.dart:115-120) and `_storeRecap` (145-146). Deleted with
   the campaign's turns on restore/rewind (local_database_io.dart:346-348).
2. **Per-turn `recap` field** — `saveTurn` writes `{...turn, 'recap': recap}` to the `turns` table
   (local_turn_store.dart:103). `docs/architecture/data-model.md:59` documents it ("A turn row holds
   its `sequence`, `player_input`, `narration` and `recap`"). Only the export path and one test
   (`client/test/local_turn_store_test.dart:51`) read it; no lib code reads it otherwise.
3. **Conversation cache** — `ConversationHistory.recap` is saved as JSON key `recap`
   (`client/lib/services/conversation/conversation_cache.dart:46-51`, `:96`, `:110`) after each
   successful reload (`conversation_controller.dart:234-238`) and read back when loading fails
   (`conversation_controller.dart:246-251`). It holds whatever `loadRecap` returned, label included.

### How it is loaded

- `LocalTurnStore.loadRecap` (local_turn_store.dart:126-135): no turns → `LocalRecap.empty`;
  a stored recap whose `through_sequence` equals the latest turn's `sequence` is returned unchanged;
  otherwise it is rebuilt (with the current mode's label) and stored.
- So a campaign last played offline and opened in direct mode returns the stored
  `Offline recap: …` text until the next turn is played, and vice versa.
- `DirectTurnProvider.loadRecap` / `OfflineTurnProvider.loadRecap` delegate to the store, or return
  `LocalRecap.empty` with no store (`direct_turn_provider.dart:241-242`,
  `offline_turn_provider.dart:118-119`). `TurnProvider.loadRecap` interface at
  `turn_provider.dart:195`; `TurnStreamClient.loadRecap` at `turn_stream_client.dart:198-199`.
- `ConversationController.reload` stores it in `_recap` (conversation_controller.dart:178-183,
  209); the getter is `recap` (line 88). A failed load leaves the last recap and sets
  `recapNotice` (213-215).

### Where it is displayed

- Only `client/lib/screens/conversation_page.dart:342-345`:
  `if (controller.recap.isNotEmpty) Padding(..., child: Text('Recap: ${controller.recap}'))`.
  The widget has no `Key`. Neighbouring lines use the same `Label: value` style with keys:
  `Text('Place: $place', key: Key('current-place'))` (349) and `'Scene: …'` (`current-scene`,
  354-359).
- With no turns the line reads `Recap: No turns have been played yet.` (the empty text has no
  label of its own).
- Resume screen: `client/lib/screens/resume_campaign_page.dart` has no recap code; it pushes a
  `ConversationPage` (line 342), so the resume flow shows the same line (fed from the cache in
  `resume_campaign_page_test.dart:27`).
- No other screen (journal, settings, export dialogs) shows the recap.

### Use in model prompts

- The turn prompt history is `TurnHistory.fromTurns` (`client/lib/engine/src/turn_history.dart:30-66`).
  Its `recap` is `ContinuityGenerator.generate(campaign, older).summary` (61-62): a join of each
  older turn's narration (`continuity.dart:34-43`, 55-68). Output section header `[Story so far]`
  (turn_history.dart:73).
- The engine's turns come from `_history` in `device_turn_engine.dart:991-1013`, which copies only
  `id`, `campaign_id`, `player_input`, `narration`. The stored `LocalRecap` text and its label are
  therefore not part of any prompt.

### Exported / imported campaign bundles

- Export: `CampaignPorter` reads the `recaps` row and writes `recap: {summary, through_sequence}`
  (`client/lib/services/portable/campaign_porter.dart:140`, `:157-162`); turn rows are exported
  whole, so each carries its `recap` field (`docs/architecture/portable-bundle.md:23-25`).
- Bundle model: `CampaignBundleEntry.recap` (`campaign_bundle.dart:393`, `:404`, `:418`). Parse
  checks only that `summary` is a String and `through_sequence` matches the turns
  (`campaign_bundle.dart:539-547`); the text is not inspected.
- Import: the bundle's recap row is written to `recaps` unchanged (`campaign_porter.dart:363-371`);
  a merge that adds no turns keeps the device's recap (362). Bundles from before recaps (database
  schema 2) have no recap and it is rebuilt when first asked for (`campaign_bundle.dart:140`,
  `portable-bundle.md:51`, `:122`).
- Committed upgrade fixtures contain labelled text:
  `fixtures/upgrade/bundles/b66c506-format-v1.azerpg.json`, `9066b8e-format-v2.azerpg.json`,
  `382ff6d-format-v4.azerpg.json` (`recap.summary` and per-turn `recap` start
  `Offline recap: N turn(s) recorded.`); `6901e86-format-v1.azerpg.json` has `"recap":null` and
  per-turn `"Offline recap: 1 turn recorded."` etc.

### Tests that pin the current text

Display (expect the `Recap: ` prefix plus a fake provider's unlabelled text):
- `client/test/conversation_page_test.dart:209`, `:278` (`'Recap: Saved recap'`), `:313`
  (`'Recap: Recovered recap'`); fake recap set at 56, 272.
- `client/test/current_scene_test.dart:271`, `:292`, `:345` (`'Recap: So far.'`); fakes at 30, 247, 268.
- `client/test/resume_campaign_page_test.dart:42` (`'Recap: Earlier'`, cache JSON at 27).

Builder/storage (expect the label inside the stored text):
- `client/test/recap_storage_test.dart:138` and `:160` (`startsWith('Offline recap: …')`), `:172`
  (`startsWith('Recap: 1 turn recorded.')`); other `LocalRecap.build(..., label: 'Recap')` calls at
  166, 171, 181, 193, 200-201.
- `client/test/local_turn_store_test.dart:51` (stored summary equals the turn row's `recap`).
- Many tests construct `LocalTurnStore(database, recapLabel: 'Recap' | 'Offline recap')` (about 25
  call sites, e.g. `campaign_cast_test.dart:284`, `device_turn_engine_test.dart:66/81/708`,
  `outline_review_page_test.dart:521`); they do not assert on the label.
- Label-agnostic: `offline_turn_stream_test.dart:35`, `provider_modes_test.dart:77`,
  `integration_test/relaunch_test.dart:62`, `:70` use `contains('N turn')`.
- `campaign_portability_test.dart` uses its own literal recap strings (`'Recap of 2 turns'`, line
  71/273/566; per-turn `'recap through $sequence'`, line 41) and does not depend on `LocalRecap`.

## Code References

- `client/lib/services/local_recap.dart:10` — `LocalRecap.empty` (no label)
- `client/lib/services/local_recap.dart:21-32` — `build` and the `'$label: …'` first sentence
- `client/lib/services/turn_stream_client.dart:48,61,80-85` — `'Recap'` / `'Offline recap'` labels
- `client/lib/services/turns/local_turn_store.dart:23-24,97-103,115-120,126-152` — label field, save, load, rebuild
- `client/lib/services/local_repositories.dart:76-146` — `StoredRecap`, `LocalRecapRepository`
- `client/lib/services/local_database_io.dart:52-54,117-119,346-348` — `recaps` table
- `client/lib/services/conversation/conversation_cache.dart:46-51,96,110` — cached recap
- `client/lib/services/conversation/conversation_controller.dart:88,178-215,234-251` — recap state
- `client/lib/screens/conversation_page.dart:342-345` — the only display, `'Recap: ${controller.recap}'`
- `client/lib/screens/resume_campaign_page.dart:342` — resume opens `ConversationPage`
- `client/lib/services/portable/campaign_porter.dart:140,157-162,362-371` — export/import of recap
- `client/lib/services/portable/campaign_bundle.dart:393-418,539-558` — bundle recap field and check
- `client/lib/engine/src/turn_history.dart:58-75`, `continuity.dart:22-51` — prompt recap (separate)
- `client/lib/services/turns/device_turn_engine.dart:991-1013` — engine turns omit stored `recap`

## Architecture Documentation

- The recap is a client-only, model-free summary, deterministic for given turns and seed
  (local_recap.dart:3-5). It is denormalised: the latest copy in `recaps`, a per-turn copy on each
  turn row, and a display copy in the conversation cache.
- The stored recap is cached by `through_sequence`; it is rebuilt only when the turns move past it,
  so text format changes in `LocalRecap.build` reach the screen at the next turn (or after a
  restore/rewind, which deletes the `recaps` row).
- The play screen labels its status lines inline as `Label: value` (`Recap:`, `Place:`, `Scene:`,
  `Objective:`, `Status:`).
- The mode distinction ("Offline recap" vs "Recap") exists only inside the stored text; the play
  screen separately shows the mode through `_OfflineNotice` / `_SessionCostBar`
  (conversation_page.dart:340-341).

## Historical Context (from thoughts/)

- No earlier research or plan covers the recap label. Recap appears only in passing in
  `thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md:311`
  ("the saved turn, recap and recovery state remain") and in other issue docs (#334, #346, #347)
  as surrounding context.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md` — the `Place:` line
  next to the recap on the play screen.

## Open Questions

1. Which side owns the label: drop the screen's `Recap: ` prefix (keeps the mode-specific
   "Offline recap" wording; no stored data changes) or drop the label from `LocalRecap.build`
   (screen keeps `Recap: `; "Offline recap" wording disappears unless the screen adds it)?
2. If the label is removed from storage: should existing labelled text in `recaps`, turn rows,
   the conversation cache, and imported/older bundles be handled — by a DB migration, by
   stripping a leading `Recap: ` / `Offline recap: ` when read, or by accepting old text until the
   next turn rebuilds the recap? (The per-turn `recap` field and old bundles would keep the label
   regardless unless rewritten.)
3. If the screen prefix is dropped: should `LocalRecap.empty` ("No turns have been played yet.")
   and recaps from fake/other providers (unlabelled) still get a label, given they would then show
   with none?
4. Should a campaign whose stored recap was built in the other mode (e.g. `Offline recap:` shown in
   direct mode until the next turn) be considered correct?
5. Should the `recapLabel` parameter on `LocalTurnStore` / `LocalRecap.build` (about 25 test call
   sites) be kept, or removed if storage goes unlabelled?
