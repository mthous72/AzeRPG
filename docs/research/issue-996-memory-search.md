# Issue #996: making memory more persistent in long campaigns

Question: should the prompt pick facts by searching the local database for the player's words? Short answer: **yes, a keyword search of the visible facts by the player's action, adding the top 3 matches in their own slot group.** It costs about 35 to 55 tokens and a few milliseconds. This report measures that and the other options. It changes no engine code, so no player review is needed to merge it.

Raw numbers: `thoughts/shared/playtests/2026-12-20-996-memory-search.md`. Harness: `client/tool/measure/memory_search_test.dart` (run by path from `client/`; no model is called).

## What was measured

The 200-turn replay of #985, extended to 300 turns. From turn 41 each turn adds a memory and every other turn a world fact, as a model that keeps proposing facts would. At turns 100, 200 and 300 each of the six recall questions of the fixture is asked as the next action. For each, the report gives:

- whether today's prompt holds the planted detail,
- the detail's recency rank among stored visible facts of its kind (what raising the caps would have to reach),
- its rank in a prototype keyword search (terms of the question, stop words removed, light stemming, rare terms weighted higher, ties to the newest),
- the tokens of the top 3 and top 5 results.

Visible stored facts: 131 at turn 100, 281 at 200, 431 at 300. Nothing is lost from storage; the loss is in selection, as the issue says.

## Results

| | Turn 100 | Turn 200 | Turn 300 |
|---|---|---|---|
| Details in today's prompt (of 6) | 3 | 3 | 3 |
| Found at rank 1 or 2 by search on the action alone | 6 | 6 | 6 |
| Found in the top 5 by search on action + last 2 turns of text | 2 | 5 | 2 |

Today's prompt holds `gate-password`, `ari-promise` and `edrin-secret` and loses `maren-debt`, `clerk-name` and `hidden-key` at every checkpoint. Search on the action found all six at rank 1, except `edrin-secret` at rank 2.

Raising the caps does not work. The details sit at recency rank 50 to 75 of their kind at turn 100 and 150 to 275 at turn 300. A cap would have to grow with the campaign, which is the problem the caps exist to prevent.

Searching on the action plus the last two turns was worse (rank 2 to 28). The prototype fed the raw stored turns, which carry fields and the fixture's repeated narration, so this is partly a flaw of the prototype. It still shows the risk: recent text adds many common words and pushes the right fact down. Use the action alone, and let the existing names-in-play tiers (#472, #473) keep covering the recent text.

Cost and speed:

- Top 3: 34 to 53 tokens; top 5: 64 to 94. About 0.5% of a 6,700-token prompt.
- Search time in Dart over 431 facts: median 2 ms, worst 9 ms (a desktop test host; a phone will be slower, but nowhere near a model call).

## The options

| # | Option | Verdict | Why |
|---|---|---|---|
| 1 | Keyword search by the player's action | **Recommend** | Found all 18 asks in the top 2. Deterministic, testable, cheap. |
| 2 | Raise or split caps | Split only | Raising does not reach (rank 50 to 275). A separate "found by search" group is how option 1 should ship, so matches do not compete with the newest facts. |
| 3 | Better ranking (importance, mention count, last use) | Not now | Importance is already how pinning works (0.9 or more). Filler and planted facts rank alike unless the model sets importance well, which it does not. Revisit with real-model data. |
| 4 | Overflow note naming what was left out | Not now | Costs tokens on every turn and relies on the model asking. Search covers the same need without a round trip. |
| 5 | Recap that keeps named details | Separate | The recap already carries some details (see #985). It is a model call, so it is not deterministic. Track under the recap work, not here. |
| 6 | Embeddings | **Rule out** | An extra dependency and an on-device model for a problem keywords already solve in the measured cases. Reconsider only if paraphrase misses show up in real play. |

## Things to settle

- **FTS5.** Present in the desktop test build (SQLite 3.42.0: FTS5, FTS4 and FTS3 all work). Not verified on Android, iOS, macOS or Linux builds; mobile uses the system SQLite, and old Android releases may lack FTS5. This does not matter if the search stays in Dart.
- **FTS or Dart.** Facts live as JSON in a `payload` column, so FTS would need a shadow index table, a migration, and syncing on every fact change, snapshot and restore. Dart matching over the loaded facts was 2 ms at 431 facts. Recommend Dart; revisit if a campaign holds tens of thousands of facts.
- **Token budget.** 3 results is about 35 to 55 tokens. Cap at 3, plus a hard token ceiling (about 100) so long facts cannot grow it.
- **Hidden facts.** The search takes only player-visible facts as candidates. Hidden facts stay on their existing path into the protected instructions. A test must assert that a hidden fact matching the action never appears in the scene layer.
- **Determinism.** Sort by score, then newest, then ID. No randomness, no clock.
- **Extraction.** Search cannot fix a detail that was never stored. In #985's real runs two models never turned planted details into facts at all. That is a prompt and model problem and is a separate follow-up.

## Limits of this measurement

- The fixture's questions share words with their facts ("the word that opens the Silver Gate" against "password of the Silver Gate"), but only partly. A player who paraphrases hard ("the thing I owe the smuggler") would miss. Option 1 misses paraphrases by design.
- Facts are the fixture's own short lines. Real facts are longer and noisier.
- Six questions, one campaign, scripted replies. The ranks show the mechanism works, not how often it will in play.
- Whether the model then uses the added facts is not measured; that needs the real-model probes of #994.

## Recommendation

1. Build option 1 in Dart: search visible facts by the player's action, add the top 3 under their own heading ("Possibly relevant"), counted outside the caps, token-capped, deterministic.
2. Measure it with the real-model recall probes (#994) at turns 100, 200 and 300 before it ships.
3. Because it changes what the model is told, **the player reviews it before it merges** (no merge on prompt-change test results).
4. Do not build FTS, embeddings, an overflow note or importance ranking yet.

Follow-up issues: the search tier (1 to 3 above), and better extraction of planted details (the two models that never stored them).
