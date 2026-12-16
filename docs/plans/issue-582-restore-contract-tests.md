# Issue #582: test restore on real SQLite

## Problem

Restore is written twice. One copy is SQL in `local_database_io.dart`.
The other is over maps in the test double, `test/support/memory_database.dart`.
`listCampaignFields` and `campaignIdsOf` are also written twice. Many restore
tests run only on the test double, so they can pass while SQLite behaves
differently.

## Choice

The issue offers two ways to fix this. This change takes the second:
**test restore on SQLite**.

One shared restore in Dart would have to read rows outside the device
database's transaction, or add a transaction API to `LocalDatabaseApi`. Both
change how a working restore behaves, and either is riskier than the problem
it fixes. The rules that decide what a restore keeps are already shared Dart
in `local_database_api.dart`. The two copies differ only in the steps that
call those rules. A contract test catches any difference between those steps.

## What changes

- New `client/test/database_contract_test.dart`. Each case runs against the
  device database (sqflite_ffi, in isolated app storage) and against
  `MemoryDatabase`:
  - **Restore:**
    - later turns and snapshots go, and the kept snapshot is whole again (#564)
    - the engine state is put back: NPC, mechanical, outlines and facts
    - lore stays, and lore missing from the campaign comes back (#554)
    - journal entries of removed turns go, and so does the recap
    - a story summary covering removed turns goes, an earlier one stays, and
      failed attempts after the kept turns go (#500)
    - the player's pin choices stay (#554)
    - house rules come back unless the player changed them later (#670)
    - history and pending are cleared, while preferences stay (#555)
    - other campaigns are untouched, including a snapshot row of another
      campaign (#556)
    - restoring to 0 uses the start state only when it matches the first
      turn (#546)
    - places from play go, and links to them are repaired
  - **`listCampaignFields`:** sequence order, decoded values, missing fields
    left out, bad names refused.
  - **`campaignIdsOf`:** more IDs than one query takes, and unknown IDs.
  - **Comparison:** one test restores a five-turn campaign twice, on both
    databases, and compares every table and setting of it.
- Comments in both restore copies point to the contract test.

No app code changes behaviour.

## Evidence

- On main, the new suite passes on both databases (41 tests), so the copies
  agree today.
- Mutation check: 11 changes were made to the test double's restore, one at a
  time, and each one failed the suite. The changes were:
  - the recap is kept
  - later turns are kept
  - the kept snapshot is not made whole
  - failed summary attempts are kept
  - the journal is kept
  - lore is dropped
  - pins are lost
  - links are not repaired
  - settings are kept
  - house rules are not restored
  - another campaign's journal is deleted
- `pwsh tools/check.ps1` passes.
