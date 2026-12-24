# Issue #814: who speaks each quoted line - research

Issue: https://github.com/mthous72/AzeRPG/issues/814 (research, feeds #772). Decision: [ADR-022](../../../docs/decisions/ADR-022-dialogue-speaker-attribution.md). Nothing was built in the app, no production prompt or storage changed.

Everything below is reproducible from `tools/research/dialogue-attribution/` (labeled set, matcher, harness, raw model replies, scorer). Raw replies carry no key.

## Order of work (labels first)

1. The 24 scenes were written and labeled in `scenes.txt` and `cast.json`.
2. Their SHA-256 and the time were recorded in `FROZEN.sha256` (2026-12-17 16:03:50Z). **No method existed at that point**: no matcher, no tag prompt, no labeling prompt. Every run carries the hash of the file it was scored against (`scenes_sha256` in the raw rows). The files are commit-ready; the orchestrator commits them.
3. Then the matcher, harness and prompts were written, and the model runs made.

Disclosed deviations from a clean blind test:

- The matcher had one bug fixed after I saw its first score on this set: an attribution in the *next paragraph* was being read as belonging to the quote above it (2 wrong lines). It now stops at the paragraph end. No name lists, verbs or scenes were tuned beyond that. Still, the matcher has seen this set once, so its zero-wrong result is optimistic.
- The "lenient parse" columns for tags and JSON (below) were designed after reading failed model outputs. They are post hoc and optimistic; the strict columns are the primary result.
- One author wrote the scenes, including the traps the issue names. They are a compact stress set, not a sample of real play.

## Method

**Scene set**: 24 scenes, 72 quoted lines, 0 to 6 distinct speakers per scene, narrator-fallback lines included (13 lines expect fallback: unseen voices, unnamed guard, ambiguous pronoun or cross-talk, a thought in quotes, a sign and a scare quote). Every acceptance-criteria case is present:

| Case | Scenes |
|---|---|
| Quoted speech with a following attribution | s01, s02, s06, s16, s17 |
| Repeated names (also vocatives) | s05, s22, s24 |
| Ambiguous pronouns | s04 (two women, "she"), s03 (clear single candidate, for contrast) |
| Nested quotes | s06 |
| Interrupted speech | s07 (same speaker), s08 (cut off by another speaker), s16/s17 (split lines) |
| No dialogue | s09 |
| Also | cross-talk s13; unnamed character s14; inner thought in quotes s10 and in italics s09; action markup and a bold quote s11; misleading nearby names s01, s12, s22; shared alias s19; title aliases s14, s18; non-speech quotes s20; curly quotes and a player line s21; non-alias description s23 |

Speakers per scene: 2, 4 and 6 are covered (s01 or s15; s16; s17 and s18 with six NPCs and a silent player). Buckets in the tables: 0-1, 2, 3-4 and 5-6 distinct speakers.

**Labels**: `<<id>>` before each opening quote is a campaign character id, or `narrator` when the speaker cannot be told from the text or the quote is not speech. Thoughts in quotes, a sign, an unseen voice and an unresolvable pronoun are labeled `narrator`: the policy is "prefer fallback to a guess", so a guess there is scored wrong. 8 lines are marked **debatable** (s04 1-2, s08 3-4, s10 1, s13 1-2, s15 3-4, s19 1); s15 3-4 and s08 3-4 are untagged alternation where a reasonable reader would assign the speaker, so a model that does is arguably right. Counts are given with and without them.

**Scoring** (per quoted line): *correct* = the right character id; *wrong* = a character id that is not the label (including a guess on a line labeled narrator); *unresolved* = narrator where a character was labeled; *fallback ok* = narrator where narrator was labeled (shown apart so it is not mistaken for accuracy). Segmentation of the quoted lines is the same reference extractor for every method (double quotes, curly or straight, nested single quotes kept inside), so what differs is who is named.

**Methods** (cast info is the same in all three: id, name, aliases):

1. **Speaker tags** written by the story model: `{{id}}` immediately before the opening quote mark; `{{?}}` when unknown. Two cells: *tagcopy* (the model gets the scene prose and returns it with tags: tests integrity and tagging on the labeled text; 24 scenes x 3 runs) and *taggen* (the model writes the prose from a setting and the scripted lines, tags included: 6 scenes with 2, 3, 3, 4 and 6 speakers x 3 runs; the speaker of each line is told to the model, so this tests tag format and prose behaviour, not knowing the speaker, which is what the writer inherently knows).
2. **Local matcher** (`attribution.py: match_lines`): attribution clause beside the quote only: `NAME verb` or `verb NAME` after the closing quote on the same paragraph, or `NAME verb ...` before the opening quote in the same sentence; speech verbs only ("thought" is not one); names are the character name, aliases, and capitalized name words of 3 or more letters; a name shared by two characters is refused; two different candidates or none give narrator. Pronouns, descriptions and earlier sentences are never used. Asterisks are masked with spaces so source ranges stay valid before markup removal. A **naive nearest-name** baseline (nearest cast name within 60 characters) is shown only to quantify the error the issue warns about.
3. **Second model call**: the app extracts the quotes, numbers them `[Q1]...` in the passage, and the model returns a JSON object of number to id. 23 scenes x 3 runs (the call is skipped when the passage has no quote). The app's stored prose is never sent back, so prose cannot be dropped or duplicated by construction.

