# Issue #1013: search for the names behind the action's aliases

**Result: no measurable gain. The role question it targets still misses, on the replay and with a
real model. Do not merge for recall.**

Status (2026-12-23): closed as not planned. The code was never merged; it is in the closed pull
request #1075.

The memory search also looks for the name an action calls by a lore keyword, an NPC's card alias or
a place's alias, at half the weight of the player's own words. Baseline and method:
`issue-1012-paraphrase-recall.md`.

## Replay (no model)

`client/tool/measure/memory_probes_test.dart` reports the same before and after. A looser variant,
where an alias name may match on its own, also changed nothing and was not kept.

## Real model

One 300-turn run before (`d39bd1d`) and one after (`d153ec3`), DeepSeek V4 Flash
(`~deepseek/deepseek-v4-flash-latest`) as both story model and simulated player, in place of the
issue's Haiku 5.5 and DeepSeek Pro. Recalled, out of those asked. Reports:
`thoughts/shared/playtests/2026-12-23-long-run-1013-*.md`.

| Asked at turn | Own words, before | after | Other words, before | after |
|---|---|---|---|---|
| 100 | 7/10 | 6/10 | 3/11 | 3/11 |
| 200 | 11/12 | 9/12 | 2/13 | 3/13 |
| 300 | 11/12 | 10/12 | 1/13 | 0/13 |

"I total what the smuggler fronted me" was not in the prompt at turns 100, 200 or 300, before or
after. The other differences are between two separately played campaigns, one run each, and are not
evidence either way.

## Why

- The debt fact shares only the name "Maren" with that question. Many lines name Maren, so the
  search's rule against matching on one common word drops it, and without the rule newer lines
  about Maren still outrank it.
- The test campaign has one alias link ("the smuggler"), so this is a thin test. A campaign with
  rarer names or more aliases could differ; none was measured.
- Most paraphrase misses use no role or alias at all (#1012).
