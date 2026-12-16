# Issue #748: the play transcript as book prose

Part of #339 (the play screen reads like a storybook). Follows #747.

## Decisions

- **One style for both layouts.** `PlayMessageList` is shared by the open book (from 1000 px) and
  the full-window play screen on phones, so the prose styling applies to both.
- **Narration** is a `StoryPassage`: the body serif at `bodyLarge` with line height 1.5, no card,
  8 px above and below, and a 640 px maximum line length, aligned left.
- **Player actions** are italic, indented, with a thin rule in the margin (primary colour at 40 %),
  not a right-aligned bubble.
- **Drop cap.** `StoryText(dropCap: true)` sets the first letter, with up to three leading
  punctuation marks such as an opening quote, at 2.6 times the text size in IM Fell English, in the
  primary colour. It is a raised initial inside the same `Text.rich`, not a separate widget, so
  `find.text`, selection and the screen reader's label still see the whole narration. No art is
  added, so the book-art budget is untouched.
- **Which narration gets it:** the first narration in the transcript. When there is none yet, the
  streaming narration gets it, so the opening keeps its drop cap when it finishes. Chapter breaks
  are out of scope, so later chapters get none yet.
- **Nothing moves when a turn finishes.** The streaming narration uses the same `StoryPassage` as a
  finished one. That alone was not enough, for two reasons, and both are fixed:
  1. The player's action was only shown once the turn was saved and reloaded, so it appeared above
     the narration as the turn finished and pushed it down. `ConversationController.playingAction`
     now gives the action being played, and the list shows it before the reply.
  2. When the stream ended, the controller cleared the streamed text before reloading, so the
     narration disappeared for a moment. The text is now kept until `_reload` replaces the
     messages with the saved turn.
- Checks and warnings (`StoryNotice`) are unchanged. "Thinking…" stays, with the same 8 px of
  space as a passage.

Revisit if the drop cap's raised initial looks wrong at large text sizes; a true dropped initial
needs a custom layout that keeps the text as one string.

## Change

- `client/lib/screens/widgets/play/message_list.dart`: new `StoryPassage`, `StoryText` gets
  `style` and `dropCap`, items use `StoryPassage`, the action being played is shown.
- `client/lib/services/conversation/conversation_controller.dart`: `playingAction`, and the streamed
  text is kept through the reload at the end of a turn.

Out of scope: chapter breaks, the composer, banners and marginal notes (#750).

## Tests

- `test/book_prose_test.dart` (group "the transcript as book prose (#748)"):
  - no `Card` in the transcript, and the player's actions are `StoryPassage`s marked as the player;
  - the drop cap is on the first narration only, starts with `"T` in IM Fell English, and
    `find.text` and the semantics label `Narrator: …` match the whole narration;
  - a first turn's narration and its action have the same rect just before and just after the
    turn finishes streaming, and the drop cap stays on it.
- `campaign_opening_page_test.dart` and `undo_regenerate_page_test.dart` count `StoryPassage`
  instead of `Card`.
- `play_scroll_and_enter_test.dart` ("a scroll of the player's during the turn keeps their
  place") scrolled up a fixed 800 px to get past the reply; prose is set taller, so it now scrolls
  in steps until an earlier turn is in view.
- Undo/Regenerate, Jump to latest and selection are covered by their existing tests, which pass.

## Done when

- [x] The transcript has no `Card`.
- [x] A widget test shows that the last narration's top and height are the same just before and
  just after a turn finishes streaming.
- [x] The drop cap shows on the first narration only, and `find.text` and semantics still match
  the full narration text.
- [x] Undo and Regenerate (#546), Jump to latest and selection still work.
