# Qwen4 35B A3B as the default model (#1192)

Measured on 2026-12-25 through OpenRouter. Story turns were measured in [the profile note](issue-1162-qwen4-profile.md). This is everything else a player can ask the default model for, through the app's own services, with their own checks and retries. Tool: `client/tool/playtest/setup_features_playtest_test.dart`. Results: `thoughts/shared/playtests/2026-12-25-1192-setup-features-*.md`.

A try worked when the player would have got something usable. An empty answer about a card that plainly holds one counts as a failure.

| Feature | Before the change | After |
|---|---|---|
| Outline (1 to 3 acts) | 20 of 20 | 76 of 80 |
| Generated character | 18 of 20 | 20 of 20 |
| Campaign fill, every field | 12 of 20 | 20 of 20 |
| Story map (50 turns) | 20 of 20 | 20 of 20 |
| Speech style | 20 of 20 | 20 of 20 |
| Character sheet from a card | 20 of 20 | 20 of 20 |
| Relationship from a card | 20 of 20 | 20 of 20 |
| People named in a card | 20 of 20 | 77 of 80 |

What was wrong before:

- **Campaign fill:** the prompt shows the allowed values as a list, and the model often answered with a list (`["adventure"]`). The app then left the field empty, without a word.
- **Generated character:** one reply spent its 2,048 tokens on reasoning, and one was not valid JSON.

Both requests went out without the model's profile. They now carry a JSON schema, no reasoning and a 4,096-token limit. The other one-piece requests lost their reasoning and gained the limit too. Google AI Studio's models, which got a profile the same day (#1164), get the same limit and their lightest thinking, but no schema; that was not measured. Other models are sent what they were.

The outline's request did not change, so its two columns are one measure: 96 of 100. The four failures were one timeout and three replies the app refused after asking three times. For people named in a card, two replies came back all but empty. Before the change none of 20 did and after it 3 of 80 failed, too few to tell whether leaving out the reasoning is why.

Not measured: Claude Haiku 5.5 on the same tries (the owner has taken it out of tests), the lorebook and card repair tools, whether the texts read well, and the app itself on a device. The cards were two, written for the test.
