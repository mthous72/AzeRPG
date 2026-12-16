# Issue #747: play screen in the open book (frame, actions and panels)

Part of #339. After #746 (canvas footer) and #574 (play screen split).

## Outcome

`ConversationPage` is built on `OpenBook.canvas` in place of `Scaffold` + `AppBar`:

- Title: the campaign title (or "Play") is the book's heading, shown once.
- Story: the transcript (`PlayMessageList`, unchanged look) fills the last page, with the rows
  under it (outcomes, status, Cancel, banners) scrolling past a share of the page. The composer is
  the book's footer.
- Actions: in the book's strip, each with its icon, tooltip, key and enabled rule.
- Panels (session cost, offline notice, place, scene and objective, status lines, pacing prompt,
  default models notice): on the left page in a spread; in a "Story notes" slip on one page.
- Characters (#514): docks on the facing (left) page from 1120 px, a bottom sheet otherwise.
- Kept: the leave prompt (#536, now through the Back ribbon), Esc, text size (#418), selection
  (#461), auto-follow and Jump to latest (#533).

## OpenBook additions (`.canvas` only; other screens unchanged)

- `actionsBuilder(context, width)`: builds the actions for the strip's width. In a spread the
  strip spans both pages after the ribbon (right-aligned).
- `leftCanvas`: fills the first page of a spread under the heading and `left`, as a canvas does on
  one page.
- `spreadWidth`: per-screen spread threshold (`BookGeometry.of` takes it too).
- `leftShare`: per-screen cap on the heading and `left` above the canvas on one page.

## Decisions

1. **Spread from 1000 px for the play screen** (owner's choice, 2026-12-15). At the book's 720 px
   default an 800 px window gives each page about 235 px of text, narrower than a phone, and the
   banners grew hundreds of pixels tall. From 1000 px each page has about 400 px. Between 720 and
   1000 px the play screen is one wide page with panels in the slip.
2. **Actions by fit, not by window width.** Every action is an icon when they all fit the strip
   (never below 720 px, #424). Otherwise Recap, Characters, Story notes, Journal and Map (without
   Characters) as icons and the rest under More; Map, then Journal, then Story notes go under More
   when the strip is too narrow. On 320 px the book's frame and Back ribbon leave room for three
   icons, so Journal is under More there (it was an icon in the app bar).
3. **Story notes is an action** in the strip (tooltip "Story notes", a count badge), not a button
   under the heading: it costs no story height on a phone.
4. **The slip follows the story**: it rebuilds from the conversation, so dismissing a suggestion
   removes it in place.
5. **Characters docks on the facing page**, filling it under the panels, since the story's page
   has no room for a 360 px panel beside it. `CharactersPanel` is no longer used by the play screen
   (kept, with its own test).
6. **Rows under the story** take up to 40% of the page (20% below 720 px) before they scroll; the
   heading on one page takes at most 15% before it scrolls, so the story keeps its height at 200%
   text on 320x568.

## Tests

- `test/play_screen_layout_test.dart`, group "the open book (#747)": no `AppBar` and the title once
  (spread and phone); panels on the left page in a spread and in the slip on 412x915, both at system
  text size 2.0 with no overflow; the slip follows a dismissed suggestion.
- `test/open_book_test.dart`, group "canvas options for the play screen (#747)": the four options.
- Existing tests: only setup and finders tied to the replaced app bar and Scaffold changed:
  - `play-title` key → the heading text; `BackButton` → the Back ribbon's tooltip;
  - `find.byType(ListView)` → the story list (the book's pages are lists too);
  - `AppBar` height → the window height in the phone body checks;
  - tests that check a panel at the default 800x600 window now size it as a spread
    (`test/support/play_screen.dart`) or open the slip;
  - the phone icon list is per width (Journal under More at 320), and menu items are scrolled into
    view before a tap;
  - the docked Characters view is checked beside the story instead of 360 px wide;
  - the scroll tests use a 1280x800 window, where a long turn fits the story's page.

## Done when

- [x] `find.byType(AppBar)` finds nothing on the play screen, and the title shows once.
- [x] Every former action is found by its tooltip or key and has the same enabled rule.
- [x] Panels sit on the left page in a spread and in the slip on a 412x915 view, with no overflow
  at text scale 2.
- [ ] All existing play-screen tests pass; only finders tied to the AppBar change. Partly: every
  test passes, but some tests' window sizes changed too (see Tests), because the book's frame and
  the slip change what is on screen at a given size.

Manual check (not automated): the look on a Windows desktop and an Android phone, Esc and the Back
ribbon during a turn, and the Characters dock at 1280 px.
