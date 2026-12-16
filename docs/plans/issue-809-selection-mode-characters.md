# Issue #809: selection mode, and deleting several characters (part 1 of #786)

## Decisions

- **A shared selection mode** in `screens/widgets/selection_mode.dart`, for the campaigns (#810)
  and places (#811) lists to reuse: `SelectionController` (selected IDs; leaves when the last is
  unselected), `SelectionBar` (a pinned footer: "N selected", Select all, Delete, Cancel; the count
  is a live region), `SelectionScope` (Back and Esc leave the mode instead of the page), and the
  wording helpers `countOf`, `deleteSelectionTitle`, `namesSummary`.
- **Entering:** a **Select** button in the page's actions, a long press (touch) or a right click
  (desktop) on a row. Rows then show a labelled checkbox and tapping a row toggles it.
- **Characters in use** can't be selected: the checkbox is disabled, its semantic label carries the
  reason, the "In use" line stays, and **Select all** skips them. A long press does not start
  selecting on one.
- **`CharacterLibraryService.deleteAll(ids)`** re-checks use, throws `CharacterInUse` naming every
  campaign involved, and otherwise deletes in one `applyChanges` transaction; favorites are dropped
  with `FavoriteCharactersStore.removeAll` (one save).
- **One confirmation** ("Delete 4 characters?" with the first three names and "and N more"), then
  "4 characters deleted." Single delete is unchanged.

## Not done

Campaigns (#810) and places (#811). Characters and places have no undo; a full backup is the
fallback, as for a single delete.
