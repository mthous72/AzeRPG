# Issue #810: select and delete several campaigns (part 2 of #786)

Uses the shared selection mode from #809.

## Decisions

- **`CampaignDeleter.deleteAll(ids, {withoutCopy})`** merges each campaign's `changesFor` into one
  `applyChanges`, so all go or none. With safety copies, `SafetyCopies.changesToKeep(ids, delete)`
  makes **one copy that holds every deleted campaign** (not one per campaign): the copy index is
  read and rewritten per call, so separate copies in one transaction would overwrite each other.
  Bringing the copy back restores all of them, and it counts once against the 7-day, size limits.
  If the copy can't be made nothing is deleted; the existing "Delete without a safety copy?" choice
  applies, as for a single delete.
- **The Continue page** gets **Select** (shown only with a deleter and some campaigns), long press
  and right click. While selecting, rows show a checkbox and the details, and the per-row actions
  (play, rename, export, delete…) give way, so a tap can't open a campaign by mistake.
- **One confirmation** names the count and first names and says a safety copy is kept (or that it
  can't be undone). After: "N campaigns deleted. Safety copies were kept for 7 days." with a
  **Safety copies** action that opens that page.
- Single delete is unchanged.
