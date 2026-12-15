# Issue #573: one way to open the play screen

Source: December 2026 code review (R-01).

## Scope

In scope:

- A `PlayServices` bundle (`client/lib/screens/play_services.dart`) holding everything the play
  screen needs besides the campaign. `PlayServices.page` is the only place the app builds a
  `ConversationPage`; `PlayServices.open` pushes it, or replaces the screen on top.
- `main.dart` builds the bundle once (`_play`) from `AppServices`. The new-campaign path
  (`_openConversation`) and Resume (`_openResume`) both use it.
- `ResumeCampaignPage` takes `play: PlayServices` in place of the 20 parameters it only forwarded.
  It reads the services it also uses itself (cache, outline, journal, cast, characters, story
  exporter, advanced features) from the bundle.
- `AppServices.directorMode`: one `DirectorModeStore`, in place of one built on each path.

Out of scope: `ConversationPage`'s own constructor stays as is. About 60 widget tests build it
directly with only the services they need, and the bundle now guarantees production callers pass
every one. No behaviour change, except the alignment below.

## Behaviour alignment

- Both paths now pass the app's `saveBundle` as play's `saveStory`. Before, Resume forwarded its
  own `saveBundle` and the new-campaign path passed none. In the app both are null (the platform
  save dialog), so users see no change; tests can now inject one save for every path.
- Resume's own exports use the app's `saveBundle` too (null in the app, as before).

## Steps

1. Add `PlayServices` with `page` and `open`.
2. Add `AppServices.directorMode`.
3. `main.dart`: `_play` getter; `_openConversation` calls `_play.open`; `_openResume` passes
   `play: _play`. Remove the direct `ConversationPage` and `DirectorModeStore` imports.
4. `ResumeCampaignPage`: replace the forwarded parameters with `play`; `_play` calls
   `widget.play.open`; export `PlayServices` for callers.
5. Update tests that build `ResumeCampaignPage` to pass `play: PlayServices(...)`.

## Tests

- `test/play_services_test.dart`
  - `page` passes the services, the title, `saveStory` and advanced features, and plays the
    opening turn.
  - `open` with `replace` takes the place of the screen on top.
  - In the app, a new campaign and Resume open play with identical services (every
    `ConversationPage` dependency compared with `identical`), with advanced features off and on.
    This fails on the old code: each path built its own `DirectorModeStore`.
- Existing Resume, advanced-features, story-export, journal, outline and safety-copies tests pass
  with the new constructor.

## Done when

- [x] One construction site for `ConversationPage` (`PlayServices.page`).
- [x] Resume and new-campaign paths share it (`CampaignsPage._play`).
