# Issue #787: favorite characters

Star a saved character so it is listed first when choosing your character or an NPC.

## Decisions

- **A device setting, not a schema change.** The favorites are a list of character IDs under the
  setting `favorite_characters` (`FavoriteCharactersStore`, like `AdvancedFeaturesStore`). They are
  global, so they apply to every campaign, and they survive restarts. Database schema stays at 12.
- **Reading never fails.** An unreadable value is no favorites. An ID whose character is gone is
  harmless; deleting a character through `CharacterLibraryService.delete` removes it. At most 500.
- **Full backups carry it.** The key is in `CampaignBundle.backupSettings`, and `readsSetting`
  accepts only a list of non-empty text IDs, so a damaged value in a backup is skipped.
- **Pickers.** `SearchablePickerDialog` gained `sectionOf` (a heading where the section changes) and
  `rebuildOn` (so a star reorders the list while the picker is open). Starring does not choose the
  character. Used by Choose your character, Choose an NPC and the cast page's Add NPC.
- **Headings only when needed.** With no favorites there are no headings, so the list looks as it
  did. With favorites: **Favorites**, then **All characters** or **All NPCs**. Search filters both
  groups.
- **Library page.** A star on each row and a **Favorites only** switch, with a message when none
  are starred.
- **Accessibility.** `FavoriteStar` is an `IconButton` with a tooltip ("Add Aria to favorites" /
  "Remove Aria from favorites"), so touch, mouse, keyboard and screen readers work. Headings are
  semantic headers.

## Tests

`favorite_characters_store_test.dart` (store, delete, backup), `favorite_characters_widgets_test.dart`
(pickers, library) and one test in `campaign_cast_test.dart`.

## Not done

The library page's multi-select delete (#786) is separate and touches the same page.
