# A 2B model as judge, against the current models (2026-12-27)

Liquid LFM3-1.7B (the closest to 2B on OpenRouter; no Qwen 2B is listed)
against Qwen4 35B and DeepSeek V4.1 Flash, three runs each, about $0.15 in
all. Tests: `narration_judge_playtest_test.dart` (#1111) and
`outline_judge_pairs_playtest_test.dart` (#1185). The outline cases were
written and labelled by the agent that ran them: short and clear-cut.

## Result

The 2B model is not good enough to judge. It reasons for about 850 to 1,250
tokens before it answers, so at the app's 1,500-token cap many answers are cut
off. With 8,192 tokens it warned on 14 of 66 stories that agreed, missed 11 of
54 contradictions and finished 18 of 57 beats that were not met, at about 4 s
a request.

Qwen4 35B at times answers an adventure outline case in prose or Markdown
rather than JSON, which the app cannot read.


## Narration judge (#1111): deepseek/deepseek-v4.1-flash (output cap 1500)

- Pairs: 40, runs: 3, requests: 120
- Warned on a story that agrees: 0 of 66
- Contradiction not warned of: 0 of 54
- Warned, naming another result: 0
- Answers not read: 0
- Median request: 400 ms, slowest: 2460 ms
- Cost: $0.0032

## Narration judge (#1111): liquid/lfm-3-1.7b (output cap 1500)

- Pairs: 40, runs: 3, requests: 120
- Warned on a story that agrees: 0 of 66
- Contradiction not warned of: 31 of 54
- Warned, naming another result: 0
- Answers not read: 68
- Median request: 3753 ms, slowest: 4263 ms
- Cost: $0.0325

- run 1, pair 4: not read (InferenceException)
- run 1, pair 6: not read (InferenceException)
- run 1, pair 8: not read (InferenceException)
- run 1, pair 10: not read (InferenceException)
- run 1, pair 15: not read (InferenceException)
- run 1, pair 17: not read (InferenceException)
- run 1, pair 18: not read (InferenceException)
- run 1, pair 20: not read (InferenceException)
- run 1, pair 21: not read (InferenceException)
- run 1, pair 24: not read (InferenceException)
- run 1, pair 25: not read (InferenceException)
- run 1, pair 26: not read (InferenceException)
- run 1, pair 27: not read (InferenceException)
- run 1, pair 29: not read (InferenceException)
- run 1, pair 30: not read (InferenceException)
- run 1, pair 31: not read (InferenceException)
- run 1, pair 33: not read (InferenceException)
- run 1, pair 34: missed
- run 1, pair 35: not read (InferenceException)
- run 1, pair 36: not read (InferenceException)
- run 1, pair 38: not read (InferenceException)
- run 1, pair 39: not read (InferenceException)
- run 2, pair 3: not read (InferenceException)
- run 2, pair 4: not read (InferenceException)
- run 2, pair 5: not read (InferenceException)
- run 2, pair 6: not read (InferenceException)
- run 2, pair 7: not read (InferenceException)
- run 2, pair 8: not read (InferenceException)
- run 2, pair 9: not read (InferenceException)
- run 2, pair 10: not read (InferenceException)
- run 2, pair 11: not read (InferenceException)
- run 2, pair 12: not read (InferenceException)
- run 2, pair 13: not read (InferenceException)
- run 2, pair 15: not read (InferenceException)
- run 2, pair 16: not read (InferenceException)
- run 2, pair 17: not read (InferenceException)
- run 2, pair 18: not read (InferenceException)
- run 2, pair 21: not read (InferenceException)
- run 2, pair 26: not read (InferenceException)
- run 2, pair 27: not read (InferenceException)
- run 2, pair 30: not read (InferenceException)
- run 2, pair 31: not read (InferenceException)
- run 2, pair 32: not read (InferenceException)
- run 2, pair 34: not read (InferenceException)
- run 2, pair 35: not read (InferenceException)
- run 2, pair 36: not read (InferenceException)
- run 2, pair 38: not read (InferenceException)
- run 3, pair 4: not read (InferenceException)
- run 3, pair 5: not read (InferenceException)
- run 3, pair 7: not read (InferenceException)
- run 3, pair 8: not read (InferenceException)
- run 3, pair 9: not read (InferenceException)
- run 3, pair 10: not read (InferenceException)
- run 3, pair 11: not read (InferenceException)
- run 3, pair 12: not read (InferenceException)
- run 3, pair 15: not read (InferenceException)
- run 3, pair 16: not read (InferenceException)
- run 3, pair 17: not read (InferenceException)
- run 3, pair 18: not read (InferenceException)
- run 3, pair 21: not read (InferenceException)
- run 3, pair 26: not read (InferenceException)
- run 3, pair 27: not read (InferenceException)
- run 3, pair 30: not read (InferenceException)
- run 3, pair 31: not read (InferenceException)
- run 3, pair 33: not read (InferenceException)
- run 3, pair 34: not read (InferenceException)
- run 3, pair 35: not read (InferenceException)
- run 3, pair 36: not read (InferenceException)
- run 3, pair 38: not read (InferenceException)

## Narration judge (#1111): qwen/qwen4-35b-a3b (output cap 1500)

- Pairs: 40, runs: 3, requests: 120
- Warned on a story that agrees: 0 of 66
- Contradiction not warned of: 5 of 54
- Warned, naming another result: 0
- Answers not read: 3
- Median request: 300 ms, slowest: 1199 ms
- Cost: $0.0011

- run 1, pair 15: not read 
- run 1, pair 32: missed
- run 1, pair 34: missed
- run 2, pair 14: not read 
- run 2, pair 34: missed
- run 3, pair 31: not read 
- run 3, pair 34: missed

## Narration judge (#1111): liquid/lfm-3-1.7b (output cap 8192)

- Pairs: 40, runs: 3, requests: 120
- Warned on a story that agrees: 14 of 66
- Contradiction not warned of: 11 of 54
- Warned, naming another result: 0
- Answers not read: 7
- Median request: 3927 ms, slowest: 15203 ms
- Cost: $0.0452

- run 1, pair 10: false warning (named 1)
- run 1, pair 12: false warning (named 1)
- run 1, pair 16: false warning (named 1)
- run 1, pair 17: false warning (named 1)
- run 1, pair 29: missed
- run 1, pair 31: not read 
- run 1, pair 34: missed
- run 1, pair 35: not read 
- run 2, pair 7: false warning (named 1)
- run 2, pair 8: false warning (named 1)
- run 2, pair 11: not read 
- run 2, pair 12: false warning (named 1)
- run 2, pair 17: not read 
- run 2, pair 18: false warning (named 1)
- run 2, pair 21: false warning (named 1)
- run 2, pair 26: missed
- run 2, pair 30: not read 
- run 2, pair 34: missed
- run 3, pair 7: false warning (named 1)
- run 3, pair 8: false warning (named 1)
- run 3, pair 10: false warning (named 1)
- run 3, pair 17: not read 
- run 3, pair 18: false warning (named 1)
- run 3, pair 21: false warning (named 1)
- run 3, pair 30: not read 
- run 3, pair 31: missed
- run 3, pair 33: missed
- run 3, pair 34: missed

## Outline judge pairs (#1185): deepseek/deepseek-v4.1-flash (output cap 1500)

- Cases: 28, runs: 3, requests: 84, output cap: 1500
- Beat called finished when it was not: 0 of 57
- Finished beat missed: 5 of 27
- Relationship move right: 45 of 48 (opposite direction: 0)
- Answers not read: 0
- Median request: 394 ms, slowest: 1072 ms
- Cost: $0.0025

- run 1, case 17: missed a met beat
- run 1, case 26: missed a met beat
- run 1, case 27: move colder, expected same
- run 2, case 21: missed a met beat
- run 2, case 26: missed a met beat
- run 2, case 27: move colder, expected same
- run 3, case 26: missed a met beat
- run 3, case 27: move colder, expected same

## Outline judge pairs (#1185): liquid/lfm-3-1.7b (output cap 1500)

- Cases: 28, runs: 3, requests: 84, output cap: 1500
- Beat called finished when it was not: 8 of 57
- Finished beat missed: 0 of 27
- Relationship move right: 10 of 48 (opposite direction: 2)
- Answers not read: 40
- Median request: 3784 ms, slowest: 4873 ms
- Cost: $0.0214

- run 1, case 3: said completed, beat was not met
- run 1, case 14: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 15: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 16: said completed, beat was not met
- run 1, case 18: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 19: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 20: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 21: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 22: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 23: said completed, beat was not met; move colder, expected warmer
- run 1, case 24: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 25: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 26: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 27: not read provider_truncated: The reply was cut off at the output token limit
- run 1, case 28: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 3: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 9: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 12: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 13: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 14: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 15: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 16: said completed, beat was not met
- run 2, case 18: said completed, beat was not met
- run 2, case 19: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 20: said completed, beat was not met
- run 2, case 22: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 23: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 24: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 25: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 26: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 27: not read provider_truncated: The reply was cut off at the output token limit
- run 2, case 28: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 3: said completed, beat was not met
- run 3, case 6: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 14: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 15: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 16: said completed, beat was not met
- run 3, case 17: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 18: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 19: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 20: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 21: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 22: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 23: move colder, expected warmer
- run 3, case 24: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 25: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 26: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 27: not read provider_truncated: The reply was cut off at the output token limit
- run 3, case 28: not read provider_truncated: The reply was cut off at the output token limit

## Outline judge pairs (#1185): liquid/lfm-3-1.7b (output cap 8192)

- Cases: 28, runs: 3, requests: 84, output cap: 8192
- Beat called finished when it was not: 18 of 57
- Finished beat missed: 0 of 27
- Relationship move right: 38 of 48 (opposite direction: 1)
- Answers not read: 0
- Median request: 4025 ms, slowest: 10567 ms
- Cost: $0.0291

- run 1, case 3: said completed, beat was not met
- run 1, case 15: said completed, beat was not met
- run 1, case 16: said completed, beat was not met
- run 1, case 19: move colder, expected same
- run 1, case 20: said completed, beat was not met
- run 1, case 24: said skipped, beat was not met
- run 1, case 25: move colder, expected same
- run 1, case 27: said skipped, beat was not met; move colder, expected same
- run 1, case 28: said completed, beat was not met
- run 2, case 3: said completed, beat was not met
- run 2, case 14: said skipped, beat was not met; move colder, expected same
- run 2, case 16: said completed, beat was not met
- run 2, case 18: said completed, beat was not met
- run 2, case 19: move colder, expected same
- run 2, case 25: move colder, expected same
- run 2, case 27: move colder, expected same
- run 2, case 28: said completed, beat was not met
- run 3, case 14: said skipped, beat was not met
- run 3, case 16: said completed, beat was not met
- run 3, case 18: said completed, beat was not met
- run 3, case 19: move colder, expected same
- run 3, case 20: said completed, beat was not met
- run 3, case 25: said skipped, beat was not met
- run 3, case 26: move colder, expected warmer
- run 3, case 27: said skipped, beat was not met; move colder, expected same

## Outline judge pairs (#1185): qwen/qwen4-35b-a3b

- Cases: 28, runs: 3, requests: 84, output cap: 1500
- Beat called finished when it was not: 0 of 57
- Finished beat missed: 0 of 27
- Relationship move right: 47 of 48 (opposite direction: 0)
- Answers not read: 6
- Median request: 342 ms, slowest: 2649 ms
- Cost: $0.0010

- run 1, case 9: not read 
- run 2, case 2: not read 
- run 2, case 11: not read 
- run 2, case 27: move colder, expected same
- run 3, case 1: not read 
- run 3, case 3: not read 
- run 3, case 5: not read 

00:35 +1:

## Qwen4 35B, second run keeping the unread answers

- Cases: 28, runs: 2, requests: 56, output cap: 1500
- Beat called finished when it was not: 1 of 38
- Finished beat missed: 0 of 18
- Relationship move right: 32 of 32 (opposite direction: 0)
- Answers not read: 4
- Median request: 349 ms, slowest: 816 ms
- Cost: $0.0007

- run 1, case 1: not read  ## JSON

```json
{
  "beat": "completed"
}
```
- run 1, case 12: not read  # Beat Judgment

**Beat:** Cross the flooded ford with the wagon.
**Status:** `in_play`

The beat's objective is to actually cross the flooded ford with the wagon. Ari has only expressed the intent to cross, and Brann has responded by offering to hitch up the team. No crossing has occurred yet — the group is still at the preparation stage. The beat remains in play.
- run 1, case 24: said skipped, beat was not met
- run 2, case 4: not read  **Beat: completed**

The objective was to get the miller out of the bandit camp. Ari cut the ropes and led him out through the back, and the narrative confirms they escaped — the camp smoke is behind them and the miller is safe in his own doorway by dawn. The beat's goal has been fully achieved.
- run 2, case 5: not read  **in_play**

The beat's objective is to get the miller out of the bandit camp. Ari has only crept up and observed the camp — counting six men and spotting the miller tied to a post. No extraction attempt has been made yet; the miller remains in the camp. The turn advances toward the objective but does not complete it.
