# Plan: carry snapshots as changes in safety copies (#757)

## Outcome

Safety copies keep a campaign's snapshots as the device does since #564: the latest whole, each older one as its changes. So a copy grows with the campaign's turns rather than with their square. Files in this form import and restore to every snapshot they carry. Files of every earlier format still import.

## Approach

1. **Format 11** (`CampaignBundle.formatVersion`): a snapshot may keep `changes` and `changes_from` instead of `state`. The written version is the oldest that holds what the file has: 11 only when a snapshot keeps changes, otherwise 10 for a backup (`backupFormatVersion`) and 9 for an export. Older apps refuse 11 with the existing "newer version" message. There's no upgrade step, because older formats are whole.
2. **Reading** (`BundledCampaign._read`):
   - Each snapshot's shape is checked first (`state` an object; `changes` an object with a string `changes_from` and no `state`).
   - The chain is rebuilt with `wholeSnapshots` (in `snapshot_chain.dart`). A chain that can't be rebuilt is refused.
   - Each rebuilt state is checked by `_checkSnapshotState` (#556), as before.
   - The decoded bundle holds whole snapshots, so import, merge, Keep both, Duplicate (#563) and bringing back a safety copy are unchanged. The import already compacts them again when it saves.
3. **Writing** (`CampaignPorter.exportFile(compactSnapshots:)`): rebuilds the snapshots whole, as now, then `compactedSnapshots`.
4. **Safety copies** use `compactSnapshots: true`, with every snapshot when they fit, otherwise the latest 25 (as before).
5. **Docs:** `portable-bundle.md` (versions, import checks) and `data-model.md` (snapshots as changes).

## Tests

`client/test/snapshot_changes_bundle_test.dart`, on the 40-turn long fixture campaign:
- A safety copy's snapshots take about the latest state plus the changes. Format 11.
- A format-11 file imports into another device and restores to every snapshot, each matching the same restore on the original.
- A compact file reads back as the same whole snapshots as a whole one.
- Exports and backups stay whole, at formats 9 and 10.
- Damaged chains are refused: wrong `changes_from`, no whole state above, both `changes` and `state`, a rebuilt state that can't be read, and a newer format.

Earlier formats are covered by the existing upgrade fixture tests (`upgrade_fixtures_test.dart`, formats 1, 2 and 4–9).

## Decisions made without asking

| Question | Choice | Why | Revisit if |
|---|---|---|---|
| Should ordinary exports carry every snapshot again, as changes? | No. Exports and backups stay whole, at formats 9 and 10, with the latest 25 snapshots. | They go to other devices, whose app may be older and would refuse format 11. Safety copies never leave the device, so only they change. | Every device runs a build with #757. Then `exportFile(allSnapshots: true, compactSnapshots: true)` for exports is a small change, with the #552 tests updated. |
| Decode to whole or keep changes in memory? | Whole | The whole import path (ID renaming, merge, Keep both) works on whole snapshots and compacts on save. Memory is the same as before #757. | Very long campaigns run out of memory on import. |
