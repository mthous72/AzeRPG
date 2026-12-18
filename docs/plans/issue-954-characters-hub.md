# Issue 954: Characters hub

Merge 5 of 7 under #938 (step 4 of #934). Builds on #937 (what's new, New
dots, coach marks) and #953.

## Approach

- `screens/characters_hub_page.dart`: `CharactersHubPage`, one full page
  (app bar "Characters", a `TabBar`) with a tab per surface, each left out
  when its service is missing: **Sheets** (the read-only character sheets,
  key `characters-view` kept), **NPC roster** (the campaign NPCs) and
  **Main NPC** (goals, memories, relationship scores, relationship choice).
  Tab keys: `hub-tab-sheets`, `hub-tab-roster`, `hub-tab-main-npc`.
- The roster and Main NPC tabs are the existing `CampaignCastPage` and
  `NpcStatePage` with a new `embedded` flag: the same state and widgets,
  built as a scrolling column (`hubTabBody`, with the reload button) instead
  of an `OpenBook`. Behaviour, keys and labels are unchanged; the standalone
  pages still work for their own tests. `CharactersView` gets `showHeader`.
- The toolbar loses NPC state and Campaign NPCs; Characters (key
  `open-characters`, coach mark anchor unchanged) opens the hub on Sheets.
  Simple mode: Characters, and More > Campaign NPCs, which opens the hub on
  the roster tab. A campaign without the characters service opens the first
  tab that exists.
- The wide-window docked Characters panel, `showCharacters` and
  `CharactersPanel` are removed: the hub is the one place (a route over the
  play page, so the typed text is kept as before). On return the play page
  refreshes the characters and reloads (relationship, NPC hit points).
- One term: "Main NPC" on the tab and in the roster.
- New dots: `characters-hub` on the Characters entry and the Campaign NPCs
  menu item (`hub-roster`), `hub-roster` and `hub-main-npc` on the tabs, all
  listed in the 0.3.0 `newDots`; each clears when opened. The 0.3.0 card
  stays at five lines (the first two lines merged, one new line).

## Tests updated (controls moved)

`characters_view_test` (dock and bottom-sheet tests rewritten for the hub),
`play_screen_layout_test`, `campaign_cast_test`, `npc_state_page_test`,
`campaign_character_editing_test`, `undo_regenerate_page_test`,
`simple_mode_memory_test`, `whats_new_test`. New: `characters_hub_test`.
