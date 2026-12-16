# Issue #750: checks, hit points and status as marginal notes

Part of #339 (the play screen reads like a storybook). Follows #748.

## Decisions

- **One widget:** `MarginNote` (`screens/widgets/play/margin_note.dart`): a small parchment tag
  (`surfaceContainerHigh`, thin `outlineVariant` border, small corners) with an icon in the primary
  colour and the text in `bodySmall`. Typography and theme colours only; no art.
- **Where each shows** (placement is unchanged from today, only the styling changes):
  - **Checks** are `MarginNote`s in the transcript, indented under the action they were rolled for
    and before the narration, as the old `StoryNotice` line was (icon `casino_outlined`).
  - **Hit points, conditions and the relationship line** (`characterStatus`) are `MarginNote`s in
    the panels (the book's facing page, or above the story), heart icon.
  - **Turn outcomes** (`stateOutcomes`) are `MarginNote`s in the rows under the story, book icon.
  - The `Status: ready` line is the turn's own status, not a note; it is unchanged.
- **Screen readers:** each note is read as "[speaker]: [text]": Check, Status or Change, with the
  icon left out. The checks keep the label they had.
- **Warnings** keep `StoryNotice` and their look (out of scope, "keep them readable").
- **Narrative play style and simple mode:** nothing new shows. Notes appear only where the same
  lines already did: status lines and outcomes only with Advanced features on, checks wherever
  they were shown.
- **Text scale 2:** the note's text wraps inside its tag, and the tag is capped at the transcript
  width, so nothing overflows.

Revisit if status notes in the side panel look heavy next to the plain place and scene lines; those
could become notes too.

## Change

- New `margin_note.dart`.
- `message_list.dart`: a check renders as a `MarginNote`; `StoryNotice` is for warnings only.
- `conversation_page.dart`: status lines and outcomes render as `MarginNote`s.

## Tests (`test/margin_notes_test.dart`)

- A check, hit points, a condition and the relationship line each show as a note that reads in
  full, and the check sits between the action and the narration.
- A turn's outcome shows as a note while the turn plays.
- A campaign with nothing to note shows no notes; with Advanced features off the status lines stay
  hidden and the check still shows.
- At 412x915, at text scale 1 and 2: no overflow and every note inside the screen.
- Existing tests for hit points, relationship lines, narrative checks, screen-reader narration and
  the play layout pass unchanged.

## Done when

- [x] In a Rules campaign, a check, a hit-point change and a condition each show as a note, with
  semantics that read the full text.
- [x] In a Narrative campaign and in simple mode, the screen shows nothing it didn't show before.
- [x] No overflow at 412x915 and text scale 2.
