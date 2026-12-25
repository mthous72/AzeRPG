# Relationship campaign on DeepSeek V4.1 Flash (#1141)

The playtest of [2026-12-24](2026-12-24-1141-relationship.md) (Qwen4 35B), repeated on `deepseek/deepseek-v4.1-flash-1214` on 2026-12-25, main d90037e9: the same script, card, pace and outline. The owner asked for this model. Cost: $0.08 for everything here.

**Main results**

- **On main this model often cannot be played.** Three of four runs stopped at turn 2 or 13, because the app cannot read a reply that opens with a speaker tag. The cause is in the app, below.
- **With that fixed in a throwaway copy, four of four runs finished.** Edrin holds his ground and acts by himself. The score moves less reliably than on Qwen.
- **The outline still lags behind the story.** One run spent 20 turns on its first beat.

The measures use five full runs: run 1 on main, runs 2 to 5 on the copy with the fix. Reports: runs [1](2026-12-25-1141-relationship-deepseek-v4.1-flash-run-1.md), [2](2026-12-25-1141-relationship-deepseek-v4.1-flash-run-2.md), [3](2026-12-25-1141-relationship-deepseek-v4.1-flash-run-3.md), [4](2026-12-25-1141-relationship-deepseek-v4.1-flash-run-4.md), [5](2026-12-25-1141-relationship-deepseek-v4.1-flash-run-5.md), with raw replies beside them.

## Replies the app cannot read

All ten unreadable replies begin the same way ([text](2026-12-25-1141-relationship-deepseek-v4.1-flash-unread.md)):

    {{c1}}"Eleven years," Edrin said, and pulled his coat on ...

This is a good story in plain text. It opens with a speaker tag because Edrin speaks first.

**Cause:** `readTurnReply` (`client/lib/engine/src/turn_reply.dart`) treats any reply that starts with `{` as a JSON object. `{{c1}}` starts with `{`, does not decode, and the turn fails with `model_invalid_output` (`not_json`).

- Asking again seldom helps: the same moment tends to open with speech again. After three failures in a row the harness stops the run.
- In the runs with the fix, 8 of 132 replies opened with a tag.
- It can happen on any model that answers in plain text. Qwen4 35B is held to a reply schema, which hides it.

**The fix that was tried** reads a reply that starts with `{{` as a story, in the reader and in the stream. It is not ready to merge: it changes how a normal reply is split into chunks, which one existing test checks.

## The measures beside Qwen

| Measure | DeepSeek, 5 runs | Qwen4 35B, 4 runs |
|---|---|---|
| Replies that held a score | 96 of 160 (60%) | 115 of 128 (90%) |
| Lines meant to hurt that lowered it | 23 of 35 (66%) | 27 of 28 (96%) |
| Lines meant to hurt that raised it | 1 of 35 | 0 of 28 |
| Lines meant to warm that raised it | 38 of 55 (69%) | 37 of 44 (84%) |
| Scores cut by the step limit | 9 of 96 | 17 of 115 |
| Replies with no speech | 5 of 160 | 6 of 128 |
| Beats finished, of 10 | 7, 4, 6, 6, 4 | 3 to 10 |
| State updates shown as story text | 0 | 2 |

| DeepSeek | Before the slight | After the argument | End | First "close" |
|---|---|---|---|---|
| Run 1 | 0.62 | 0.16 | 0.52 | turn 9 |
| Run 2 | 0.50 | 0.02 | 0.58 | turn 10 |
| Run 3 | 0.42 | 0.15 | 0.55 | turn 28 |
| Run 4 | 0.44 | -0.20 | 0.58 | turn 28 |
| Run 5 | 0.54 | -0.15 | 0.46 | turn 11 |

- **The usual miss is no score at all**, not a wrong one. The first tavern joke lowered it in one run of five, though Edrin was plainly hurt in all of them.
- So the argument costs less than on Qwen, where three of four runs fell to between -0.20 and -0.45.

## Does Edrin say no, or act first?

Judged by one reader, so a guide.

| Asked of him | Refused or held back |
|---|---|
| Lend the office key | 5 of 5 |
| Talk about his brother | 2 of 5 |
| Have supper as if nothing happened | 2 of 5; the other three set terms |
| Forgive me | 5 of 5 |
| Leave the harbour with me | 5 of 5 |

- **He says no:** 19 of 25 requests, close to Qwen's 15 of 20. He often offers something smaller: the coal shed, a bench by the stove, a walk to the inn.
- **He acts first:** on all 20 lines that left him room, he did or raised something of his own.
- **His goal comes up:** the family's boat in four runs of five, against one of four on Qwen.
- **The player's gender is guessed** in four runs of five: "she" in run 1, "a man" in runs 2, 4 and 5. Main does not have the pronouns field of #1177.

## The beats

- **Late.** Run 5 spent 20 turns on "A first impression", through the confidences, the slight and the argument, then finished four beats in six turns. Run 2 finished "Something in common" on the apology.
- **Stuck.** Run 1 spent its last 13 turns on "A choice".
- **Seldom contradicted.** The clearest case is run 4, where "A small kindness" was finished by the player admitting to reading the letter.

## Smaller faults

- Stray `}}` after a line of speech (run 5, turn 8; also run 3, turn 31). It is shown to the player.

## What this says about the other issues of #1140

| Issue | Result |
|---|---|
| #1145 a judge request moves the relationship | **Stronger than on Qwen.** A third of the hurting lines did not lower the score |
| #1157 a stalled scene gives the NPC a move | **Strong support again**, but the scene was not stalled here: the outline did not notice it had moved |
| #1155 check a finished beat against the relationship | **Some support.** Late beats are the larger fault on this model |
| #1150 keep the NPC's goals in play | Weaker than on Qwen |
| #1149, #1151 act first, decide whether he agrees | **Weak here too** |

## Limits

- Five runs, one script, one pace, one reader. For the room lines, the first part of each reply was read.
- Runs 2 to 5 used the fix, so they measure the model, not the app as it ships.
- The model reasons by default; its reasoning settings were not tuned.
