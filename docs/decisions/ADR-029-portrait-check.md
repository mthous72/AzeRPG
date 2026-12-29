# ADR-029: Checking portraits in the Google Play build

## Status

Accepted (2026-12-29). Issue [#1372](https://github.com/mthous72/AzeRPG/issues/1372). Adds to
[ADR-028](ADR-028-character-portraits.md) for the Google Play build only.

## Context

Portraits (#1365) are the first pictures a player can bring in. The Google Play build already leaves
out Explicit mode and refuses sexual text (#251); its pictures need a rule too. It must cost nothing,
work offline and send no picture anywhere.

## Decision

- **A model in the bundle.** Marqo's nsfw-image-detection-384 (Apache-2.0, 22.5 MB) runs on the ONNX
  Runtime the app already carries. A picture scored 30% or higher is refused. The measurements are in
  [the research note](../research/issue-1372-portrait-check.md).
- **One place.** `PortraitStore` keeps no picture its check did not allow, so a PNG card, **Choose
  portrait**, an imported campaign and a restored backup are all covered. The first two also check
  before the picture is shown.
- **It fails closed.** A picture that cannot be checked is not kept. The card, campaign or backup is
  imported all the same, the character shows initials, and the player is told.
- **Nothing is sent or logged** but the kind of an error.
- **Made at build time.** The model is published as weights only. The repository holds its graph
  (138 KB); `tool/play_build/prepare_assets.dart` downloads the weights at a pinned commit, joins them
  to it and checks both SHA-256 values. `assets/portrait_check/model.onnx` is a tracked line of text in
  every other build, so checking the files out again takes the model away. `check_bundle.dart` refuses a
  bundle without the model.

## Alternatives considered

- **An online moderation service:** it would send private pictures away.
- **Downloading the model in the app:** no portraits until it is there, and one more thing to fail.
- **The model in the repository:** 22 MB in every clone, for one build.
- **Two larger models (88 MB each):** no clear gain on what was measured.

## Consequences

- The Google Play download grows by about 22 MB. Other builds gain only the notice.
- It is a filter for explicit pictures, not a promise: most nude paintings pass, some harmless pictures
  are refused, and how many explicit pictures it misses was not measured.
- It cannot tell how old someone in a picture looks.
- `prepare_assets.dart` needs the network.
- Pictures made by a model (#982) must go through the same store.
