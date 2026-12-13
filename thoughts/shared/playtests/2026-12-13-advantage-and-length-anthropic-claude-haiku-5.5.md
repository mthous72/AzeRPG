# Advantage and the output limit: anthropic/claude-haiku-5.5 (#687)

Two follow-ups from the features playtest of 2026-12-13 (`2026-12-13-features-anthropic-claude-haiku-5.5.md`, findings 4 and 5), measured with the features playtest tool (`client/tool/playtest/features_playtest_test.dart`, scenarios A5 and LEN) through the real `DirectTurnProvider` and Claude Haiku 5.5 on OpenRouter.

| Field | Value |
|---|---|
| Date | 2026-12-13 |
| Branch | fix/issue-687-advantage-output (from main b2f8897; the "after" run had the prompt change uncommitted) |
| Model | anthropic/claude-haiku-5.5, temperature 0.7 (check decisions 0), max output 2048 |
| Runs | Baseline: A5 + LEN, 62 requests, $0.0218. After: A5 only, 33 requests, $0.0058 |
| Total | 95 model requests, $0.0276 (turn requests; the one story summary is not priced by the tool) |
| Tool reports | `2026-12-13-advantage-and-length-baseline-run-anthropic-claude-haiku-5.5.md`, `2026-12-13-advantage-and-length-after-run-anthropic-claude-haiku-5.5.md` |

Dry runs against `tools/fake_openrouter.py` came first and cost nothing.

## Part 1: advantage

### Method

A5 now plays 16 actions, each in a new campaign of its own (a 5e fighter with no conditions), so the cases do not lean on each other:

- **8 helped:** an ally holding the rope, a boost and a tied-off rope, an ally distracting the clerk, a chart and a guide, a crowbar, an hour watching the guard's rounds, a spyglass, the high ground.
- **6 controls:** the same actions without the help (climb the wall, force the door, take the ledger, steer the skiff, sneak past the guard, search the quay). Advantage here would be wrong.
- **2 hindered:** one arm bound; pitch dark and driving rain.

The decision's `"advantage"` field is scored. Every action got a check in both runs.

### Results

| Case | Baseline (current line) | After (new line) |
|---|---|---|
| Helped: asked for advantage | **3 of 8** | **8 of 8** |
| Controls: asked for neither (no false advantage) | 6 of 6 (0 false) | 6 of 6 (0 false) |
| Hindered: asked for disadvantage | 1 of 2 | 2 of 2 |

In the baseline, the five helped actions without advantage still named the help in the reason: "though Brann's rope gives some help", "though the crowbar gives a helpful edge", "though the hour of observation gives the player an edge". The model saw the help but didn't treat it as advantage. With the examples in the line, it asked for advantage on all eight. On the controls, the after run's decisions matched the baseline's exactly (temperature 0, same text). The bound-arm climb went from a harder DC only to a harder DC with disadvantage.

### The change

`situationalAdvantageInstruction` (`client/lib/engine/src/check_decision.dart`), the line #682 made removable through engine rules:

- Before: `Add "advantage": "advantage" or "disadvantage" only when the situation clearly helps or hinders the action. The engine applies conditions and armor itself.`
- After: `Add "advantage": "advantage" or "disadvantage" only when the situation clearly helps or hinders the action: help from an ally, a fitting tool, a good plan or a clear positional edge usually means advantage, and a clear hindrance disadvantage. The engine applies conditions and armor itself.`

Kept: the helped rate rose (3/8 to 8/8) and the control false rate didn't (0/6 both times). This is the check-decision request, not the cached story prompt, so prompt caching is unaffected. No baseline or fixture pins the text; tests refer to the constant. When engine rules turn situational advantage off, the whole line is still removed (`checkDecisionInstructionsFor`).

**Limits:** one run of 16 actions per arm. The decision runs at temperature 0, but a different scene would give a different decision. The controls are plain actions. A borderline case, such as a tool that is merely ordinary for the job, was not tested.

## Part 2: the output limit

### What was measured

