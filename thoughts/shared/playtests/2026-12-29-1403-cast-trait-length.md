# The end of a supporting NPC's personality (#1403)

Date 2026-12-29. Does a supporting NPC show what their card says past the first 120 characters of the
personality, once the prompt gives 240?

**Yes, on both models, and it is rarely forced in where it does not fit.**

| Replies that show the trait | Cut at 120 | Up to 240 |
|---|---|---|
| Qwen4 35B, line that invites it | 7 of 64 | **39 of 64** |
| DeepSeek V4.1 Flash, line that invites it | 10 of 64 | **36 of 64** |
| Qwen4 35B, a line about the weather | 0 of 64 | 3 of 64 |
| DeepSeek V4.1 Flash, a line about the weather | 0 of 64 | 1 of 64 |

## By trait, invited line, out of 8

| Trait past the cut | Qwen, 120 | Qwen, 240 | DeepSeek, 120 | DeepSeek, 240 |
|---|---|---|---|---|
| Hesper: a great interest in cake | 0 | 5 | 0 | 3 |
| Ilvaris: "I kept your chair" | 0 | 7 | 2 | 7 |
| Tavita: remembers a childhood dog | 0 | 1 | 0 | 0 |
| Ottilie: fixes your collar | 0 | 7 | 0 | 8 |
| Sable: cannot leave a stray cat alone | 2 | 8 | 3 | 8 |
| Linh: cannot pass a crooked picture | 4 | 8 | 5 | 7 |
| Brunna: goes quiet when someone is late | 1 | 3 | 0 | 1 |
| Pip: leaves apologetic notes | 0 | 0 | 0 | 2 |

Things to do show most. Brunna's, Pip's and Tavita's mostly do not, even when sent.

## How

- Eight starter characters, each a cast member named by the active scene of an accepted outline.
- One turn a campaign, eight runs, 512 replies. The old prompt was made by cutting the personality at
  120 first. The prompts sent were recorded, and every one held the text its version should.
- `qwen/qwen4-35b-a3b` and `deepseek/deepseek-v4.1-flash-1214` told the stories. The same two judged each
  reply, blind to the version. A trait counts only when both say so; they agreed on 494 of 512.
- No request failed. The median reply was 683 to 694 characters before and 700 to 716 after.
- Cost: $0.09 for the stories and $0.02 for the judging.

## Limits

- The lines were written to invite the traits, so ordinary play will show them less often.
- First turns only, in story (no dice) play. Repetition over a long campaign was not tested.
- The judges are the models that wrote the replies.
- It does nothing in a campaign with no accepted outline, or for an NPC its active scene and beat do not
  name: their personality and goals are not sent at all.

Run with `client/tool/playtest/cast_trait_length_playtest_test.dart`, then `cast_trait_length_judge.py`.