**Models** (OpenRouter, current list fetched 2026-12-17): `anthropic/claude-haiku-5.5` (the id earlier playtests used); `google/gemma-4-26b-a4b-it` ("Gemma4 26B"; earlier notes used the 31B free variant, so this is the nearest listed variant to the 26B asked for); `qwen/qwen4-35b-a3b` (as in the 2026-12-17 playtest). 3 runs per cell, temperature 0.7 for tags (story setting), 0 for labeling, `reasoning: {effort: "minimal"}` as the app sends for story turns. Variants run when the default misbehaved: `noreasoning` (field omitted, Haiku), `max4x` (token limits x4) and `reasoningoff` (`reasoning: {enabled: false}`) for Gemma, see below. Parsing is **strict** (tag exactly before the quote, spaces and asterisks allowed; the whole reply must be the JSON object) and **lenient** (a tag earlier in the same paragraph binds to the next quote; the second half of a split speech with a comma and no full stop between inherits; the last JSON object in the reply is used).

## Results

### Per method, all lines (correct / wrong / unresolved, plus fallback ok)

Lines per local run: 72. Per model cell: 216 line-evaluations (72 x 3 runs); taggen 84 (28 lines x 3 runs).

| Method | Config | correct | wrong | unresolved | fallback ok |
|---|---|---|---|---|---|
| 2 local matcher | - | 43 | **0** | 16 | 13 of 72 |
| baseline: nearest name | - | 51 | **20** | 0 | 1 of 72 |
| 1 tags, tagcopy, strict | Haiku 5.5 | 145 | 3 | 32 | 36 |
| | Qwen4 35B | 145 | 5 | 30 | 36 |
| | Gemma4 26B (reasoning off) | 148 | 19 | 29 | 20 |
| 1 tags, taggen, strict | Haiku 5.5 | 80 | 0 | 1 | 3 of 84 |
| | Qwen4 35B | 74 | 0 | 7 | 3 |
| | Gemma4 26B (reasoning off) | 73 | 0 | 8 | 3 |
| 1 tags, taggen, lenient parse | Haiku / Qwen / Gemma | 81 / 78 / 79 | 0 / 0 / 0 | 0 / 3 / 2 | 3 |
| 3 second call, strict JSON | Haiku 5.5 | 154 | 5 | 20 | 37 |
| | Haiku 5.5, field omitted | 172 | 2 | 4 | 38 |
| | Qwen4 35B | 177 | 3 | 0 | 36 |
| | Gemma4 26B (reasoning off) | 171 | 22 | 3 | 20 |

Without the 8 debatable lines (the same configs): matcher 43 / 0 / 12; Haiku tagcopy 134 / 0 / 31; Qwen tagcopy 137 / 0 / 28; Gemma tagcopy 136 / 1 / 29; Haiku taggen 80 / 0 / 1; second call Haiku 142 / 3 / 20, Haiku (field omitted) 160 / 1 / 4, Qwen 165 / 0 / 0, Gemma 159 / 4 / 3. So nearly all of Gemma's 19 to 22 "wrong" lines are guesses on lines labeled narrator because the text does not say (s04, s10, s13): it breaks the fallback policy, but on the debatable labels.

What the wrong lines are, by method:

- Local matcher: none on this set. Its 16 unresolved are pronouns ("he said"), a description that is not an alias ("the old blacksmith"), a speaker named only in an earlier sentence, split lines after a full stop, and untagged alternation.
- Nearest name: 20 wrong. The issue's fixture goes wrong exactly as warned: "Too late." goes to Ren, and "I'll check the door" goes to Mara. Also every unnamed or ambiguous line near a cast name.
- Tags: every wrong line is on a debatable label. Haiku's 3 are the shared "Hale" of s19 (once per run); Qwen's 5 are s19 (3) and swapping the speakers of s15 3-4 in one run (2).
- Second call: Haiku (default) always mislabels s01: it labels "Stay here" narrator and "I'll check the door" Mara, in 3 of 3 default runs and 1 of 3 with the field omitted. That is the nearby-name error, from a model.

