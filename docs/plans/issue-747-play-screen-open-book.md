# Issue #747: play screen in the open book (frame, actions and panels)

Part of #339. After #746 (canvas footer) and #574 (play screen split).

## Outcome

From a 1000 px window, `ConversationPage` is built on `OpenBook.canvas`:

- Title: the campaign title (or "Play") is the book's heading, shown once. No app bar.
- Story: the transcript (`PlayMessageList`, unchanged look) fills the right page, with the rows
  under it (outcomes, status, Cancel, banners) scrolling past 40% of the page. The composer is the
  book's footer.
- Actions: in the book's strip, which spans both pages. Each keeps its icon, tooltip, key and
  enabled rule; the ones that do not fit go under More.
- Panels (session cost, offline notice, place, scene and objective, status lines, pacing prompt,
  default models notice): on the left page.
- Characters (#514): docks on the left page from 1120 px, a bottom sheet below that.
- Kept: the leave prompt (#536, now through the Back ribbon), Esc, text size (#418), selection
  (#461), auto-follow and Jump to latest (#533).

Below 1000 px the play screen keeps the layout from before #747: an app bar with the title and
actions (More on a narrow window, #424), the panels above the story, the rows and the composer
under it.

## OpenBook additions (`.canvas` only; other screens unchanged)

- `actionsBuilder(context, width)`: builds the actions for the strip's width. In a spread the
  strip spans both pages after the ribbon (right-aligned).
- `leftCanvas`: fills the first page of a spread under the heading and `left`.

## Decisions

1. **No book below 1000 px** (owner's choice, 2026-12-15, after testing the first build on
   Android). The book's border, margins and ribbon left a phone's story less than half the screen,
   about 25 characters a line, with dead space around the composer. At the book's own 720 px
   threshold an 800 px window gave each page about 235 px of text. So the issue's "parchment slip on
   a narrow window" is not built; phones keep the full-window layout until #748 and #749 restyle it.
2. **Actions by fit in the book.** Every action is an icon when they all fit the strip (at
   1000 px and up they do); otherwise Recap, Characters and Journal as icons and the rest under
   More, as on a narrow window.
3. **Characters docks on the facing page**, filling it under the panels, since the story's page
   has no room for a 360 px panel beside it. `CharactersPanel` is no longer used by the play screen
   (kept, with its own test).

## Tests

- `test/play_screen_layout_test.dart`, group "the open book from 1000 px (#747)": no `AppBar` and
  the title once; panels on the left page and the story on the right at system text size 2.0 with
  no overflow; below 1000 px (999x800, 412x915) the app bar layout.
- `test/open_book_test.dart`, group "canvas options for the play screen (#747)": `actionsBuilder`
  and `leftCanvas`.
- Existing tests: only finders tied to the app bar changed, in tests that run at 1280 px:
  `play-title` → the heading text (`key_before_campaign_test.dart`), and the docked Characters view
  checked beside the story instead of 360 px wide (`characters_view_test.dart`).

## Done when

- [x] `find.byType(AppBar)` finds nothing on the play screen in the book, and the title shows once.
- [x] Every former action is found by its tooltip or key and has the same enabled rule.
- [ ] Panels sit on the left page in a spread (done) and in the slip on a 412x915 view (dropped:
  phones keep the panels above the story, decision 1).
- [x] All existing play-screen tests pass; only finders tied to the AppBar change.

Manual check: the book on a Windows desktop and a tablet (Esc and the Back ribbon during a turn,
the Characters dock at 1280 px), and that a phone looks as it did before #747.
