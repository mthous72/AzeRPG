# Issue #749: quill-line composer and parchment notes

Part of #339 (the play screen reads like a storybook). Follows #747 and #748, and #354, which added
the action-box fill (`_prefillAction`) that the issue asked for.

## Decisions

- **Both layouts.** `Composer` and the banners are shared by the open book (from 1000 px) and the
  full-window layout on phones, so the restyle applies to both. The issue assumed the book footer
  only; since #747's option A phones keep the full-window layout.
- **Composer:** an underline instead of a box, set on this field only (`Composer._line`), so
  `inputDecorationTheme` and every other screen are unchanged. The line is faint at rest, darker
  enabled, and the primary colour, thicker, while writing. Send keeps its tooltip and
  `IconButton.filled`, with a quill icon (`history_edu`). Enter, Shift+Enter, the text-size
  button and the height cap are untouched.
- **Notes:** `PlayNote` replaces `MaterialBanner` for the connect banner, the provider-key banner
  and the turn-error banner: parchment (`surfaceContainerHigh`), a primary rule down the left edge,
  an icon, italic text and the actions under it. Wording, actions and keys are unchanged. No
  rounded corners: Flutter cannot round a border whose sides differ in colour.
- **Live regions:** the two key banners are live regions, so a screen reader says them when they
  appear. The turn-error note is not: the story already announces a turn's error (#538), and two
  announcements would repeat it.
- **Cancel becomes Stop.** The leave dialog already says "Stop this turn" and "Stop and leave", so
  the in-turn button now says Stop with a stop icon, key `stop-turn`. `controller.cancel` and the
  `Status: cancelled` text are unchanged. Tests tap it by key.
- **Snack bars:** the five direct `showSnackBar` calls in the play screen use `context.showMessage`,
  which replaces a message still showing instead of queueing behind it. A test fails if one comes
  back.
- Not changed: the pacing prompt card, the defaults notice, the offline notice and the cost bar.
  They are not in the issue's list.

Revisit if the underline is hard to see against the page in a theme; it uses the scheme's
`outline` colour.

## Tests

- New `test/play_composer_notes_test.dart`: the composer's borders are all underlines while the
  app theme's remain outlined, and Send still sends; the key banners are `PlayNote`s, live regions,
  and keep their action keys; no `showSnackBar` remains in the play screen files.
- `conversation_page_test.dart` taps Stop by key; `play_scroll_and_enter_test.dart` finds Send by
  its new icon.

## Done when

- [x] The play input has no `OutlineInputBorder`, and inputs on other screens are unchanged.
- [x] Send, Retry, Stop and the banner actions are found by their existing tooltips, labels or
  keys, and behave as they do today.
- [x] Banners are announced to screen readers.
- [x] The play screen has no direct `showSnackBar` calls left.