### By distinct speakers in the scene

Correct / wrong / unresolved (+ fallback ok). Only the configs the decision rests on; the full table is in `results/summary.md`.

| Config | 0-1 speakers | 2 | 3-4 | 5-6 |
|---|---|---|---|---|
| local matcher | 8/0/2 (+10) | 12/0/4 (+2) | 12/0/5 | 11/0/5 (+1) |
| Haiku tagcopy | 22/3/8 (+27) | 44/0/4 (+6) | 40/0/11 | 39/0/9 (+3) |
| Haiku taggen | 5/0/1 | 6/0/0 (+3) | 42/0/0 | 27/0/0 |
| Qwen tagcopy | 27/3/3 (+27) | 37/2/9 (+6) | 45/0/6 | 36/0/12 (+3) |
| Qwen taggen | 4/0/2 | 6/0/0 (+3) | 37/0/5 | 27/0/0 |
| Qwen second call | 30/3/0 (+27) | 48/0/0 (+6) | 51/0/0 | 48/0/0 (+3) |
| Haiku second call | 19/2/11 (+28) | 36/3/9 (+6) | 51/0/0 | 48/0/0 (+3) |

No drop with more speakers for the model methods; the misses sit in the 0-2 speaker scenes (ambiguity traps) and in split lines in the large scenes. This is confounded: the 4 and 6-speaker scenes give each line an explicit attribution. For the local matcher, unresolved rises with the speaker count (2 of 10 non-fallback lines at 0-1 speakers, 5 of 17 at 3-4 and at 5-6) because the larger scenes use titles, pronouns and lead-in sentences.

### Tag failures (omitted, malformed, unknown ids) and prose integrity

Counts over all tagged runs (tagcopy 72 runs and taggen 18 runs per model):

| Model | Cell | prose changed (runs) | words dropped / added | omitted tags | unknown or malformed ids | other |
|---|---|---|---|---|---|---|
| Haiku 5.5 | tagcopy | 12 of 72 | 16 / 200 | 27 | 0 | |
| | taggen | 0 | - | 1 (+2 extra quotes) | 0 | 0 lines dropped, 0 duplicated |
| Haiku, field omitted | tagcopy | 8 of 72 | 59 / 23 | 21 | 0 | |
| | taggen | 1 of 18 (a line dropped) | - | 6 | 0 | 1 call errored |
| Qwen4 35B | tagcopy | 6 of 72 | 17 / 50 | 29 | 12 (`{{/}}`) | |
| | taggen | 0 | - | 10 | 15 (`{{/teo}}`, `{{/ilse}}`, ...) | tag put at the paragraph start, away from the quote; 5 extra quotes |
| Gemma4 26B, reasoning off | tagcopy | 25 of 72 | 74 / 25 | 23 | 1 (`{{/mara}}`) | |
| | taggen | 0 | - | 6 | 3 (`{{id:mara}}`) | |

- **Omitted** tags are mostly the second half of a split line (`"If you think," Mara said, "that I will leave him here."`): the models tag a speech once, at its start. A "continues after a comma" rule recovers these (lenient columns).
- **Malformed**: Qwen writes closing-style `{{/teo}}`, Gemma `{{id:mara}}`. Neither is a valid id, so they fall back to narrator (unknown id = fallback, counted wrong 0) but they would **show on screen** unless the display strips every `{{...}}`. No run left an unclosed `{{` (0 malformed fragments after stripping).
- **Unknown ids** (an id not in the cast): none occurred with a well-formed tag; every unknown was a malformed form above.
- **Prose integrity, tagcopy**: when told to return the passage with only tags added, every model sometimes did not: Haiku appended chatter ("Wait, I need to correct that ...", the passage repeated, 200 added words over 12 runs) and dropped 3 words in s18 and s22; Qwen and Gemma dropped or added words (Gemma in 25 of 72 runs). By the issue's rule (drop or duplicate prose = reject) this **rejects "ask the model to re-emit the text with tags" as a method** (the second pass that re-writes the narration). It does not describe the chosen design, where the model writes the passage once with tags in it and the app only removes `{{...}}` tokens: stripping is lossless by construction, and the real-generation check (taggen) found 0 duplicated lines and 0 dropped lines in 54 runs (Haiku default, Qwen default, Gemma reasoning off; 18 each); Haiku with the reasoning field omitted dropped one line in one run. Haiku's chatter in tagcopy is a warning for the prompt issue: a "reply with the passage only" instruction can leak reasoning into the story text; the prompt issue must run a real-model check for it.
- Method 3 cannot drop or duplicate prose (the passage is not returned), but a reply can be unusable: strict JSON failed in 13 of 69 Haiku default runs (a second corrected object after "Wait, let me correct that"; 3 of 69 with the field omitted), 12 of 69 for Gemma at the default limit; the last-object parse recovers them but turned several into wrong lines on Haiku (13 wrong).

