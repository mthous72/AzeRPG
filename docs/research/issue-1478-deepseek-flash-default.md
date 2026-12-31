# DeepSeek V4.1 Flash 1214 as the default model (#1478)

Measured on 2026-12-31 through OpenRouter on `deepseek/deepseek-v4.1-flash-1214`, reasoning off, outside
its higher-price hours. All of it, with the two Qwen4 35B runs below, cost $0.73 on the key's own meter. Reports:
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
too few to size the gap. The plan set no mark for recall, but it is why the "Recommended" tag no longer says
"reliable in long stories".

Not measured: reasoning switched on, the lorebook and card repair tools, Explicit mode beyond ten turns,
other releases of the model, and the app itself on a device. Each run was played once, by scripted or
simulated players.
