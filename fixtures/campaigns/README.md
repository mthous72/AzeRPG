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
| `script.json` | hand | The characters, the campaign row, the opening and 40 turns (player input and the model's reply), the next action and the probes |
| `baseline.json` | the test | Where each probe is in the next prompt, and the tokens per layer, per message and in total |
| `next-prompt.txt` | the test | The exact next prompt, as `TurnPrompt.text` renders it |
| `long-campaign.azerpg.json` | the test | The replayed campaign as an importable bundle, for checks in the app |

The bundle is not compared by the test: its snapshots carry the time they were written, so it changes on every rewrite.

These files are kept with LF line endings (see `.gitattributes`), so the text compares byte for byte on Windows checkouts.

### Rewriting the baseline

When a change to the engine changes the prompt on purpose, rewrite the three generated files from `client/`:

```bash
UPDATE_LONG_CAMPAIGN=1 flutter test test/long_campaign_test.dart
```

```powershell
$env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN
```

Then run the test again without the variable: it must pass. Review the diff and commit it with the change.

Every PR in epic #476 rewrites the baseline. Its description records the probe table's changes (which probes moved in or out of the prompt, and where) and the change in total tokens, so the epic's effect can be followed PR by PR.

### Checking it in the app

1. Turn on Advanced features.
2. Import `long-campaign/long-campaign.azerpg.json` (Import campaign).
3. Open the campaign, give it a provider with a key, and play one turn.
4. Open **Last prompt** (director mode on) and compare it with `next-prompt.txt` in a diff tool. They differ in the action and the latest turn, and should match in shape and roughly in size.

### Growing the script

Later issues of the epic extend the script as data, for example a lorebook card in `characters` (#474) or scripted summary replies (#475). The loader, `client/test/support/long_campaign.dart`, exposes the turn IDs and the fixed clock and IDs (`FixtureEnv`) so new steps fit the replay.

Do not change existing turns or probes casually: the probes measure those turns, and a change to them hides the effect of the PR that made it. Add turns or probes instead, and say why in the PR.
