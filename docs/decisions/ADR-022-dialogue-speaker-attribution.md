# ADR-022: Speaker Tags Written by the Story Model Say Who Speaks Each Quoted Line

## Status

Accepted (2026-12-17). Issue [#814](https://github.com/mthous72/AzeRPG/issues/814), research
for [#772](https://github.com/mthous72/AzeRPG/issues/772) (separate read-aloud voices for the
narrator and each NPC). Evidence:
[the research write-up](../../thoughts/shared/research/2026-12-17-issue-814-dialogue-attribution.md).
Nothing is built by this ADR. The prompt and parser change is its own issue (draft below).

Built: the prompt layer, parser and stripping (#895, `client/lib/engine/src/speaker_tags.dart`) and the voices that use them (#772). The local matcher for turns without tags is not built; those turns read in the narrator voice. "Nothing is built by this ADR" above records the state when it was accepted.

## Context

#772 needs to know which cast member says each quoted line. Nothing in the app knows today:
`Spoken` in `client/lib/screens/widgets/play/message_list.dart` labels a whole passage
"Narrator" or "You" for a screen reader, and `speechText` / `speechChunks`
(`client/lib/services/speech/speech_text.dart`) cut the text without any speaker.

Three methods were compared on 24 labeled scenes (72 quoted lines, 0 to 6 speakers, labels frozen
before any method ran) and three models through OpenRouter: Claude Haiku 5.5, Gemma4 26B and
Qwen4 35B A3B. Headline results (correct / wrong / unresolved, narrator fallbacks that were the
right answer counted apart):

| Method | Result | Extra calls | Prose changed | Per turn |
|---|---|---|---|---|
| 1 Tags from the story model (taggen, 3 runs of 6 scenes) | Haiku 80 / 0 / 1, Qwen 74 / 0 / 7, Gemma 73 / 0 / 8 of 84 | 0 | none dropped or duplicated in 54 runs; tags are hidden | no added latency |
| 2 Local matcher | 43 / 0 / 16 (+13 right fallbacks) of 72 | 0 | no | 0.07 ms |
| 3 Second model call | Qwen 177 / 3 / 0, Haiku 154 / 5 / 20 (172 / 2 / 4 with the reasoning field omitted), Gemma 171 / 22 / 3, of 216 | +1 | no | +0.4 to 0.6 s typical, up to 4 s; about $0.00002 to $0.00007 per call |
| Nearest cast name (baseline) | 51 / 20 / 0 of 72 | 0 | no | |

The wrong lines are almost all on labels where the text does not say (an unseen voice, "she"
with two women, cross-talk, a shared alias, a thought in quotes); the policy is that a guess
there is an error. The scenes are a compact synthetic stress set, not real turns, and the
differences between the two best models are a few lines.

## Decision

**1. The story model writes a hidden speaker tag before each spoken line (method 1).**

- Format: `{{handle}}` immediately before the opening quote mark, for example
  `{{c2}}"Stay here," Mara said.`; `{{?}}` when the speaker is not in the cast, cannot be told, or
  the quote is not speech (a thought, a sign). The prompt lists the cast with each handle.
  The handle is a short per-turn label the app maps to the stable campaign character ID. It is not
  the UUID (a 32-hex id is long and easy to mistype); the research used readable ids and did not
  test handles, so the follow-up must.
- The player never sees a tag. The tag is stored with the narration (the user accepted hidden tags
  in the stored text on 2026-12-17). The app strips every `{{...}}` token (up to 40 characters,
  no braces or newline inside) from anything shown, copied, spoken, exported, announced to a
  screen reader or sent to a summary; stripping removes only the token, so it is lossless.
- The tags ride on the one reply the story model already writes. No second pass re-emits the text.

**2. Failure policy: narrator fallback, never a guess.** A line is read in a character's voice
only when it has a well-formed tag whose handle is in the cast. Everything else is the narrator:
`{{?}}`, an unknown or malformed handle (`{{/teo}}`, `{{id:mara}}` were seen), a line with no tag,
and a tag the parser cannot bind. Two deterministic parser rules, both measured on model output
and both post hoc, are allowed because they cannot guess a different person: a tag may sit before
`*` markup or spaces between it and the quote, and may bind to the next quote in the same
paragraph; the second half of a split line (a comma and no full stop between two quotes) inherits
the first half's speaker. They moved taggen from 74 / 0 / 7 to 78 / 0 / 3 (Qwen) and 80 / 0 / 1 to
81 / 0 / 0 (Haiku). A turn with no tag at all (turns stored before this change, or a model that
ignores the instruction) is read by the conservative local matcher (method 2: attribution clause
beside the quote, names and aliases only, nothing assigned when two candidates or none), which
made no wrong assignment on the set; where it is not built, such a turn is all narrator.
Method 2 is not mixed into turns that carry tags.

**3. A second model call (method 3) is not adopted.** It was the most accurate on labeled text
with Qwen (177 / 3 / 0) and with Haiku with the reasoning field omitted (172 / 2 / 4), but:
it adds a request, cost and 0.4 to 4 s to every turn; it sends the whole reply and the cast's
names to a provider again (the same provider as the story adds no new recipient but doubles the
requests; another provider is a new recipient and would need the per-provider confirmation that
ADR-026 (cloud text-to-speech) uses); it was less reliable than tags with Gemma (22 wrong) and
Haiku at the default setting (the nearby-name error on the issue's own fixture, and unusable JSON in
13 of 69 runs); and a model that guesses breaks the fallback policy. It is kept as the
fallback if the real-model check in the follow-up shows tags too unreliable on a model
the project supports. Adopting it then needs an explicit cost and privacy decision by the player
and the project; this ADR does not make it.

**4. Span format** (the contract #772 builds on). An attributed passage is a list of spans over
the **tag-free stored text**, in order, covering the whole text with no gap and no overlap:

```
Span { start, end,          // source range in the tag-free stored text, UTF-16 offsets, [start, end)
       speaker,             // a campaign character ID, or narrator; room for the player (below)
       kind }               // narration | dialogue
```

A dialogue span covers one quoted line with its quote marks. Narration spans are the text
between. `speaker` is a tagged union, `narrator | character(id) | player(id)`: the first
build never produces `player` and reads the player's own lines in the narrator voice, but the
type and the parser accept a tag whose handle is the player's, so adding the player's voice later
changes no stored text and no span code. IDs are the stable campaign character IDs (ADR-016
campaign copies), never names or handles, so a rename does not change attribution.

**5. Fit with #745's display markup.** Attribution happens on the tag-free **source text,
before** `roleplayPlainText`, `speechText` or `speechChunks` run. Those functions change offsets
(asterisks, headings, bullets and links are removed), so they must carry each span through: speech
text and chunks are built per span, and a chunk never crosses a span boundary, so one voice reads
one chunk. The order is: stored text, strip tags and record handle to quote, build spans, then
per span remove markup and cut sentences. The `*text*` convention (italic action or thought) and
`**bold**` are unchanged: a tag is outside them (`*Teo shrugs.* {{c3}}"Suit yourself."`), and
the parser accepts `*` or spaces between a tag and its quote. Text in asterisks that is not
quoted is narration. A `(directive)` from the player is not in the narration. `Spoken`
(whole-passage label for a screen reader) is unchanged.

## Migration impact

- No database migration for tags: they live inside the stored narration text. No schema bump,
  no change to the Python parity fixtures.
- Turns already stored carry no tags: all narrator (or the local matcher, if the follow-up builds it).
  Nothing is rewritten.
- Every reader of stored narration must strip tags or the player sees them: the transcript list and
  book view, copy, the Markdown export (`story_exporter.dart`), the screen-reader announcement,
  the story summary (#475) and recall/memory prompts, Undo and Regenerate (the text the model sees as
  history), the last-prompt view (#471), snapshots and branch copy. History sent back to the
  model may keep tags (they reinforce the format) at the cost of tokens; the follow-up decides and tests.
- #772's own migration (a voice per campaign character, saved with the campaign and in
  export/import) is separate and unaffected by this decision.
- The prompt gains roughly 130 tokens of fixed text (an estimate), in a protected layer, so it
  stays cacheable (#532). Output grows by a few tokens per quoted line.

## A separate prompt and parser issue is needed

Yes. Tags won, so the issue says the prompt and markup change is its own issue, and #772 depends
on it. Draft:

> **Title:** feat: hidden speaker tags in narration, with a parser that falls back to the narrator
> (#814, depends on ADR-022; blocks #772)
>
> **Outcome:** The story model marks who speaks each quoted line with a hidden tag. The app
> parses the tags into spans (source range, campaign character ID or narrator), never shows a
> tag, and reads anything it cannot attribute in the narrator voice.
>
> **Scope:** (1) a protected prompt layer in `ContextBuilder` (both play styles) listing the
> cast with short handles and the `{{handle}}` / `{{?}}` rule; (2) a parser in the engine or
> `client/lib/services/conversation/` that strips tags and returns spans per ADR-022, with the
> two measured rules (same-paragraph binding, split-line inheritance) and narrator fallback for
> unknown, malformed or missing tags; (3) strip tags in every reader of stored narration
> (display, copy, Markdown export, screen reader, summary, recall, last-prompt view); (4) the
> legacy-turn rule (no tag at all: local matcher or narrator); (5) the player handle accepted by
> the parser but not produced.
>
> **Excluded:** voices, voice assignment and storage (#772); the player's own voice; a second
> model call.
>
> **Acceptance:** a tag never shows on screen, in copied text, in the screen-reader text or in
> the Markdown export; stripping tags never drops or duplicates a visible character (property
> test); unknown, malformed, missing and `?` tags give narrator; the issue's fixture gives
> narrator, Mara, narrator, Ren, narrator-fallback in order; a real-model run of this harness
> (`tools/research/dialogue-attribution/`, adapt the prompts to the real handles) over Haiku 5.5,
> Gemma4 26B and Qwen4 35B A3B with short handles and with 1, 2, 4 and 6 NPCs reports omitted,
> malformed and unknown tags, wrong lines, and that the prose was not changed or padded (Haiku
> wrote "Wait, I need to correct that" into the output when asked to re-emit text); if a model
> misses the bar, record it and revisit ADR-022 (second call).
>
> **Notes:** Qwen wrote `{{/teo}}` and put the tag at the paragraph start; Gemma wrote
> `{{id:mara}}`; the models tag a split line once at its start. Gemma4 26B ignores
> `reasoning: {effort: "minimal"}` and runs out of tokens on this route; with
> `reasoning: {enabled: false}` it is fine.

## Voice-count policy (downstream note for #772, not decided by this method choice)

The user chose, on 2026-12-17: **one voice per NPC, always.** The cast is one player and up to six
NPCs plus the narrator (`maxCampaignNpcs`); attribution is not capped at 3 or 4 voices. The
automatic pick spreads voices as far apart as the available ones allow and each NPC has an override;
voices repeat when there are fewer than speakers; and the app shows a visible warning when the
device has fewer voices than the cast, pointing to cloud voices (#770, shipped). The attribution
numbers show no drop with more speakers (0 to 6 in a scene), but the large scenes give each line an
explicit attribution.

Built in #772: `assignVoices` (`client/lib/services/speech/voice_assignment.dart`) spreads voices and
repeats when there are too few, `voiceWarning` gives the warning, and the overrides are kept on the
campaign row as `read_aloud_voices` (bundle format 13).

## Rejected

- Asking the model to re-emit the narration with tags added (the "tagcopy" cell). It changed
  the prose in 6 to 25 of 72 runs per model, and Haiku appended chatter. The chosen design writes
  tags once, in the reply, and only strips tokens.
- Nearest cast name: 20 wrong lines of 72, including the issue's fixture.
- A second model call by default: see Decision 3.
- Using the campaign character UUID as the tag: long and easy to mistype; a short handle mapped
  by the app is safer. Not tested yet.

## Consequences

- #772 can depend on a span list and on narrator fallback; with one voice or no tags everything
  reads in one voice with no error.
- The stored text carries markup the player must never see. A reader that forgets to strip it
  shows `{{c2}}`; the follow-up's tests must cover every reader.
- Models differ: Haiku 5.5 needs a check for chatter in the output, Qwen4 35B for malformed handles
  and tags away from the quote, Gemma4 26B for the reasoning limit. Tags may be dropped by a model
  that ignores the instruction; that turn is narrator.
- The evidence is small. If the real-model check disagrees with it, this ADR is revisited, not
  patched.
- Still to do by the follow-up: test short handles, real story-length turns, multiple paragraphs
  and the player's line.

## Update (#895, 2026-12-17): the real-model run

The follow-up built the prompt layer, the parser and the readers' stripping, and ran the harness with
the app's rule text, short handles (`c1`, `c2`, ...) and 1, 2, 4 and 6 NPCs on the speaker list. Full numbers:
[the run's write-up](../../thoughts/shared/research/2026-12-17-issue-895-real-model-run.md).

- Claude Haiku 5.5: 0 wrong lines, 2 unresolved of 114. Gemma4 26B: 0 wrong, 0 unresolved of 135.
  Both meet the bar. Qwen4 35B A3B: 5 wrong and 9 unresolved of 128, with 13 omitted tags (mostly at
  4 NPCs) and 7 handles not on the list. It misses the bar.
- The decision stands: tags stay the default, a missing or unknown tag is the narrator. The second call
  (Decision 3) is **not adopted** by this update; whether Qwen4 35B A3B is a supported voice model, or gets
  a second call, is for the project to decide (an explicit cost and privacy decision, see Decision 3).
- The rule's wording matters: without "every quoted line gets a tag, with no exception", Haiku left tags out in
  most runs. Changing `speakerTagContract` needs a rerun of `run_handles.py`.
- Turns stored before tags are all narrator: the conservative local matcher (Decision 2) is **not built** in
  #895. A turn without a tag reads in the narrator voice.
- History sent back to the story model keeps its tags (they reinforce the format); only the summary,
  check-decision and journal prompts, and everything shown, copied, spoken or exported, are stripped.

## Update (#1175, #1176, #1184, 2026-12-25): mending a line's tags

Stripping no longer removes only the token. Around a line that a tag opened, the app also mends what Qwen4 35B and
DeepSeek V4.1 Flash got wrong in the #1141 playtest, the same way for the text shown and for the voices:

- A tag where the closing quote mark belongs, after punctuation, becomes that mark: `{{c1}}"Fine.{{c1}} He left.`
  A tag right before the closing mark opens nothing, so it no longer makes the next line ambiguous.
- `{{c1}"` with one closing brace missing is read as the tag, for `c` handles, `p` and `?`.
- `}}` right after the closing mark is hidden.

The stored text is unchanged, so turns saved before this are mended too when they are shown.

## Update (#1406, 2026-12-29): a tag in place of a name

Qwen4 35B sometimes writes the tag where the speaker's name belongs: `{{c2}}"A month," {{c2}} said`.
With the tag hidden, the player read `"A month,"  said`. It happened in 12 of 256 Qwen replies and none
of 256 from DeepSeek V4.1 Flash in the playtest of #1403.

`nameTaggedSubjects` (`client/lib/engine/src/speaker_tag_names.dart`) puts the name back as the reply
streams, and the save does the same, so every reader of the turn has it. The name goes in after the
tag and the tag stays, so who speaks each line is unchanged. It leans to leaving the text alone: only a
tag of an NPC in the cast, outside speech, where a subject is wanted, straight before `'s` or a verb on
a short list. The first name is used once the story has used it alone, else the whole name.

A verb that is not on the list is still left without its name, and replies saved before this are not
mended.
