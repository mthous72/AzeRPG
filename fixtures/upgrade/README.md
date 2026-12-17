# Upgrade fixtures

These fixtures hold data saved by earlier builds of AzeRPG. Tests upgrade it with the current build and check that it still loads, restores and plays.

| Folder | What it holds | Tested by |
|---|---|---|
| `client/` | Device databases, as SQLite files (`<commit>-schema-v<N>.sqlite3`) | `client/test/upgrade_fixtures_test.dart` |
| `bundles/` | Campaign exports (`<commit>-format-v<N>.azerpg.json`) | `client/test/upgrade_fixtures_test.dart` |

The name is the commit that wrote the fixture and the schema or format version it was written at.

Each fixture has a `.json` manifest beside it. The manifest records what the campaign held: its ID, title and characters, its turns, its snapshots and its outline versions. From client schema v4 it also records the engine state (`engine_state`): the outline versions, an NPC's goals, a character's hit points and the journal, both at the end and as each snapshot kept them. The tests compare the upgraded data with it.

Device databases are kept as SQLite files, not SQL. The client's schema version is stored in the file's `user_version`, which a SQL dump would lose.

## What the tests check

For each database, after the current build has opened and migrated it:

- the schema is at the current version;
- the campaign, its characters, turns and outlines load;
- on the device, the engine state loads, or is empty for a database from before schema v4;
- an earlier snapshot restores, with the engine state it kept;
- a new turn can be played.

For each export, the tests check that it imports with its turns and snapshots. From format 2 they also check that the engine state comes with it and that an earlier snapshot restores what it kept; a format 1 export must import with none.

## Adding fixtures for a release

Do this for each release candidate, so the next release is tested against the data it writes. Run from a checkout of the release candidate, and replace `<commit>` with its short commit hash:

```sh
cd client
FIXTURE_OUT=../fixtures/upgrade FIXTURE_LABEL=<commit> \
  flutter test test/upgrade_fixture_writer_test.dart
```

The writer names its own files. It builds a short campaign with the offline provider and uses no network. Commit the new files with the release. Never edit or regenerate an existing fixture: it stands for data that players already have.

## The fixtures so far

| Fixture | Written by |
|---|---|
| `client/944a6f7-schema-v2` | The client before recaps were stored (#101). |
| `client/b66c506-schema-v3` | The client at #237. |
| `client/1302d5b-schema-v4` | The client at #263, the first with engine state. The state changes after each turn, so each snapshot keeps something different. |
| `client/382ff6d-schema-v5` | The client at #374, the last before places were stored (#345). |
| `client/54f3514-schema-v6` | The client at #488, the last before story summaries were stored (#475). |
| `client/e8056a3-schema-v7` | The client at #475, the last before pinned facts were stored (#487). |
| `client/bce5841-schema-v8` | The client at #356, the last before lore facts were stored (#474). |
| `client/7bac756-schema-v9` | The client at #357, the last before older snapshots were kept as changes (#564). |
| `client/3150bc3-schema-v13` | The client at #587, the last before an NPC's memories moved into campaign facts (#600). Its NPC state keeps a memory more each turn (one hidden, the first important enough to pin), so each snapshot, kept as changes (#564), holds a different set; its manifest lists them (`npc_memory_ids`). Written with the writer changed to add them. |
| `bundles/6901e86-format-v1` | The first build with campaign export (#85). It exports the `944a6f7` campaign after upgrading it. |
| `bundles/b66c506-format-v1` | The client at #237. |
| `bundles/9066b8e-format-v2` | The client at #264, the first whose exports carry engine state. |
| `bundles/382ff6d-format-v4` | The client at #374, the last before exports carried places (#345). |
| `bundles/54f3514-format-v5` | The client at #488, the last before exports carried story summaries (#475). |
| `bundles/e8056a3-format-v6` | The client at #475, the last before exports carried pinned facts (#487). |
| `bundles/bce5841-format-v7` | The client at #356, the last before exports carried lore facts (#474). |
| `bundles/3150bc3-format-v9` | The same campaign exported by the client at #587, with the memories in its NPC state and in each snapshot's state. |
| `bundles/7bac756-format-v9` | The client at #357, the last before older snapshots were kept as changes on the device (#564). Exports still carry whole snapshots. |

Backend databases were also kept here until the backend was retired in #304 (ADR-010); they are in the git history before it. The older fixtures were written by checking out the commit and running the same steps through that build's own API. The client writer was copied into the older checkout to do this.
