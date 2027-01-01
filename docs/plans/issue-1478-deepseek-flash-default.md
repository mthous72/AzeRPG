# Issue #1478: DeepSeek V4.1 Flash 1214 as the default model, reasoning off

The owner approved this plan on 2026-12-31 with one change: the default names the 1214 release, not
OpenRouter's "latest" name.

**Not adopted (owner, 2027-01-01): Qwen4 35B stays the default.** The check in step 5 showed DeepSeek V4.1
Flash costing over twice as much and recalling fewer early details
([results](../research/issue-1478-deepseek-flash-default.md)). Kept from this plan, for players who pick
DeepSeek V4.1 Flash: its settings in step 1, with the reply schema, and the price note in step 4. Steps 2 and 3
were taken out again, so there is no database upgrade. The rest is the plan as approved.

New OpenRouter campaigns will play `deepseek/deepseek-v4.1-flash-1214` with reasoning off. Campaigns that
already exist keep the model they have been playing on. It follows the pattern of the last default change
([#1192](../research/issue-1192-qwen4-default.md)).

Written from the code on `main` at `77855c92` and OpenRouter's model list on 2026-12-31. No new playtest was
run for it.

## Why, and what it costs

From the [#1454 playtest](../../thoughts/shared/playtests/2026-12-31-1454-a-choice.md), reasoning off, with a
player who never answers and the closing cue, 20 tries a model:

| | DeepSeek V4.1 Flash | Qwen4 35B |
|---|---|---|
| "A choice" finished | 20 | 20 |
| Finished with a real choice made | 15 | 5 |
| Reported cost of a turn | $0.0007 | $0.0003 |

| OpenRouter price, per million tokens | In | Out |
|---|---|---|
| DeepSeek V4.1 Flash 1214 | $0.15 | $0.60 |
| The same, weekdays 01:00–04:00 and 06:00–10:00 UTC | $0.30 | $1.20 |
| Qwen4 35B | $0.02 | $0.15 |

**The higher price falls in US evenings.** 01:00–04:00 UTC on weekdays is 8 to 11 pm Eastern (standard time),
Sunday to Thursday. If a turn there costs double, it is about $0.0014: some 14 cents for 100 turns, against
3 cents on Qwen4 35B. The app reads only the lower price today.

## What the app does now

- The default is one model ID, but blank model choices mean "the default" in saved campaigns, backups and old
  exports. Changing the ID alone would switch stories midway.
- **Reasoning is already off** for story turns unless the player turns it on.
- The app does not recognise the "latest" name. Its settings for DeepSeek match only
  `deepseek/deepseek-v4.1-flash` and its dated releases. Without them, one-off requests such as a generated
  character would reason at the model's own default, `high`.

## Decisions (change them in review)

1. **Name the 1214 release** (owner, 2026-12-31), which the playtests used. The "latest" name costs the same
   today, but OpenRouter can point it at a newer model without an app update. Moving to a newer release takes
   an app update.
2. **Existing campaigns keep Qwen4 35B**, or Claude Haiku 5.5 if they date from before it.
3. **Reasoning off, with the campaign's switch kept.** When a player turns it on, DeepSeek Flash is asked for
   `low` instead of `high`. `low` is what #1454 played. This also changes campaigns that already use a DeepSeek
   V4.1 Flash model with the switch on.
4. **Add none of Qwen4 35B's other settings yet:** the reply schema, staying on one host and the 4,096-token
   limit. DeepSeek played without them, and with reasoning off none of 100 turns in #1239 was cut off at 2,048
   tokens. Step 5 shows whether the one-off requests need more.
   **Changed by the check on 2026-12-31:** the reply schema was added, because 17 of 107 replies in the long
   adventure had no story updates without it ([results](../research/issue-1478-deepseek-flash-default.md)).
5. **The "Recommended" tag moves to DeepSeek V4.1 Flash 1214.** Its text, "low cost, and reliable in long stories",
   stays only if the 100-turn run in step 5 supports it.

## Steps

1. **The model's settings.** In `model_profiles.dart`, match `~deepseek/deepseek-flash-latest` as DeepSeek Flash
   for a player who picks it, and add `reasoningEffort: 'low'`.
2. **The default.** Change `defaultModel` in `engine/src/models.dart`, `defaultModel` and `defaultModelName`
   in `campaign_prompt_settings.dart`, and `recommendedOpenRouterModel` in `openrouter_models.dart`.
3. **Keep existing campaigns as they are.** Database schema 17 (or the next free number) writes Qwen4 35B into
   blank OpenRouter choices.
   - `pinPreviousDefault` and `pinPreviousDefaultBackups` take the model to write. The schema 16 step keeps
     writing Haiku, and the new step writes Qwen4 35B.
   - A database from before 16 runs both in order, so its blanks become Haiku and the new step finds none.
   - `CampaignBundle.upgrade` does the same for imported files: before 16 Haiku, at 16 Qwen4 35B, later nothing.
   - In the saved defaults, only a blank backup and refusal fallback are written. A blank story model stays blank,
     so new campaigns get DeepSeek.
4. **Say what it costs.** The paid notes name the new default. The model list also reads OpenRouter's timed prices
   and says "costs more at some hours" for a model that has them. The hours are not written into the app,
   since they can change.
5. **Check it on the real model** (below), and fix what it shows.
6. **Docs.** README, ADR-013, ADR-014, `llm-orchestration.md`, `providers.md`, `testing-strategy.md`, the roadmap, a
   research note with the results, and a What's New line: new OpenRouter campaigns use DeepSeek V4.1 Flash,
   which costs more than Qwen4 35B, and existing ones keep theirs.

The playtest tools fall back to the app's default model. The long-run playtest's
simulated player already names Qwen4 35B and stays on it.

## Tests

- **Settings:** the "latest" name and its variants get DeepSeek Flash's settings; other DeepSeek models do not.
- **Requests:** a new campaign's story turn, outline and generated character each send the 1214 release with
  reasoning turned off. With the switch on, a story turn asks for `low`, within 12,288 tokens.
- **Upgrade:** from 15, from 16 and on a new database; blank, named and other-provider choices; story, outline,
  checks, character cards, backup and refusal fallback; saved defaults.
- **Import:** files from schema 15, 16 and 17.
- **Prices:** a model with timed prices, one without, and timed prices the app cannot read.
- The existing tests that name the default, then the full local gate.

## The real-model check

On the 1214 release, reasoning off, outside the higher-price hours.

| What | How much | Pass |
|---|---|---|
| Setup features (outline, character, campaign fill, card tools, story map) | 20 tries each | at least 19 of 20 each |
| A long adventure | 100 turns | no failed turn; at most 2 replies cut off or missing their updates |
| D&D 5e fights | the existing set, once | no failed turn; no roll contradicted in the narration |
| Relationship arc | 2 campaigns | both reach the end of the arc |
| Explicit mode, the built-in adult scenes | 10 turns | refusals counted for the owner, no pass mark |

- **A feature that scores 17 or 18** gets 40 more tries before it is judged, and must then reach 95% overall.
- **Cost:** about $0.60 expected, a rough figure from earlier runs. It stops at $1.00, counted from the key's own
  meter, because the tools leave out some summaries.
- The owner's paid-run rule already names the 1214 release.

If a feature fails, try the matching Qwen4 35B setting (reply schema or larger limit) on that feature only. If it
still fails, the pull request stays a draft with the result.

## Risks

- **The release can be retired.** OpenRouter would then refuse new campaigns' turns until an app update names
  another, or the player picks one.
- **New campaigns lose what Qwen4 35B had:** the lower price, and a reply schema that keeps story updates
  readable. The long adventure is there to catch the second.
- **No going back a version:** an older build will not open a database from the new one, as after earlier
  upgrades.

## Merging

The change alters every new OpenRouter campaign's replies, so it goes up as a draft pull request with the
results, and is merged only when the owner says so.
