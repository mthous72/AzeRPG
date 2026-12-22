# Issue #1012: recall when the player asks in other words

Every earlier recall probe shares a cue word with the detail it planted. This measures what happens
when the question shares none.

**Result: asked in other words, details planted after the start do not reach the prompt at turn
300, on the replay (1 of 12) or with either real model (0 of 6). The follow-ups go ahead.**

## What was added

- `client/test/support/paraphrase_questions.dart`: a second question for each planted detail, by
  role, synonym or description.
- `client/test/paraphrase_questions_test.dart`: fails if a question shares a search term with the
  planting turn, the stored fact or the expected answer. It uses the search's own `searchTerms`.
- The memory probes replay asks each detail both ways, the fixture's six early details included,
  and now labels lines the search found.
- The long-run playtest asks the paraphrases too with `AZERPG_PLAYTEST_PARAPHRASE=yes`. Its
  timeout is now six hours.

No change to `memory_search.dart` or to anything the model is told.

## Replay (no model)

Report: `thoughts/shared/playtests/2026-12-22-1012-paraphrase-replay.md`. Details in the prompt
when asked, own words against other words. "Early" is turns 1-5, "deeper" is turns 1, 50, 100 and
200 of the replay's own details. One early detail has two paraphrases, hence 7.

| Asked at turn | Early, own | Early, other | Deeper, own | Deeper, other |
|---|---|---|---|---|
| 100 | 4/7 | 2/7 | 7/9 | 3/9 |
| 200 | 4/7 | 3/7 | 9/12 | 6/12 |
| 300 | 4/7 | 2/7 | 9/12 | 1/12 |

The search returned none of the planted details to a paraphrased question. Those still in the
prompt were there from the pinned or known fact lists.

## Real models

300 turns, depth details at turns 50, 100 and 200, 4096 max output, simulated player, one run
each. Reports: `thoughts/shared/playtests/2026-12-22-long-run-1012-paraphrase*.md`. Cost: Haiku 5.5
$0.27, DeepSeek Pro $1.88.

| Model | Details | Asked at | Own: in prompt, recalled | Other: in prompt, recalled |
|---|---|---|---|---|
| Haiku 5.5 | early | 100 | 6/6, 6/6 | 7/7, 4/7 |
| | | 200 | 6/6, 6/6 | 7/7, 5/7 |
| | | 300 | 6/6, 6/6 | 7/7, 6/7 |
| | deeper | 100 | 4/4, 2/4 | 4/4, 3/4 |
| | | 200 | 6/6, 4/6 | 4/6, 2/6 |
| | | 300 | 6/6, 5/6 | **0/6, 0/6** |
| DeepSeek Pro | early | 100 | 6/6, 4/6 | 6/7, 3/7 |
| | | 200 | 6/6, 4/6 | 3/7, 0/7 |
| | | 300 | 6/6, 5/6 | **2/7, 1/7** |
| | deeper | 100 | 4/4, 1/4 | 3/4, 2/4 |
| | | 200 | 6/6, 4/6 | 2/6, 1/6 |
| | | 300 | 6/6, 5/6 | **0/6, 0/6** |

- Early details survive rewording with Haiku, whose recap carries them. DeepSeek's recap does not.
- A recap, a fact list or the recent turns is the only way a paraphrased question is answered.

## Decision

Paraphrases reach the prompt far less often than the existing probes, so the follow-ups go ahead.

The order is less clear than the issue expected. Only two questions use a role or nickname for
someone the engine holds an alias or character for (`maren-debt~role`, `edrin-secret~role`), so
this is **weak evidence for #1013**. Most misses are of the synonym or description kind, which
#1014 (search words written with each fact) addresses.

## Limits

- **Worst case.** The questions share no term at all, so a word search cannot match them by
  construction. How often players word things this way was not measured.
- One run per model, and model replies vary; read the gaps as direction.
- The deeper questions describe a bird instead of naming it. No alias data covers that, and a
  player would more often keep the name.
- The replay looks for the stored fact's words, so it does not count a passage of turn text that
  says the same thing differently. The playtest looks for the answer words and does.
