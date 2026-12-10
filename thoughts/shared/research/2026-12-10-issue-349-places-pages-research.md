---
date: 2026-12-10T15:35:17-05:00
researcher: mhouston-motzengineering
git_commit: b38478831ae1a7b0f66513c8515e7c8bf95182ad
branch: feat/issue-349-places-pages
repository: mthous72/AzeRPG
topic: "Issue #349: Places list and location details page"
tags: [research, codebase, locations, places, journal, director-mode, open-book, accessibility, m8]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #349, Places list and location details page

**Date**: 2026-12-10T15:35:17-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: b38478831ae1a7b0f66513c8515e7c8bf95182ad (main at b384788, "main menu books" #337 merged)
**Branch**: feat/issue-349-places-pages
**Repository**: mthous72/AzeRPG

## Research Question

Ticket #349: a Places page and a location details page, opened from the play screen and shown in
the open-book frame (#335).
- **Places list.** Discovered places, grouped under their parent, with the current place marked.
  Places only heard of are shown as such.
- **Details.** Description, kind, what the place is inside, what it contains, routes to other places,
  first and last visit, and the journal entries for turns played there.
- **Fog of war.** Only places with player visibility are shown. Director mode also shows hidden
  places and director notes.
- **Accessibility.** Every place and route is reachable by screen reader and keyboard.
- **Empty state.** A campaign with no places yet says how places are added.

Done when a player can open the list from the play screen, read any discovered place, and follow a
route or journal entry from it. Depends on #345 and #347 (both merged).

## Summary

Everything the pages need to read already exists; nothing presents it yet.

- **Data.** `EngineStateStore.locations(campaignId)` returns a campaign's places, oldest first, and
  drops unreadable rows. `LocationMap` (ADR-011) checks them together and gives `parentOf`,
  `childrenOf`, `ancestorsOf`, `routesOf` (both directions, with the direction turned round) and
  `routeBetween`. Building a `LocationMap` throws `LocationMapError` when stored places do not fit.
  Callers that treat places as extra catch `EngineValueError`/`TypeError` and go on.
- **Visibility and discovery.** `Location.visibility` (`player` or `director`, default `director`)
  and `Location.discovery` (`visited` or `heard_of`, default `heard_of`). `playerVisible` is the
  fog-of-war test. `directorNotes` is a separate field. A move reveals its target and marks it
  visited (`move_proposals.dart:132-150`).
- **Current place and visits.** Every turn row saved while the campaign has a current place stores
  the place it ended at under `location_id` (`placeKey`, `services/turns/current_place.dart:5`).
  `latestPlaceId(turns)` reads the current place from the last turn. Turn rows also hold an integer
  `sequence` and a `created_at` (copied from the engine turn), so the first and last visit to a place
  can be derived as the min and max `sequence` (or `created_at`) of turn rows whose `location_id` is
  that place. No such derivation exists yet.
- **Journal.** `JournalService.load` builds one `JournalItem` per turn row (keyed by `turnId`, with
  `sequence` and `placeName`). It already reads the place map and `turn[placeKey]`. `JournalItem`
  does not carry the place ID, and `JournalPage` has no way to open at or highlight a given turn.
- **Director mode.** One per-campaign setting, `DirectorModeStore` (`director_mode:<campaignId>`).
  Each service (journal, NPC state, outlines) holds its own `DirectorModeStore` as `directorMode`.
  Each page reads it on load, shows `DirectorModeSwitch` (with a `reveals:` phrase), and marks
  director text with `DirectorOnly`.
- **Frame.** `OpenBook.pages` / `OpenBook.flow` (`theme/open_book.dart`) replaces Scaffold+AppBar.
  The docs say to use `OpenBook.pages(left:, right:)` "for list and details". Only
  `CrashReportsPage` uses it so far. The play screen (#339) and journal (#340) are still
  Scaffold+AppBar screens.
- **Entry point.** The play screen opens pages from `AppBar` `IconButton`s with tooltips, each
  backed by an optional service field on `ConversationPage`. A null service hides the button.
  `main.dart` and `resume_campaign_page.dart` both construct `ConversationPage` and pass services
  from `AppServices`.

## Detailed Findings

### Location model and map (`client/lib/engine/src/locations.dart`)

- Constants: `LocationKind` (region, settlement, building, room, wilderness, other) at :20-28.
  `BuildingType` (castle, manor, house, inn, tavern) at :32-39. `LocationDiscovery` (`visited`,
  `heard_of`) at :42-46. `LocationSource` at :49-66. `CompassDirection` (8 points, snake_case values,
  `opposite`) at :69-99. `LinkDistance` (near, medium, far) at :102-107. These are wire values, not
  display text. No display-label helpers for kinds or directions exist in the client.
- `Location` fields (:183-228). Getters at :234-288: `name`, `aliases`, `kind`, `buildingType`,
  `description` (player-readable), `directorNotes`, `parentId`, `visibility`, `playerVisible`
  (:262), `discovery`, `position`, `links`, `source`, `sourceTurnId`, `createdAt`, `updatedAt`.
- `LocationMap` (:493-578): the factory throws `LocationMapError` (:495-500). `operator []` is at
  :518, `find(name)` at :522, `parentOf` at :525, `childrenOf(id)` at :529 (in list order),
  `ancestorsOf` at :535 (nearest first), `routesOf(id)` at :543 (held links, then links others
  hold to it, with the direction turned round), and `routeBetween` at :572.
- `LocationRoute` (:465-490): `from`, `to`, `direction?`, `distance?`, `heldBy`.
- No function filters a map to the player's view. A child that is player-visible can have a parent
  that is `director`-only, because nothing forbids it. The same holds for a route whose other end
  is hidden.

### Storage (`client/lib/services/engine_state_store.dart`)

- `locations(campaignId)` at :183-193: rows from `EngineTables.locations`, read via
  `LocationRows.read` (unreadable rows dropped), sorted by `created_at` then ID. Not checked
  against each other.
- `saveLocation` at :174.
- `journal(campaignId)` at :137-144: journal entries oldest first.

### Current place and turn rows

- `services/turns/current_place.dart`: `placeKey = 'location_id'` (:5); `latestPlaceId` (:11-16).
- `services/turns/local_turn_store.dart:79-96`: the turn row is `{...engineTurn, id, campaign_id,
  sequence, player_input, narration}`. The `sequence` is `existing.length + 1`.
- `services/turns/device_turn_engine.dart:442-455`: `engineTurn` includes `created_at`
  (`turn.createdAt`) and `placeKey: move.placeId` when there is a current place.
  `move.placeId` is the previous place when no move applied, so the key carries forward (ADR-011
  decision 11; offline turns too).
- `device_turn_engine.dart:935-948` `currentPlace(campaignId)`: returns the current place's name
  only if `playerVisible`. It is exposed as `TurnProvider.loadPlace` (`turn_provider.dart:203`,
  `direct_turn_provider.dart:251`, `offline_turn_provider.dart:128`) and via
  `TurnStreamClient.loadPlace` (`turn_stream_client.dart:206`).
- `ConversationController.place` (`conversation_controller.dart:65,95,192-211`) holds the name
  only, not the ID. The play screen shows `Place: <name>` with key `current-place`
  (`conversation_page.dart:346-350`).
- First and last visit: there is no stored "visited at" on `Location`; `discovery` is only a flag.
  The turn rows (`listCampaignItems('turns', campaignId)`, sorted by `sequence` as the journal does
  at `journal_service.dart:131-134`) are the only record of when the story was at a place. Turns
  saved before #347, and backend-era turns, have no `location_id`. A place marked `visited` by a
  `location` proposal (not a move) may have no turn row naming it.

### Journal (`services/journal/journal_service.dart`, `screens/journal_page.dart`)

- `JournalItem` (:28-73): `turnId`, `sequence`, `title`, `summary`, `eventType`, scene/act/beat
  titles, `placeName` (only when the place is player-visible), and `directorNotes`.
- `JournalService.load(campaignId, {director})` (:110-140) reads the campaign row, the entries,
  the outline, the places (`_places`, :173-183, returns `{}` on read errors) and the sorted turn
  rows. It builds each item in `_item` (:142-169), with `places[turn[placeKey]]` at :153.
- The service exposes `directorMode` (:87-89).
- `JournalPage` (:15-188): a Scaffold+AppBar `ListView`. It loads director mode, then items
  (:49-73). `_setDirector` (:75-84) saves and reloads. The empty state has key `journal-empty`
  (:120-129). Scene headings use `Semantics(header: true)` (:144-151). Each entry is a
  `ListTile(key: Key('journal-entry-<turnId>'))` with a `Place: <name>` line (:156-167). Director
  notes use `DirectorOnly` under key `journal-director-<turnId>` (:168-176). There is no deep link
  or scroll to an entry.

### Director mode (`screens/widgets/director_mode.dart`, `services/settings/director_mode_store.dart`)

- `DirectorModeStore` (`director_mode_store.dart:14-37`): `key(campaignId)`, `isOn`, `set(on:)`.
  It is shared by campaign, so turning it on in the journal turns it on in outlines and NPC state
  too.
- `DirectorModeSwitch` (`director_mode.dart:5-46`): `MergeSemantics` row with the
  `Switch(key: Key('director-mode'))` and the spoiler warning built from `reveals`.
- `DirectorOnly` (:50-75): an icon plus "Director only: <text>" in `colorScheme.tertiary`.
- Other users of the pattern: `npc_state_page.dart:70`, `outline_review_page.dart:81,121`;
  services `npc_state_service.dart:164-213` and `outline_service.dart:72-76`.

### Open-book frame (`client/lib/theme/open_book.dart`, #335)

- `OpenBook.pages(title, left, right, actions)` (:169-175); `OpenBook.flow` (:180-192).
- At 720 px or wider (`BookGeometry.spreadWidth`, :130) it is a two-page spread; narrower, it is
  one page where `right` follows `left`. `OpenBook.layoutOf(context)` is at :208.
- Each page is its own `ListView` inside a `FocusTraversalGroup` (`_Page`, :500-532), so Tab
  finishes one page before the next. Pages are `Semantics(container: true)` with
  `OrdinalSortKey(index + 1)` (:325-338). Actions sit at sort key 1.5 (:339-353). The ribbon back
  button is at 0 (:355-369).
- The title is the first page's heading, with `Semantics(header: true, namesRoute: true)`
  (:389-410). Esc, the ribbon and Android back call `Navigator.maybePop` (:247-265, :451).
- Page content must be widgets, not a scroll view (doc comment :163-165).
- Sole user: `screens/crash_reports_page.dart:63-108` (intro on `left`, list on `right`, a
  clear action in `actions`).
- `docs/design/storybook-theme.md:29-46`: use `OpenBook.pages` for list and details. Read colors
  and text styles from the theme, with no literals. Add any new text/background color pair to the
  contrast test in `client/test/storybook_theme_test.dart`.
- The main menu (#337, `theme/closed_books.dart`, `main.dart:257`) uses `ClosedBooks`, not
  `OpenBook`. #339 (play screen in the book) and #340 (remaining screens) are not merged.
  `ConversationPage` and `JournalPage` are still Scaffold+AppBar.

### Play screen entry point (`client/lib/screens/conversation_page.dart`)

- Optional service fields with a "Null hides it" convention (:31-86), e.g. `journal` (:73-75).
- Push helpers use `MaterialPageRoute`: `_openJournal` (:269-273), `_openNpcState` (:175-179).
  `_openOutline` and `_openCast` reload the controller after the page pops (:168-188).
- AppBar `IconButton`s with tooltips, disabled while `controller.busy` (:286-338). Journal is
  `Icons.menu_book_outlined`, tooltip `Journal`.
- Constructed in `main.dart:171-189` (`_openConversation`) and
  `resume_campaign_page.dart:341-355`; `ResumeCampaignPage` also opens `JournalPage` per campaign
  (:325-332). Services come from `services/app_services.dart` (e.g. `journalService` at :137).
- There is no named-route table for these pages. Only `/settings` is named
  (`conversation_page.dart:154`, `main.dart:252`).

### Map art (`docs/art/m8/README.md`)

- 11 glyphs (6 kinds + 5 building types) at 24/48/72 px under `docs/art/m8/glyphs/`, as design
  references. The README notes "keep names visible because the inn and tavern signs are hard to
  distinguish at 24 px". None is declared in `client/pubspec.yaml` (assets list only
  `assets/images/book/*`, :45-60). #350 (map) is out of scope.

### Test patterns (client/test)

- Helpers: `test/support/memory_database.dart:8-128` (`MemoryDatabase`; rows can be edited directly,
  e.g. `database.tables['turns']![id]!['location_id'] = ...`), `test/support/campaign_rows.dart:9`
  (`saveCampaignRows(database, 'c')`), and `test/support/fakes.dart` (`MemoryStorage`,
  `FakeKeyStore`, `FakeTurnProvider`, `FakeCampaignStore`).
- `journal_test.dart:69-82` setUp (database, `LocalTurnStore`, `EngineStateStore`,
  `JournalService`). The `oldTurn` helper writes turn rows (:109-118). The `savePlace(name,
  visible:)` helper uses `Location.validate({... 'source': LocationSource.card, 'visibility': ...})`
  and `state.saveLocation` (:394-421). `open` pumps a page at 900x2400 (:471-479). The director
  toggle is tested via `Key('director-mode')` with persistence checked in `tester.runAsync`
  (:535-563). Seeding inside `tester.runAsync` is at :583-598.
- `current_place_turns_test.dart:26-114`: move/location proposal fixtures, a `direct(replies)`
  provider over a mocked OpenRouter stream, and `savedTurn(i)[placeKey]`.
- `location_turns_test.dart:60, 180-230, 342-369`: location seeding and `LocationMap` usage.
- `open_book_test.dart:20-33` `pumpBook` (view size, `storybookTheme()`), :272-280 header
  semantics (`isSemantics(isHeader: true, namesRoute: true)`), :421-457 Tab order, :267-270 Esc,
  :290-298 ribbon back via `find.byTooltip('Back')`, and :505 `CrashReportsPage` in the book.
- Opening a page from the play screen: `npc_state_page_test.dart:342-403`. It pumps
  `ConversationPage(... npcState: service)`, taps `find.byTooltip('NPC state')`, asserts the page,
  calls `tester.pageBack()`, and checks the button is absent when the service is null.

## Code References

- `client/lib/engine/src/locations.dart:183-288` - `Location` schema and getters
- `client/lib/engine/src/locations.dart:465-578` - `LocationRoute`, `LocationMap` queries
- `client/lib/engine/src/move_proposals.dart:83-170` - move reveals and marks visited
- `client/lib/services/engine_state_store.dart:183-193` - `locations(campaignId)`
- `client/lib/services/turns/current_place.dart:5-16` - `placeKey`, `latestPlaceId`
- `client/lib/services/turns/local_turn_store.dart:79-96` - turn row shape
- `client/lib/services/turns/device_turn_engine.dart:442-455, 935-948` - `location_id` on turns; `currentPlace`
- `client/lib/services/journal/journal_service.dart:110-183` - journal load and place lookup
- `client/lib/screens/journal_page.dart:113-187` - journal timeline, entry keys, director notes
- `client/lib/screens/widgets/director_mode.dart` - `DirectorModeSwitch`, `DirectorOnly`
- `client/lib/services/settings/director_mode_store.dart:14-37` - per-campaign director mode
- `client/lib/theme/open_book.dart:161-532` - `OpenBook`, pages, semantics order, focus groups
- `client/lib/screens/crash_reports_page.dart:61-109` - the only `OpenBook` screen
- `client/lib/screens/conversation_page.dart:31-86, 269-338` - optional services and AppBar buttons
- `client/lib/main.dart:171-189`, `client/lib/screens/resume_campaign_page.dart:341-355` - `ConversationPage` construction
- `client/lib/services/app_services.dart:137` - `journalService`

## Architecture Documentation

- Engine (pure Dart, ADR-009) holds models and rules; `services/` read the local database and decide
  what a reader may see (e.g. `JournalService.load` is "the one place that decides what a reader
  may see"); `screens/` render service output. Read paths treat places and outlines as extra:
  read errors yield none, not a failure.
- Fog of war is applied at read time with `playerVisible` (journal `placeName`, `currentPlace`,
  move summaries). Hidden places are never named to the player.
- Director mode is one setting per campaign. It is read through a `DirectorModeStore` owned by each
  feature service, toggled on the page, and director text is marked with `DirectorOnly`.
- Screens take their service as a constructor argument; optional services hide their entry
  buttons when null.
- Problem messages for places name no place (`LocationProblem.message`) because places come from
  a model.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md:158-159` notes that
  #349/#350 need the open-book frame and theme. It also covers the M8 art.
- `thoughts/shared/plans/2026-12-10-issue-347-current-location-plan.md:73` - #347 excluded the Places list.
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md:372-373` and
  `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md` - frame design.
- `thoughts/shared/plans/2026-12-10-issue-346-location-proposals-plan.md` - reveal and visited rules.
- `docs/decisions/ADR-011-locations-and-map.md` - decisions 7 (director's by default), 10 and 11.
- `docs/roadmap.md:35-49` - M8 MVP includes the Places list. #349 and #350 need the open-book
  frame and theme. M7 order lists play screen #339 and remaining screens #340 before.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`
- `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`

## Open Questions

1. **Hidden parent of a visible place.** In player mode, a visible place can sit inside a
   director-only place. Should it group under its nearest visible ancestor, or appear at the top
   level? Should the details page's "inside" line skip hidden ancestors?
2. **Routes to hidden places.** In player mode, should a route whose other end is hidden be left out
   entirely? Leaving it out is the likely reading of "fog of war".
3. **"Heard of" places.** They are "shown as such" in the list. Are they also openable in details,
   and do their routes show?
4. **First/last visit wording and source.** Show turn numbers (`sequence`) or dates (`created_at`)?
   What should a place show when it is `visited` but no turn row carries its ID (pre-#347 turns,
   or visited via a `location` proposal)?
5. **"Follow a journal entry".** `JournalPage` cannot open at a given turn. Should details list the
   entries inline (from `JournalService`, which needs the place ID on `JournalItem`), open the
   journal scrolled to the entry, or open a filtered journal?
6. **Frame mismatch.** The places pages use `OpenBook` while the play screen and journal remain
   Scaffold screens until #339/#340. Is that acceptable for this ticket?
7. **New service or extend the journal.** Should a `PlacesService` (its own `DirectorModeStore`,
   wired via `AppServices` and both `ConversationPage` constructors) be added? Or should
   `JournalService` be extended?
8. **Unfit stored places.** When the stored places throw `LocationMapError`, does the list show an
   error, or the raw list without grouping or routes?
9. **Glyphs.** Should the list use the M8 kind/building glyphs? They are not yet in client assets.
   If so, the asset declarations and `book_art_test` would need extending, or #350 could add them.
10. **Empty-state text.** What should say how places are added? Today only turns in direct mode add
    them (#346); card and lorebook imports (#356/#357) and hand editing (#351) are not built.
11. **Display labels.** Kind, building type, direction and distance values are snake_case wire
    values. There are no display labels yet. Where should they live?
