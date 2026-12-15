# Plan: duplicate or branch a campaign (#563)

## Outcome

A player can try another path without losing the story they have:

- **Duplicate** a campaign from the Resume/Continue page: a new campaign, "Title (copy)", with every turn, snapshot, recap and engine state. Available in both modes.
- **Branch** from a bookmark on the Restore snapshot page: a new campaign, "Title (from turn 12)", with turns 1–12 and the state as it was after turn 12. "Before the first turn" gives "Title (from the start)". The original campaign is never changed.

Done when (from the issue): a branch from turn 12 is a new campaign with turns 1–12, and the original is unchanged.

## Approach

Reuse what already copies a campaign safely: the Keep-both import (`CampaignPorter`, `ImportChoice.newCopy`). It gives every row a new ID, renames IDs inside engine state and snapshots, keeps snapshots as changes (#564) and applies everything in one transaction. A branch then trims the copy with the same restore that Undo and Restore snapshot use (`LocalDatabaseApi.restoreCampaignTo`).

1. **`CampaignPorter.duplicate(campaignId, title:)`**: bundles the campaign in memory with every snapshot (no file, no size limit) and applies it as a new copy. Unlike an import:
   - it keeps the campaign's character IDs and writes no character rows, because the characters are already on this device. Two campaigns sharing a library character is normal, and each campaign keeps its own copies (#515).
   - it uses the given title instead of "(imported)".
   - `ImportResult` gains `campaignIds`, the IDs as saved.
2. **`CampaignDuplicator`** (`services/campaigns/campaign_duplicator.dart`):
   - `duplicate(id)` → "Title (copy)".
   - `branch(id, sequence:)` → checks there is a snapshot at that sequence, duplicates, then calls `restoreCampaignTo(copy, sequence)`. Branching at the latest turn is a duplicate. If the trim fails, the copy is deleted (`CampaignDeleter.changesFor`) and the error is rethrown, so a full copy with a branch's title is never left behind.
   - Both return the new campaign's ID and title.
3. **UI**:
   - Resume page: a Duplicate button on each campaign, in both modes, when a duplicator is given.
   - Restore snapshot page: a Branch button (an icon, "Branch from turn N") on each bookmark. The Resume page passes the duplicator and reloads the list when the page closes.
   - Messages: `Duplicated as "X (copy)".` and `Started "X (from turn 12)". This campaign is unchanged.`
4. **Wiring**: `AppServices.campaignDuplicator`, passed in `main.dart`.

## Tests

- `campaign_duplicator_test.dart`, on the long-campaign fixture played into a memory database (40 turns, a snapshot after each):
  - A branch from turn 12 is a new campaign with turns 1–12 and its latest snapshot at 12. The original's rows in every campaign table are unchanged.
  - A duplicate has every turn, new IDs for its turns, snapshots and journal entries, the same character IDs, and no new characters.
  - The copy plays on: its engine state rebuilds, and Undo works on its latest turn.
  - A branch from the start has no turns.
  - A sequence with no snapshot is refused, and nothing is saved.
  - A failed trim leaves no copy behind.
- Widget tests: the Duplicate button in both modes, and the Branch button on the bookmarks page with its message and the list reload.

## Decisions made without asking

| Question | Choice | Why | Revisit if |
|---|---|---|---|
| Where Branch lives | Restore snapshot page (Advanced) | The bookmarks are there, and simple mode hides them (ADR-013, #435). Duplicate is in both modes. | You want branching in simple mode: that needs a turn picker there (#439). |
| New characters for the copy? | No: same character IDs | They're on this device. New ones would fill the character library with duplicates. | Editing a character in one campaign changes the other (it shouldn't: #515 copies are per campaign). |
| Per-campaign settings (director mode, "don't ask" for the default models, chat cache) | Not copied | Same as Keep-both import. The copy starts with defaults. | You want preferences carried over. |
| Titles | "(copy)", "(from turn N)", "(from the start)" | Says what it is. Rename is one tap. | — |
| Safety copy before branching | None | The original is never changed. | — |