### Gemma and the reasoning field

With `reasoning: {effort: "minimal"}` (what the app sends) Gemma4 26B ran into the output limit: 29 of 72 tagcopy, 18 of 18 taggen and 11 of 69 label calls came back empty with `finish_reason: length`, even at 4x the limit (8, 16 and 4 empty), because it spends 1,500 or more reasoning tokens. With `reasoning: {enabled: false}` there were 0 empty calls, latency p50 0.5 to 1.6 s. The table above uses that variant for Gemma. This is an app finding independent of #814: the minimal setting is not honored by this model on this route.

### Cost, calls and latency

Total spend for all runs including variants and probes: about **$0.17** (reported `usage.cost`, all calls priced; 957 calls: 477 default, 3 x 159 variant runs, 3 probes); projection before the run was under $0.50.

| Cell | extra calls per turn | tokens in / out per call (default) | cost per call | latency p50 / max |
|---|---|---|---|---|
| Local matcher | 0 | - | $0 | 0.07 ms per scene (offline) |
| Tags (taggen) | 0 | an instruction of roughly 130 prompt tokens (estimate, not measured; fixed text, cacheable #532); a few tokens per quote on output | Haiku $0.0005, Qwen $0.0002, Gemma $0.00006 per story call (includes the whole passage) | no added latency: the tags arrive in the same reply |
| Second call, Haiku | +1 | 298 / 72 | $0.000065 | 0.5 s / 2.3 s |
| Second call, Qwen | +1 | 232 / 63 | $0.000033 | 0.4 s / 3.9 s |
| Second call, Gemma (reasoning off) | +1 | 220 / 26 | $0.000020 | 0.5 s / 2.7 s |

Per 1,000 turns a second call costs about 3 to 7 US cents at these prices, but those are tiny scenes; a real reply is longer (the labeling call sends the whole reply), and with minimal reasoning on and a reasoning model it can be far larger or time out (Gemma above). Latency is added **after** the reply is complete, so read-aloud would wait about 0.5 s typical and up to 4 s, or start in the narrator voice and re-voice later. Runs used 6 parallel workers, so tail latency is somewhat inflated.

### Privacy and cost of method 3

A second call sends the full reply text and the cast's names and aliases to a model provider on every turn, billed to the player's key. Sending it to the story provider adds no new recipient but doubles the requests (with their rate limits and the player's cost); sending it to a different or cheaper provider is a new recipient of private story content and would need the same per-provider confirmation as cloud voices (ADR-026 cloud text-to-speech). It needs an explicit decision by the player and by the project; this research does not make it. See ADR-022.

## Where labels were debatable

- s04 (ambiguous "she", Mara and Ilse), s13 (spoke at once), s19 ("Hale" is two characters) and s10 (a thought in quotes): labeled narrator because the *text* does not say. A model with knowledge the text lacks (the writer, or a model with more context) can be right to assign someone; the policy here prefers fallback, so a guess counts as wrong.
- s08 3-4 and s15 3-4: alternation without tags. Labeled by alternation.
- s05 line 3 and the other split lines: labeled as the same speaker continuing; the matcher leaves them unresolved by design.
- Quoted thoughts (s10) are labeled narrator: a design choice for #772 (thoughts read in the narrator voice), not a fact.

## Limits

- 24 scenes, 72 lines, one author, three runs per cell; no confidence intervals. Differences of a few lines (Haiku vs Qwen tags) are not evidence.
- Short synthetic scenes, not real story turns of 200 to 400 words with multiple paragraphs, markdown and engine text.
- Tags used readable ids (`mara`), not campaign UUIDs. Real ids are 32-hex UUIDs (`client/lib/engine/src/schema.dart`); a UUID in a tag is long and easy to mistype. The follow-up must test short per-turn handles mapped to UUIDs by the app.
- The player's own lines were scored like any other character (s21) and the matcher treated the player as a cast member; the first build leaves them out.
- Tags in taggen were told the speakers in advance (see Method).
- Gemma4 26B was tested with reasoning off; its default-route behaviour is an app issue noted above.

## Reproduce

```
cd tools/research/dialogue-attribution
python selftest.py                       # offline checks, no network
python score_results.py                  # scores results/raw-*.jsonl, offline
python run_models.py --dry               # network: counts calls only
python run_models.py [--models ...]      # network: needs ~/.azerpg-playtest-key (never printed)
```

None of it is run by `tools/check.ps1`; the gate stays offline.
