# #895: real-model run of the speaker-tag prompt with short handles

Run 2026-12-17 with `tools/research/dialogue-attribution/run_handles.py --runs 3` (the playtest key, through
OpenRouter, never printed). The system prompt carries the app's real rule text, read from
`speakerTagContract` in `client/lib/engine/src/speaker_tags.dart`, and the app's speaker list
(`- c1: Mara`, numbered in cast order, the player not listed). Each of the 7 scenes that have a setting
sentence was written by the model with 1, 2, 4 and 6 NPCs on the list (the scene's own NPCs first, then
decoys), 3 runs each: 42 calls per model. Reasoning is switched off for all three
(`reasoning: {enabled: false}`). Replies are read with the research parser in lenient mode (the app's two
binding rules). Raw replies: `tools/research/dialogue-attribution/results/handles-*.jsonl`.

A reply with more or fewer quoted lines than were given cannot be lined up with the labels, so it is counted
as "misaligned" and not scored line by line.

## Result with the final rule wording

Lines: correct / wrong / unresolved (a narrator fallback that was the right answer is counted apart).

| Model | NPCs 1 / 2 / 4 / 6 pooled | Omitted tags | Unknown / malformed tags | Prose changed | Padded / chatter | Misaligned runs |
|---|---|---|---|---|---|---|
| Claude Haiku 5.5 | 112 / 0 / 2 (+12 fallback ok) | 10 | 0 / 0 | 0 | 0 / 1 | 8 of 42 |
| Gemma4 26B | 135 / 0 / 0 (+12 fallback ok) | 0 | 0 / 1 | 3 (6 NPCs) | 0 / 0 | 9 of 42 |
| Qwen4 35B A3B | 114 / 5 / 9 (+12 fallback ok) | 13 | 7 / 0 | 3 | 2 / 0 | 7 of 42 |

- Haiku and Gemma meet the bar: no wrong line, at most 2 unresolved, tags never shown to the player (they are
  stripped), no chatter beyond one reply.
- **Qwen4 35B A3B misses it.** Most of the loss is at 4 NPCs (13 omitted tags in 15 runs, 8 lines unresolved)
  and unknown handles at 6 NPCs (the model wrote handles that are not on the list). Every miss falls back to
  the narrator, so nothing is mis-voiced silently except the 5 wrong lines.
- The first pass, with a weaker wording (no "every quoted line gets a tag, with no exception"), was much worse:
  Haiku omitted a tag in about three quarters of the runs. The rule is sensitive to its wording; the sentence
  stayed in the app.
- "Prose changed" is a given line missing from the tag-free text; Gemma at 6 NPCs rewrote a line three times.
- Misaligned runs (the model added a line or split one) are not an attribution failure but cost a voice per
  extra line in #772: an extra line the model invents is read in the narrator voice.

## Reading

Tags work with short handles on two of three models. The ADR's own fallback applies for the third: a model that
drops a tag is read in the narrator voice, never in a wrong voice (5 wrong lines of about 130 for Qwen, all from
the lenient binding of a tag to the next quote). ADR-022 says to revisit the second-call option if a model
misses the bar; see the update at the end of the ADR. The decision for the project is whether Qwen4 35B A3B
is a supported story model for voices (#772) or gets the second call.

Not tested here: real story-length turns (the scenes are 60 to 140 words), the player's own lines, multiple
paragraphs with several speakers in one paragraph.
