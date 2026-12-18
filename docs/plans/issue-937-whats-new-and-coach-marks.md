# Issue #937: what's new, New dots and first-use coach marks

A player who updates sees what changed, and a first-time player is shown the four controls that
matter on the play screen. Step 3 of 4 in #934. Research and the owner's decisions:
`docs/research/issue-934-ux-simplification.md`. Steps 1 (#935) and 2 (#936) are merged.

This plan was written from the code on `main` at `e28c2f9`.

## What the code does today

- There is no first-run flag, "seen" setting or per-version record apart from `starter_quests_shown`
  (`client/lib/services/settings/starter_quests_store.dart`). Device settings are JSON values in the
  local database (`getSetting` / `putSetting`).
- The home (`CampaignsPage` in `client/lib/main.dart`) shows the `UpdateBanner`, the menu buttons
  and a Tools menu of `(label, action)` entries.
- The play screen (`ConversationPage`) has a composer, Recap (`open-recap`), Characters
  (`open-characters`) and More (`play-more`); in Simple mode these are always there.
- The app version is `0.3.0` (`app_build.dart`, kept equal to `pubspec.yaml` by a test).

## Decisions ("To settle in the plan"; made without asking, change them in review)

1. **Where "seen" is stored.** Three device settings in the local database, owned by one
   `FirstUseStore` (a `ChangeNotifier`): `whats_new_seen_version` (the version last started),
   `whats_new_card` (the version whose card is not dismissed yet), `new_dots_pending` (ids still
   carrying a dot) and `coach_marks_pending` (a bool). They are not in the portable bundle, so a
   device restored from a backup still explains itself.
2. **Pending, not seen.** Hints are armed, never assumed: until `startUp` has run (as in widget tests
   that open a screen directly) nothing is pending, so no existing test sees a card or an overlay.
3. **Fresh install or update, decided at start-up** from the stored version and whether any
   campaign exists:
   - fresh (no version, no campaign): no card or dots, coach marks armed, version recorded;
   - an install from before this setting (no version, has campaigns): the current card and the
     dots of every release so far, no coach marks, since it has played before;
   - a newer version than last time: that version's card and the dots of the releases in between;
   - the same version: nothing. Dots armed at one start are not armed again at the next, because
     the version is recorded at once.
4. **The lines** are a bundled file, `client/assets/whats_new/whats_new.json`: per release a
   `version`, three to five `lines`, and the `newDots` it adds. Only the current release's card
   shows, after a multi-version jump too. A release that is not valid is left out; an unreadable
   file shows nothing.
5. **The card** is on the home screen below the update banner, with **Got it**. **Tools › What's
   new** (both modes) lists the last five releases. There is no Settings screen yet (#938).
6. **New dots** are a small badge after a Tools entry's label and on the Tools button itself, until
   the entry is opened once. `Starter quests` (added by #936) is the first, listed under 0.3.0.
7. **Coach marks appear on the first play screen opened, whichever it is**: the starter quest or
   the player's own first campaign. That covers both options and needs no separate flag. They show
   once and are recorded as finished when shown, skipped or ended.
8. **Four steps** (composer, Recap, Characters, More): a scrim with a hole and ring around the
   control, and a card with "Step n of 4", **Next** and **Skip**, both buttons at least 48 by 48.
   Everything is a button, so it works on touch. A step whose control is not on screen is skipped.
   The controls are found by their widget keys, so no layout code changes.
9. **Release checklist.** A new section in `docs/operations/release-and-rollback.md`, and a test
   that fails when the current version has no three-to-five-line entry.

## What we are not doing

- Menu merges (#938), the provider gate (#935) or the starter quests (#936).
- Per-feature tours beyond the play screen's four.

## Tests (`client/test/whats_new_test.dart`)

- The bundled file: current version present, three to five lines, newest first, validation.
- `FirstUseStore`: fresh, pre-setting, update, same version, restart, unreadable settings.
- Home: card shown after an update and dismissed for good; none on a fresh install or the same
  version; dots on Tools and the entry, cleared by opening it; What's new page.
- Play: four steps in order with the 48 px buttons, Skip, phone size, the scrim swallows taps,
  nothing when not pending, Advanced mode.
