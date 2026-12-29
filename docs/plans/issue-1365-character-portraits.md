# Issue #1365: keep and show character portraits

Written from `main` at `a170033c`. The design and its reasons are in
[ADR-028](../decisions/ADR-028-character-portraits.md).

## Root cause

The import review showed a PNG card's picture and then dropped it: no part of the app could store an
image. #1311 left that to an issue of its own.

## Steps

1. `services/portraits/`: prepare an untrusted picture, keep it, name it on a card, clean up.
2. The character step and editor: take the PNG's picture; choose, change and remove a portrait.
3. Show it on the Characters page, Campaign NPCs, the character sheets and above the start of the
   story; initials without one. On a phone the Characters page's buttons go under the text.
4. PNG card export with the portrait; bundle format 14; safety copies list their portraits.
5. Delete unused files with a character and at startup.

## Tests

`test/portrait_test.dart` (limits, damaged files, store, clean-up, PNG card, bundle) and
`test/portrait_screens_test.dart` (the screens at phone size, with a portrait, without one and with a
missing file). By hand: the file picker on Android and Windows.

## Not included

Making images (#982), Perchance portraits (#979), starter art (#1366), checking what a picture shows,
and pictures of characters imported before this.
