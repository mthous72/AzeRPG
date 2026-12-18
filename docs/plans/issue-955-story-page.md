# Issue 955: Story page

Merge 6 of 7 under #938 (step 4 of #934). Builds on #937 (what's new, New
dots, coach marks) and the hub pattern of #954.

## Approach

- `screens/story_page.dart`: `StoryPage`, one full page (app bar "The story
  so far", a `TabBar`) with a tab for each view: **Recap**, **Journal** and
  **Outline**. Journal and Outline are left out when their service is
  missing, and in Simple mode (which never had them). Tab keys:
  `story-tab-recap`, `story-tab-journal`, `story-tab-outline`.
- The Journal and Outline tabs are the existing `JournalPage` and
  `OutlineReviewPage` with an `embedded` flag: the same state and widgets,
  built as a scrolling column (`hubTabBody`, whose reload is now optional)
  instead of an `OpenBook`. Behaviour, keys and labels are unchanged.
- The Recap tab is the old recap fly-out's body (keys `recap`,
  `recap-notice`, `recap-empty`, `recap-scroll` kept). The page's close
  button keeps the key `close-recap`.
- The toolbar loses Campaign outline and Journal. Recap (key `open-recap`,
  tooltip and coach mark anchor unchanged) opens the page. It stays one tap
  in Simple mode. It is enabled with no recap when Journal or Outline is
  behind it. After the page closes the play page reloads (approving an
  outline changes the scene).
- Narrow window: the strip is Recap, Characters and More; Map and places
  still goes under More (unchanged rule).
- New dots: `story-page` on the Recap entry (Advanced only, since Simple
  mode lost nothing), `story-journal` and `story-outline` on the tabs, all
  listed in the 0.3.0 `newDots`; each clears when opened. The 0.3.0 card
  stays at five lines (the Play settings and Characters lines merged, one
  new line).

## Tests updated (controls moved)

`recap_flyout_test` (fly-out became the page), `play_screen_layout_test`
(two entries removed, Recap opens the Story page), `journal_test`,
`outline_review_page_test` and `simple_mode_memory_test` (Journal and Outline
are reached through Recap), `whats_new_test` (the new dots stay pending),
`support/recap.dart`. New: `story_page_test`.
