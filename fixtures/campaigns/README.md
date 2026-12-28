# Campaign fixtures

Scripted campaigns that measure what a turn's prompt holds. They are not parity fixtures: the frozen engine cases are in `fixtures/engine` (see its README), and nothing here is compared with the retired backend.

## The long campaign

`long-campaign/` is a narrative adventure with an opening and 40 played turns (#471). It is the yardstick for epic #476, "send the model what matters in long campaigns": each PR in the epic shows its effect on the long campaign's next prompt as a diff.

A test, `client/test/long_campaign_test.dart`, replays the script through the engine's own save path (`DeviceTurnEngine.save`) with a fixed clock and fixed IDs, so the same script always gives the same campaign. It then builds the prompt for turn 41 without calling a model, and compares it with the committed baseline:

- which early facts, places, NPCs and events (the probes) are in the prompt, and in which message and layer;
- the approximate tokens of each layer, each message and the whole prompt (characters / 4, as the play screen's Last prompt view shows them);
- the exact prompt text.

Two checks always run as well: the prompt is the same on every replay, and a hidden item never reaches a `user` message.

The replay fails, naming the turn, if the engine refuses any proposal in the script. A change to the script that the engine silently drops cannot pass.

### Files

| File | Written by | Holds |
|------|------------|-------|
| `script.json` | hand | The characters, the campaign row, the opening and 40 turns (player input and the model's reply), the next action, the probes, the recall questions and the scripted story summary replies |
| `baseline.json` | the test | Where each probe is in the next prompt, the tokens per layer, per message and in total, each recall question's result, the pinned facts and hidden lore sent and the story summary requests |
| `next-prompt.txt` | the test | The exact next prompt, as `TurnPrompt.text` renders it |
| `long-campaign.azerpg.json` | the test | The replayed campaign as an importable bundle, for checks in the app |

The bundle is not compared by the test: its snapshots carry the time they were written, so it changes on every rewrite. It is the one written before #552, with a snapshot of every turn, and `client/test/campaign_export_size_test.dart` imports it as such. So rewriting the baseline leaves it alone (#1246): see [Rewriting the baseline](#rewriting-the-baseline).

These files are kept with LF line endings (see `.gitattributes`), so the text compares byte for byte on Windows checkouts.

### Recall questions (#488)

Six details are planted in turns 1-5 and never named again, each with a late question about it in the top-level `recall` list of `script.json`:

| Probe | Turn | Kind | Detail |
|-------|------|------|--------|
| `clerk-name` | 1 | world fact | Edrin's clerk, a minor character outside the cast, is named Oswin |
| `ari-promise` | 2 | Ari's memory | Ari promised to bring Edrin white heather from the hills |
| `gate-password` | 3 | world fact | Saltglass opens the Silver Gate |
| `edrin-secret` | 4 | Edrin's memory | Edrin lost his father's spyglass in a dice game |
| `maren-debt` | 5 | Ari's memory | Ari owes Maren forty silver crowns |
| `hidden-key` | 5 | Ari's memory | Ari sewed the spare tower key into her coat hood |

The test builds each question as its own turn-41 prompt (the question in place of the next action), each on a fresh replay so questions cannot affect each other, and records under `recall` in `baseline.json` whether the probe's needle reaches that prompt, in which message and layer, and the prompt's total tokens. The next action's prompt and its probes are not affected by the questions. A further test checks that each question names a probe and contains neither the needle nor any of its keywords.

Each entry's `keywords` are the words the real-model recall playtest (`client/tool/playtest/recall_playtest_test.dart`, see `docs/operations/testing-strategy.md`) looks for in the model's answer. The playtest keeps its own copy of the questions and keywords; change both together.

Each question can be answered wherever the story has taken Ari and whoever is with her (#494): Ari goes over the detail in her head, writes it down or tells whoever is near, and asks no particular NPC. Only `gate-password`'s question names a place in play (the Silver Gate), as the control. The #494 rewording changed five questions (`maren-debt`'s already worked anywhere) and only the `recall` entries of `baseline.json`: every question's `in_prompt`, message and layer stayed the same, and only each prompt's total tokens moved with the question's length.

The #488 change appended one sentence and one proposal to turns 1, 2, 4 and 5 (nothing reworded) and left the next action's prompt unchanged: `next-prompt.txt` and every existing entry of `baseline.json` stayed the same.

### Pinned facts (#487)

Three proposals of the script are pinned, as a model following the facts contract plausibly would:

| Probe | Turn | How it is pinned | Shown |
|-------|------|------------------|-------|
| `ari-promise` | 2 | Ari's memory proposed with `"importance": 0.9` | to the player: `Pinned facts:` in the scene context |
| `edrin-secret` | 4 | Edrin's memory proposed with `"pinned": true` | to the player: `Pinned facts:` in the scene context |
| `keeper-tide` | 7 | a new director-only world fact proposed with `"pinned": true` | only in the engine layer, under the hidden pinned facts heading |

`keeper-tide` is the one new probe (`kind` `hidden_fact`, hidden): the circled tide hour in the old keeper's logbook, which turn 7's narration shows but never explains, so it must never reach a `user` message. The two other pins were added to existing proposals; their probes, the recall questions and the story summary replies are unchanged.

The pins were chosen by the fixture's author, who knew the recall questions, so the fixture shows what pinning does when the right facts are pinned, not whether a model pins them. The real-model recall playtest reports how many facts a model pins on its own.

`baseline.json` records under `pinned` the probes found in each pinned section of the next prompt (`visible` under `Pinned facts:`, `hidden` under the engine layer's heading) and each section's estimated tokens. The test "pinned facts are in the next prompt" checks the three probes are where the table says.

### Lore from a card (#474)

Edrin's row in `characters` carries a lorebook review, as the card review saves it (`extensions.lorebook_review`), with one lore entry: "Maren", keyword "the smuggler", about the night watch on Gull Point and her debt to the grey-coin men. The entry was written for the fixture by its author, who knew the next action and the recall questions; Maren is otherwise only in narration.

When the replay saves the campaign row it copies that lore in, as a new campaign does (`CardPlacesCopier.rowsFor`). The copy has its own clock and IDs (`LoreFixtureEnv`: IDs `00000000-0000-4000-9000-<n>`, time `2026-01-01T00:00:00Z`), so every ID and time the replay's `FixtureEnv` gives is as it was before. The entry becomes one hidden lore world fact.

`maren-lore` is the new probe (`kind` `hidden_lore`, hidden): the fact's text. It is sent only in the engine layer, under the hidden lore heading, on a turn whose window or last few windows name Maren or "the smuggler". The next action names Maren directly, so it is in the next prompt; turn 39 names her too, so it is also in every recall question's prompt (each is asked right after turn 40), not only `maren-debt`'s. The test "lore comes through when its keywords come up" checks the next action and `maren-debt`'s question.

`baseline.json` records under `hidden_lore` the probes found in the hidden lore section of the next prompt and the section's estimated tokens.

### Story summaries (#475)

A direct campaign's story summary is written by the story model after a turn is saved, once 10 or more turns older than the latest 8 are not covered by one. The replay runs the same `StorySummarizer` after every saved turn (the opening included), and answers each request it sends with a scripted reply from the top-level `story_summaries` list of `script.json`, keyed by `through_turn`, the last turn the request covers. No model is called. The schedule is:

| Sent after turn | Covers | Reply |
|-----------------|--------|-------|
| 17 | turns 0-9 | `through_turn` 9 |
| 27 | turns 10-19, with the summary through 9 | `through_turn` 19 (wrapped in a code fence, to exercise the reader) |
| 37 | turns 20-29, with the summary through 19 | `through_turn` 29 |

The replay fails when a due request has no scripted reply, when a reply is not saved, or when a scripted reply is never asked for. The next prompt's `Story so far` then starts with the summary through turn 29, followed by the narration of turns 30-32, which no summary covers yet.

The replies were written by hand as a good summarizer following the request's instructions would write them: third person, past tense, at most 400 words, from the turns each request sends and the previous reply. They are not written from the probe list: they copy no needle and do not force every planted detail in, and they never mention the hidden Drowned Chapel (it is never in narration). Keep to this when changing them. Because their author knew the probes, they are not an unbiased measure; the real-model recall playtest is.

`baseline.json` records each request under `story_summaries` (the turn it was sent after, the last turn it covers, how many turns it covers anew, its estimated request tokens and the saved summary's tokens), and each recall question gains `story_so_far_keywords`: the question's keywords found, as whole words, in that prompt's `Story so far` layer. Probes still match their needle exactly, which a summary's own words cannot do; the keywords show a paraphrase reaching the prompt.

### Prompt caching (#532)

The engine text that changes from turn to turn moved from the engine layer to a `[this turn]` layer at the end of the system message, after the safety layer, so the text before it is the same on every turn and a provider can cache it. In the baseline the engine layer fell from 1,794 to 1,393 tokens, `this turn` holds 401, and the system message and every prompt grew by 3 tokens (the new heading). The probes `drowned-chapel`, `keeper-tide` and `maren-lore` are still in message 0, now in the `this turn` layer, not `engine`. Nothing left the prompt or entered it. The bundle was not rewritten: only its export time would change.

### Rewriting the baseline

When a change to the engine changes the prompt on purpose, rewrite `baseline.json` and `next-prompt.txt` from `client/`:

```bash
UPDATE_LONG_CAMPAIGN=1 flutter test test/long_campaign_test.dart
```

```powershell
$env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN
```

Then run the test again without the variable: it must pass. Review the diff and commit it with the change.

The bundle is not rewritten, as a prompt change does not change it. To rewrite it too, after a change to `script.json` for example, also set `UPDATE_LONG_CAMPAIGN_BUNDLE=1`. An export today keeps only a campaign's latest snapshots (#552), so the new bundle no longer has one for every turn: "the fixture bundle still round-trips" in `client/test/campaign_export_size_test.dart` then fails where it expects them, and has to be changed in the same PR.

Every PR in epic #476 rewrites the baseline. Its description records the probe table's changes (which probes moved in or out of the prompt, and where) and the change in total tokens, so the epic's effect can be followed PR by PR.

### Checking it in the app

1. Turn on Advanced features.
2. Import `long-campaign/long-campaign.azerpg.json` (Import campaign).
3. Open the campaign, give it a provider with a key, and play one turn.
4. Open **Last prompt** (director mode on) and compare it with `next-prompt.txt` in a diff tool. They differ in the action and the latest turn, and should match in shape and roughly in size.

### Growing the script

Later issues of the epic extend the script as data, for example the lorebook review on Edrin's row (#474) or the scripted story summary replies (#475, see above). A change that moves the summary schedule needs a reply for each new `through_turn`. The loader, `client/test/support/long_campaign.dart`, exposes the turn IDs and the fixed clock and IDs (`FixtureEnv`) so new steps fit the replay. Recall questions are added the same way as probes: append to `recall`, naming a probe.

Do not change existing turns or probes casually: the probes measure those turns, and a change to them hides the effect of the PR that made it. Add turns or probes instead, and say why in the PR.

## The game master story (#780)

`game-master/script.json` is a game master story (ADR-018) with no player character: an opening and eleven turns, directed and empty (`""`), with the replies the default model gave when the story was played with the game master prompt. `client/test/game_master_prompt_test.dart` replays it through the direct provider with the recorded replies, and checks each turn's prompt: the direction, the earlier narration, and no wording about a player.

## The same dice

`same-dice.json` is what every kind of roll gave in two scripted campaigns, a player's story and a game master story. `client/test/same_dice_test.dart` plays them again and compares. Record it again with `UPDATE_SAME_DICE=1` only when play is meant to change.