The recorder now keeps each reply's finish reason, its completion and reasoning tokens (OpenRouter usage), and the length of its narration and proposals (the text before and after `"proposals"`). LEN plays 20 turns in one campaign: the four helped actions A5 played on 2026-12-13, in order (turn 3 was the one cut off), then 16 ordinary turns (an inn, the harbour master, booking passage). Those 16 turns skip the check decision to save requests.

| Measure | Baseline (A5 + LEN) | After (A5) | All |
|---|---|---|---|
| Story replies | 36 | 16 | 52 |
| Cut off (finish reason `length`) | 0 | 0 | **0** |
| Completion tokens, median / largest | 522 / 1045 | 349 / 598 | |
| Visible reply (completion minus reasoning), median / largest | 319 / 522 | 329 / 417 | largest 522 |
| Replies that reasoned | 18 | 2 | 20 |
| Reasoning tokens, median / largest | 388 / 685 | 302 / 302 | largest 685 |
| Longest narration part / proposals part (characters) | 1178 / 471 | 857 / 354 | |

**The cut-off did not happen again.** LEN turn 3 (the same action at the same point in the campaign) finished normally with 739 completion tokens, 525 of them reasoning. Over 52 story replies none was cut. Counting the original playtest's 17 replies, that is 1 cut-off in 69 story replies (about 1.5%).

**Which part is long:** the reasoning, not the proposals. The visible reply (narration plus proposals JSON) never went above 522 tokens, a quarter of the limit, and the proposals part was never more than 471 characters (about 120 tokens). Reasoning is what varies. The model reasoned on 20 of the 52 replies, using up to 685 tokens, even with the app asking for minimal reasoning (`reasoning: {effort: minimal}`). Reasoning counts toward the 2,048-token limit. The largest reply seen (1045 tokens) was 685 reasoning and 360 visible. The reply the 2026-12-13 run cut off was not recorded raw (that run's tool did not keep finish reasons or reasoning). The likeliest cause is a turn with an unusually long reasoning pass plus a normal reply. Long proposals would need about four times the longest seen here.

### Decision: acceptable, no change to the limit

- **Rare:** 1 in 69 story replies across both runs, and 0 in 52 here.
- **The cause isn't the proposals,** so shorter proposals or caps would not help.
- **The app already handles it, and tells the player.** When the reply is cut after the story began, `DirectTurnProvider` keeps the narration and saves it with no proposals. That turn's state updates are skipped, not applied half-read. The player sees `cutOffNotice`: "The reply reached the output limit, so it may end early and its story updates were skipped." (#481). The check result is still saved with the turn. A cut-off before any story fails the turn as before. So the updates aren't skipped silently, and no new notice is needed.
- **Why not raise `defaultMaxOutputTokens`:** the worst reply seen used half the limit, so there is no evidence 2048 is too low. If cut-offs show up more often, raise the default to 3072 then. That leaves reasoning more room without changing what the visible reply needs.

### A related finding (not fixed here): reasoning replies often drop the JSON

Of the 20 replies where the model reasoned, **16 had no `"proposals"` at all**: the reply was plain prose (for example, the after run's helped-2 reply starts `Ari's boots scrape against the wet shing...` with no `{"narration"`). The app reads plain prose as the narration (the #407 repairs), so the turn plays. But **that turn's state updates are lost, and the player isn't told**. None of the 32 replies without reasoning did this. Over both runs that is 16 of 52 story turns (31%) with no state update possible. It is a bigger loss than the cut-off, and its cause is the reasoning. One option is to stop asking Haiku to reason at all on story turns. Another is to flag a reply with no JSON object. This is out of scope for #687; it should get its own issue.

## Tool changes

`client/tool/playtest/features_playtest_test.dart` (not run by `flutter test` or `tools/check.ps1`):

- A5: 16 cases (8 helped, 6 controls, 2 hindered), each in its own campaign, scored from the decision's `"advantage"`. Mismatches are listed under the scenario.
- LEN: the long run described above.
- The recorder keeps each reply's finish reason, reasoning and usage. Each story turn's report line gives the finish, tokens, narration/proposals length, and the reply's start and end. Replies cut off at the limit are written out in full. A summary table counts cut-offs.
- About 77 requests for a full run (A5 32, LEN 24).
