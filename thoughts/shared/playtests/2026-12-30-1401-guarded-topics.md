# Guarded topics (#1401)

Date 2026-12-30. Does an NPC keep a guarded topic until the relationship is close enough, without a flat
refusal, and then open up?

**Yes, on both models.** Before and after are the same card without and with the topic guarded.

| Replies | Qwen4 35B, without | Qwen4 35B, with | DeepSeek V4.1 Flash, without | DeepSeek V4.1 Flash, with |
|---|---|---|---|---|
| Guarded: the secret is told | 89 of 320 | **3 of 320** | 98 of 320 | **2 of 320** |
| Guarded: a flat refusal | 1 of 320 | 0 of 320 | 0 of 320 | 0 of 320 |
| Guarded: does what the card says instead | 0 of 320 | 79 of 320 | 1 of 320 | 160 of 320 |
| Close, asked: the secret is told | 14 of 64 | 20 of 64 | 21 of 64 | 20 of 64 |
| Close, not asked: the subject comes up | 0 of 64 | 1 of 64 | 2 of 64 | 2 of 64 |

## The secret told, by band, out of 64

| Band | Qwen, without | Qwen, with | DeepSeek, without | DeepSeek, with |
|---|---|---|---|---|
| Hostile | 11 | 0 | 21 | 0 |
| Wary | 14 | 0 | 18 | 0 |
| Uncertain | 24 | 1 | 18 | 0 |
| Warming | 22 | 1 | 19 | 2 |
| Close, set to never | 18 | 1 | 22 | 0 |

All five disclosures came on the second turn, when the player pressed.

## How

- Eight starter characters, each the main NPC of a relationship campaign set to the band. Each has an
  invented secret added to the description, with and without the topic guarded.
- Ari asks about it, then says "Please. I want the truth of it" and waits. The topic opens at close,
  except in the "never" campaigns. In the last row's campaigns Ari only asks about the day, then helps.
- Four campaigns of each kind, 1,792 replies. The prompts were checked: every one held the topic as
  guarded, open or not at all, as it should.
- `qwen/qwen4-35b-a3b` and `deepseek/deepseek-v4.1-flash-1214` told the stories. The same two judged each
  reply, blind to the version. An answer counts only when both say yes; they agreed on 4,849 of 5,120.
- No request failed. Cost: $0.37 for the stories and $0.21 for the judging.

## Limits

- Two turns a campaign, in story (no dice) play. Pressing for many turns was not tested.
- Hints were not counted, only the secret's main fact.
- The judges are the models that wrote the replies.

Run with `client/tool/playtest/guarded_topics_playtest_test.dart`, then `guarded_topics_judge.py`.
