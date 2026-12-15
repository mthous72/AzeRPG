# Issue #746: OpenBook hosts a self-scrolling list with a footer

Part of #339 (the play screen reads like a storybook). Comes before #747.

## Decision

Of the issue's two options, add a footer to `OpenBook.canvas` rather than a new builder
constructor. `.canvas` already gives a screen-supplied widget the last page outside any scroll
view, with the heading and `left` above it on one page and on the facing page in a spread. That is
the layout #747 needs: transcript on the last page, panels on the facing page. The footer reuses
the existing `_Footer` strip (pinned, at most a third of the page, scrolling on its own past that),
so `.pages` and `.canvas` footers behave the same.

Revisit if #747 needs a different split on one page (for example no heading above the transcript).

## Change

- `OpenBook.canvas` takes an optional `footer`. The last page is a column: the page (canvas or
  list) expanded, then the footer when there is one.
- Docs: `OpenBook.canvas`, `OpenBook.footer`, and `docs/design/storybook-theme.md`.

Out of scope: moving the play screen into the book (#747); any change to existing screens (the map
page passes no footer and is unchanged).

## Tests (`test/open_book_test.dart`, group "a canvas list with a footer (#746)")

A test screen: a `ListView.builder` with its own `ScrollController` as the canvas, and an input
row as the footer.

- At 1280×720 (spread) and 412×915 (one page), each at text scale 1 and 2: no overflow; the list
  spans the page width less margins and reaches down to the footer less a margin; the footer is
  pinned to the page bottom inside the last page; no `Scrollable` above the list; the controller is
  attached.
- One page: notes in `left` sit above the list, the footer below.
- The list scrolls with its own controller (jump to the end, drag back) and the footer stays put.
- A canvas without a footer still fills its page.

## Done when

- [x] A test screen with its own `ListView.builder`, its own `ScrollController` and a footer
  renders in `OpenBook` as a spread and as a single page, with no overflow at 412x915 and text
  scale 2.
- [x] Existing `OpenBook` tests pass unchanged (and the map page tests).
