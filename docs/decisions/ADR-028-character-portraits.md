# ADR-028: Character Portraits Are Files Named by Their Content

## Status

Accepted (2026-12-29). Issue [#1365](https://github.com/mthous72/AzeRPG/issues/1365). Amends
[ADR-013](ADR-013-simple-mode.md): a card's picture is no longer shown for the review only. Amended by
[ADR-030](ADR-030-created-portraits.md): the player can send a portrait to an image model.

## Context

A PNG character card is a picture with the card's text inside. The app showed the picture while the
card was reviewed and then dropped it, as it had nowhere to keep one. A card is a JSON row that is
copied often: into prompts, campaign copies (ADR-016), snapshots, safety copies and bundles.

## Decision

- **Images are files, not rows.** `PortraitStore` keeps them in the app's data folder, under
  `portraits/<SHA-256>.jpg`. A card names one in `extensions.azerpg_portrait`. A file never changes,
  so a campaign's copy and the library share it until one of them names another.
- **Every picture is made again.** PNG, JPEG, WebP and GIF files are untrusted: the file size (20 MB),
  the format and the pixel size (32 megapixels, from the header) are checked before the platform's
  decoder runs. What is kept is a JPEG that fits 512 by 768, with none of the file's metadata.
- **The card's own reference is ignored on import.** Only the PNG's picture becomes the portrait. A
  picture of one flat color, as AzeRPG exports for a character without one, is none.
- **Never sent to a story model.** The reference is left out of prompts and exported cards.
- **Unused files are deleted** with their character, or at the next start. A file is used by a
  character row, a campaign's copy, or a safety copy, whose index lists its portraits.
- **Exports and backups hold the images** (bundle format 14, only when there are any). If they would
  make the file too large to import, the file is made without them and the player is told.
- **A missing or damaged file shows initials.** It is never an error.

## Alternatives considered

- **Base64 in the card:** every copy, snapshot and prompt filter would carry it.
- **A database table:** it would use up the 25 MB that Android's automatic backup allows.

## Consequences

- Android's automatic backup does not hold portraits. After such a restore, characters show initials.
  **Back up everything** does hold them.
- Pictures are not checked for what they show, except in the Google Play build
  ([ADR-029](ADR-029-portrait-check.md)). They stay on the device unless the player exports them.
- Characters imported before this have no portrait until the player chooses one.
