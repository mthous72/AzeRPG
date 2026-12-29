# ADR-029: Checking portraits in the Google Play build

## Status

Accepted (2026-12-29); the model and what is refused were changed the same day, see
[Change of model](#change-of-model). Issue [#1372](https://github.com/mthous72/AzeRPG/issues/1372). Adds to
[ADR-028](ADR-028-character-portraits.md) for the Google Play build only.

## Context

Portraits (#1365) are the first pictures a player can bring in. The Google Play build already leaves
out Explicit mode and refuses sexual text (#251); its pictures need a rule too. It must cost nothing,
work offline and send no picture anywhere.

## Decision

- **A model in the bundle.** JoyTag (Apache-2.0, 94 MB as built) names what a picture shows. It runs on the ONNX
  Runtime the app already carries. The measurements are in
  [the research note](../research/issue-1372-portrait-check.md).
- **What is refused.** Exposed genitals or breasts and sexual acts from a score of 40%, and underwear
  from 50%. Swimwear, cleavage and revealing clothes are allowed.
- **One place.** `PortraitStore` keeps no picture its check did not allow, so a PNG card, **Choose
  portrait**, an imported campaign and a restored backup are all covered. The first two also check
  before the picture is shown.
- **It fails closed.** A picture that cannot be checked is not kept. The card, campaign or backup is
  imported all the same, the character shows initials, and the player is told.
- **Nothing is sent or logged** but the kind of an error.
- **Made at build time.** The model is published as weights only. The repository holds its graph
  (177 KB, made by `tool/play_build/make_portrait_graph.py`); `tool/play_build/prepare_assets.dart`
  downloads the weights at a pinned commit, rounds those of the linear layers to 8 bits, joins them to the
  graph and checks both SHA-256 values. `assets/portrait_check/model.onnx` is a tracked line of text in
  every other build, so checking the files out again takes the model away. `check_bundle.dart` refuses a
  bundle without the model.

## Alternatives considered

- **An online moderation service:** it would send private pictures away.
- **Downloading the model in the app:** no portraits until it is there, and one more thing to fail.
- **The model in the repository:** 94 MB in every clone, for one build.
- **Models that give one score for how sexual a picture is:** they cannot be told that a low-cut dress is
  allowed and underwear is not.

## Consequences

- The Google Play download grows by about 94 MB. Other builds gain only the notice.
- It is a filter, not a promise: some harmless pictures are refused, and how many explicit pictures it
  misses was not measured.
- A check takes about 450 MB of memory for a moment, and about a second a picture on a computer. Neither
  was measured on a phone.
- It cannot tell how old someone in a picture looks.
- `prepare_assets.dart` needs the network.
- Pictures made by a model (#982) must go through the same store.

## Change of model

The first model, Marqo's nsfw-image-detection-384, was chosen on paintings, fantasy art and tarot cards.
On anime art it refused 74% of pictures with nothing revealing in them, and no threshold helped: it takes
the style itself for sexual. JoyTag learned from drawings and photos, and names what it sees, so the rule
above can be applied as it is written.
