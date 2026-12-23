# Issue #1014: search words written with each fact

**Result: with this contract wording, search words did not improve paraphrase recall. Do not merge
as it is.**

Status (2026-12-22): closed as not planned. The code was never merged; it is in the closed pull
request #1023.

The model is asked for up to 5 `keywords` with each fact; the search scores a fact on its line and
those words. Baseline and method: `issue-1012-paraphrase-recall.md`. One 300-turn run each with
Haiku 5.5 and DeepSeek Pro, one run per model. Reports:
`thoughts/shared/playtests/2026-12-22-long-run-1014-search-words*.md`.

## Paraphrased questions at turn 300

| Model | Details | #1012: in prompt, recalled | With search words |
|---|---|---|---|
| Haiku 5.5 | early | 7/7, 6/7 | 6/7, 3/7 |
| | deeper | 0/6, 0/6 | 1/6, 1/6 |
| DeepSeek Pro | early | 2/7, 1/7 | 1/7, 1/7 |
| | deeper | 0/6, 0/6 | 0/6, 0/6 |

The differences are within what one run per model can show.

## Why

In the Haiku run, all 70 fact proposals in the first pass over the saved replies carried
`keywords`, but they mostly repeated the fact's own words, although the contract says not to:

| Fact about | Words written |
|---|---|
| the clerk Oswin's towel | clerk, towel, Oswin |
| the white heather promise | heather, promise, wife, grave |
| the Cormorant ferry and the saffron | saffron, barley, Cormorant, toll |
| the loan and the hidden key | coins, key, hood, Maren |

A repeated word adds nothing to the search. Some words were new ("smuggler" on the gate password,
"coins" on the loan), too few to move the measure.

The four details planted at turns 100 and 200 were never proposed as facts in that run, so no
search words could reach them. That is #1007's problem.

## Cost

| | Haiku #1012 | Haiku | DeepSeek #1012 | DeepSeek |
|---|---|---|---|---|
| Facts recorded in 347 turns | 40 | 66 | 85 | 72 |
| Completion tokens, whole run | 145,630 | 159,893 | 126,119 | 132,509 |
| Requests | 442 | 481 | 402 | 403 |

- The contract adds 78 tokens to every turn's prompt on the long fixture.
- Completion tokens rose 10% (Haiku, which also made 9% more requests) and 5% (DeepSeek).
- Facts recorded moved in opposite directions, so no effect can be claimed either way.

A first Haiku run stopped at turn 46 after three unreadable replies on one turn. The full rerun had
none in 300 turns, and all of its saved replies ended normally.

## Options

1. **Change the wording and measure again.** For example, show a fact and its words as an example,
   and ask only for words that do not appear in it. About $2.20 a measurement.
2. **Drop words that repeat the fact.** Cheap to add, saves stored clutter, but recovers no reply
   tokens and finds nothing new by itself.
3. **Close #1014** and put the effort into #1007, since details that are never stored cannot be
   helped by search words.
