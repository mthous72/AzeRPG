# Issue 956: Diagnostics page

Merge 7 of 7 under #938 (step 4 of #934). Builds on #937 (what's new, New
dots) and the page pattern of #954 and #955.

## Approach

- `screens/diagnostics_page.dart`: `DiagnosticsPage`, one full page. Players
  see it as **Behind the scenes** (plain words instead of "Diagnostics").
  It holds the session cost bar (key `session-cost`, direct campaigns), the
  status line (`Status: idle`, key `turn-status`), and two tiles: **Last
  prompt** (key `last-prompt`, direct mode with a director mode store) and
  **Turn events** (key `turn-events`, when the store is given). Both open
  the existing `LastPromptPage` and `TurnEventsPage` unchanged. Close
  button key `close-diagnostics`.
- Play toolbar, Advanced mode: the strip is Play settings, Recap, Characters,
  Map and places and More. Reload campaign, Export story, Read-aloud settings
  and the new Behind the scenes entry (key `open-diagnostics`, always
  enabled) are under More at every width. Before: up to 8 buttons; after: 4
  icons plus More (5 buttons, the target is about 6). On a narrow window the strip stays Recap, Characters
  and More (unchanged rule). Simple mode is unchanged and has no Behind the
  scenes entry.
- The cost bar and the status line leave the play surface; the page follows
  the controller, so they update while a turn plays.
- Reload campaign now uses `Icons.sync`; Regenerate keeps `Icons.refresh`.
- Turn events leaves the Tools menu (Advanced); Crash reports stay.
- Wording: the cost line, its tooltip and the Last prompt page say "pieces
  of text" instead of "tokens".
- New dots: `diagnostics` on the entry, `diagnostics-last-prompt` and
  `diagnostics-turn-events` on the tiles, all in the 0.3.0 `newDots`; each
  clears when opened. The 0.3.0 card stays at five lines (the Play settings,
  Characters and Story lines merged, one new line).

## Tests updated (controls moved)

See the PR description. New: `diagnostics_page_test`.
