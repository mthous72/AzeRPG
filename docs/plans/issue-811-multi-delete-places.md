# Issue #811: select and remove several places (part 3 of #786)

Uses the shared selection mode from #809.

## Decisions

- **`removeLocations(places, ids)`** (engine, `location_edits.dart`) applies `removeLocation` to each
  place in turn and merges the results: removed and struck IDs, the places to write (without any
  that were removed later), and the turn place changes. Places inside a removed place lose their
  parent, routes to and from it go, and turns that ended there have no place, exactly as for one
  remove. An ID that is not a place throws `LocationNotFoundError`, so nothing is removed.
- **`PlaceEditor.removeAll(campaignId, ids)`** runs it through the existing `_save`: one
  transaction that also fixes turns, outlines and snapshots (ADR-011), so no restore brings a
  removed place back. A missing place gives `PlaceEditException.placeNotFound`.
- **The Places page** gets **Select** (with places), long press and right click. Each row shows a
  checkbox and its icon; tapping toggles instead of opening. **Select all** selects every listed
  place (including director-only ones when director mode is on).
- One confirmation (count, first names, what goes with them), then "N places removed." A single
  remove from a place's page is unchanged.
