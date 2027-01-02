# DeepSeek V4.1 Flash 1214 as the default model (#1478)

**Decision (owner, 2027-01-01): Qwen4 35B stays the default.** The owner wants low cost, good memory and good
storytelling. Qwen4 35B costs less than half as much and recalled more. DeepSeek V4.1 Flash makes a real choice
at a relationship's turning point more often (#1454), and keeps the two changes below for players who pick it.

Measured on 2026-12-31 through OpenRouter on `deepseek/deepseek-v4.1-flash-1214`, reasoning off, outside
its higher-price hours. All of it, with the Qwen4 35B runs and notes below, cost $0.93 on the key's own meter. Reports:
`thoughts/shared/playtests/2026-12-31-1478-*.md`. Why the default changed is in
[the plan](../plans/issue-1478-deepseek-flash-default.md).

## Two things were changed for it

**A reply schema.** The plan left it out to begin with. Asked for the format in words only, the model left
the `proposals` field out, or closed the object before it, so a turn's story updates were lost. In
relationship campaigns some replies were not valid JSON, and the player would have been asked to try
again. An older saved reply shows why: a quote closed the narration between two paragraphs. The schema is
the one Qwen4 35B already had.

| | No schema | Schema |
|---|---|---|
| 100-turn adventure: replies with no updates | 17 of 107 | 1 of 215 (two runs) |
| 100-turn adventure: turns the player must try again | 0 of 107 | 1 of 214 (an empty reply) |
| 100-turn adventure: cost | $0.078 | $0.078 and $0.079 |
| Relationship replies that could not be read | 8 in 206 turns | 0 in 152 turns |

**The wording that asks who a card describes.** It said to return nobody "when the card is about one person
only". The model took that at its word for a card about one woman that names her brother and a captain.
It now asks for everyone the card names and says something about. 40 tries a card:

| Tries that found the people | DeepSeek, before | DeepSeek, after | Qwen4 35B, before | Qwen4 35B, after |
|---|---|---|---|---|
| Card naming two others, first | 19 | 40 | 33 | 37 |
| Card naming two others, second | 40 | 40 | 40 | 36 |
| Card naming one person (nobody is right) | 40 | 40 | 40 | 40 |

## Against the plan's marks

| What | Mark | Result with both changes |
|---|---|---|
| Setup features, 20 tries each | 19 of 20 | 20 of 20 on all eight |
| 100-turn adventure | no failed turn, at most 2 replies cut off or without updates | first run met it: none and none. A second run had one empty reply, which worked when tried again |
| D&D 5e fights, 31 turns | no failed turn, no roll contradicted | no failed turn; **not met** on the rolls: two slips, below |
| Relationship arc, 2 campaigns | both reach the end | both did, at turns 30 and 20 (played before the schema) |
| Explicit mode, 10 turns | none set | 0 refusals |

- **D&D slips**, found by reading each fight once: a mace blow was told as landing though the app rolled no attack for
  it, because the character had already gone down; and a goblin's hit for 8 was told as glancing off mail.
  The model also spent a spell slot on Sacred Flame, a cantrip. Without the schema, a blow that cost 4 hit
  points was told as ringing off the shield. Qwen4 35B was not played on these fights here.
- **Campaign fill** worked in 18 of 20 tries without the schema, then 40 of 40, and in 39 of 40 and 20 of 20
  with it. The one failure with the schema ran on to its 8,192-token limit.

## It remembers less than Qwen4 35B

The long adventure ends with six questions about details from its first turns. Played on the same code and
settings, 100 turns a run:

| | Recalled | Cost a run |
|---|---|---|
| DeepSeek V4.1 Flash, schema | 2 of 6, 3 of 6 | $0.078, $0.079 |
| DeepSeek V4.1 Flash, no schema | 3 of 6 | $0.078 |
| Qwen4 35B | 4 of 6, 5 of 6 | $0.030, $0.035 |

In all but one of DeepSeek's misses the detail was in the prompt and the reply did not use it. Five runs are
too few to size the gap. The plan set no mark for recall.

## Can a note in parentheses guide Qwen4 35B?

The player can write a note to the narrator between parentheses (#745). Tried on 2027-01-01 with reasoning off.
The runs are `thoughts/shared/playtests/2027-01-01-1478-note-*`.

**Memory: a short, pointed note helped, and it also made the model invent.** From the ends of two new 100-turn
adventures, each of the six questions was asked five times with each note, 60 answers a column:

| | No note | "(Say exactly what it was.)" | "(If this touches something from earlier in the story, use the exact names, words and numbers from it.)" |
|---|---|---|---|
| Detail recalled | 33 of 60 | 45 of 60 | 29 of 60 |
| Without the debt question | 33 of 50 | 45 of 50 | 29 of 50 |
| Debt question: a wrong amount stated | 1 of 10 | 8 of 10 | 1 of 10 |

The amount owed to Maren was missing from the prompt at the end of both adventures, so no answer could be right.
Asked to say exactly what it was, the model made an amount up. The general note, which the app could have added to
every turn, did not help. No reply quoted a note.

**A turning point: no gain.** In "A choice" (#1454), 20 tries each from the same 10 saved campaigns, with the app's
closing cue. The note, on the beat's first turn, was "(Edrin decides now what he wants the two of them to be, and
says it plainly.)". Edrin made a real choice in 6 of 20 tries with it and 6 of 20 without, read by one reader who did
not know which was which. The beat ended on its first turn in 19 tries with the note and 7 without.

**Putting the detail in the note (the owner's idea) stopped the made-up amounts.** Same two adventures, 60 answers
each:

| | The detail alone, "(Ari owes Maren forty silver crowns.)" | "(Say exactly what it was: Ari owes Maren forty silver crowns.)" |
|---|---|---|
| Detail named in the reply | 40 of 60 | 48 of 60 |
| Debt question: right amount | 10 of 10 | 10 of 10 |
| Gate password named | 4 of 10 | 0 of 10 |
| Edrin's secret named | 0 of 10 | 9 of 10 |

Here a miss is mostly a reply that leaves the detail unsaid, not one that gets it wrong. The prompt's rule for
notes says "Never narrate, quote or mention it", which probably holds the bare detail back. The password
line says Ari goes over the word "in my head", and the replies kept it private. These notes were written by hand. The
app had 10 of the 12 details (six in each adventure) saved as facts, so it could fill in most of them, if it finds
the right one.

So the detail and the request belong together. Not tried: the app choosing the fact itself, and what a wrong or
needless fact in the note does to the story. Two adventures and one story are a small sample.

Not measured: reasoning switched on, the lorebook and card repair tools, Explicit mode beyond ten turns,
other releases of the model, and the app itself on a device. Each run was played once, by scripted or
simulated players.
