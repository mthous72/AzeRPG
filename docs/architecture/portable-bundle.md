# Portable campaign bundle

A campaign bundle moves campaigns kept on one device (offline and direct modes) to another, for
example from Android to a desktop. **Resume campaign** exports one campaign, or all of them, and
imports a bundle. **Tools › Back up everything** writes a full backup, a bundle of the whole
device, and **Tools › Restore from backup** imports one, in simple mode too (#560; see
[Full backup](#full-backup-format-10)).

The code is in `client/lib/services/portable/`: `campaign_bundle.dart` reads and writes the format,
and `campaign_porter.dart` exports from and imports into the local database.

## File

A bundle is a UTF-8 JSON file named `<campaign-title>.azerpg.json`. It is written as canonical
JSON: object keys sorted, no whitespace. Files over 64 MiB are refused, and an export never
writes one (#552): when the file would be larger, the export stops with a message ("This campaign
is too large to export as a file that can be imported …", or for Export all "These campaigns are
… Export them one at a time.") and nothing is saved.

```json
{
  "checksum": "sha256:<hex>",
  "content": {
    "campaigns": [
      {
        "campaign": { "id": "...", "title": "...", "user_character_id": "...", "primary_npc_id": "...", "additional_npc_ids": [ "..." ], "character_copies": { "<character id>": { "id": "<character id>", "name": "...", "role": "npc" } }, "play_style": "rules", "campaign_type": "adventure", "content_limits": { "romance": true, "explicitness": "fade_to_black", "avoided_themes": [ "..." ], "handling": "steer" }, "prompt_settings": { } },
        "characters": [ { "id": "...", "name": "...", "role": "user", "provenance": { }, "extensions": { } } ],
        "turns": [ { "id": "...", "campaign_id": "...", "sequence": 1, "player_input": "...", "narration": "...", "recap": "..." } ],
        "snapshots": [ { "id": "...", "campaign_id": "...", "sequence": 1, "created_at": "...", "state": { } } ],
        "recap": { "summary": "...", "through_sequence": 1 },
        "engine_state": {
          "outlines": [ { "id": "<campaign>:1", "campaign_id": "...", "version": 1, "outline": { } } ],
          "npc_states": [ { "id": "<campaign>:<character>", "campaign_id": "...", "character_id": "...", "state": { } } ],
          "mechanical_states": [ { "id": "<campaign>:<character>", "campaign_id": "...", "character_id": "...", "state": { } } ],
          "journal_entries": [ { "id": "...", "campaign_id": "...", "turn_id": "...", "title": "...", "summary": "..." } ],
          "campaign_facts": [ { "id": "<campaign>:<fact>", "campaign_id": "...", "kind": "memory", "owner_id": "...", "record": { } } ],
          "locations": [ { "id": "<campaign>:<location>", "campaign_id": "...", "location": { } } ],
          "story_summaries": [ { "id": "<campaign>:story-summary", "campaign_id": "...", "summary": "...", "through_sequence": 30, "through_turn_id": "..." } ]
        }
      }
    ],
    "settings": { "default_campaign_prompt_settings_v2": { }, "custom_inference_providers": { "providers": [ { "id": "custom-ollama", "name": "Ollama", "base_url": "http://localhost:11434/v1", "needs_key": false, "models": [ "llama3.2" ] } ] } }
  },
  "database_schema": 7,
  "exported_at": "2026-12-09T12:00:00.000Z",
  "format": "azerpg-campaign-bundle",
  "format_version": 6
}
```

- **Rows** are the payloads stored in the local database, unchanged. Characters keep their
  provenance and extension data, and campaigns keep their own prompt settings.
- **Characters** are only those each campaign uses: its two characters and (format 4) its other
  NPCs, listed by ID in the campaign's `additional_npc_ids`. Other characters on the device are
  left out, and so is an ID in `additional_npc_ids` that no longer names a stored NPC.
  The cards they were extracted from (#785) are listed too: each member whose
  `extensions.source_card.id` names a card still on the device brings that card, which is not a
  member and is not added to `additional_npc_ids`. On import the link is rewritten to the card's
  imported ID, so a card imported under a new ID keeps its characters' links. The format version
  is unchanged: validation checks only the members, and an older app writes the extra card and
  keeps the link under its old ID, which is harmless.
- **`primary_npc_id`** may be absent: a campaign made from cards with no NPC has no primary NPC
  (#432), and then only its player character and any other NPCs are bundled. A campaign that
  names a primary NPC must include it. The format version is unchanged; an older app refuses
  such a bundle as "missing its primary NPC".
- **`relationship_standing`** may be on an `npc_states` row, beside its `state` (#1148): where the
  journal has the NPC's relationship. The format version is unchanged: an older app does not read
  it, and a file without it is played from the score.
- **`relationship_kind`** on a campaign and **`relationship_status`** on an `npc_states` row
  (#1146) are left out when none is set. The format version is unchanged: an older app does not
  read them. A kind this app does not know is refused.
- **`removed_commitments`** may be on a campaign (#1152): the promises the player removed. The format
  version is unchanged: an older app does not read it.
- **Turns** and **snapshots** are in sequence order. Characters are sorted by ID.
- **Snapshots** are each campaign's latest 25 (`CampaignPorter.exportedSnapshots`, #552); every
  turn is still exported. Each snapshot keeps a whole engine state, so all of a long campaign's
  snapshots grow with the square of its turns (about 0.47 × *n*² KB for *n* turns, so 64 MiB near 370 turns) and would make a file
  the import refuses. Older restore points stay on the exporting device, and the export message
  says so ("Older restore points stay on this device."). An import accepts snapshots that start
  at any turn, and Restore offers only those it has. A Merge keeps the device's own earlier
  snapshots; Replace keeps only the file's. Files written before #552 carry every snapshot and
  still import. The format version is unchanged.
- **`recap`** is null when none is stored. A missing recap is rebuilt from the turns when needed.
- **`engine_state`** (format 2) holds the rows of the engine's tables: every outline version,
  oldest first; each NPC's state and each character's mechanical state, sorted by ID; and the
  journal, oldest entry first; and (format 3) the campaign's memories, relationships and world
  facts, sorted by ID, with (format 7) each fact's pin state (#487) and (format 8) a lore fact's
  `lore` (#474); (format 5) its places; and
  (format 6) its story summary (#475), at most one row. A campaign with no engine state has empty lists. Each
  snapshot's `state` is the engine state it kept
  ([data-model.md](data-model.md#the-device-database)).
- **`settings`** holds the default campaign settings, without their `model_settings` since #510
  (the default models are a setting of this device; an import ignores a `model_settings` in
  them, so an older bundle that carries one still imports its tone, rules, instructions and
  boundaries), and, when the device has any, the player's
  custom providers (`custom_inference_providers`, #447): each one's ID (`custom-...`), name, base
  URL, whether it needs a key, and model IDs. Never their keys. The format version is unchanged:
  an older app ignores settings it does not know. An import adds the custom providers whose IDs
  are not on the device and keeps the device's own as they are; a damaged entry is skipped. A
  campaign whose custom provider is not on the device says so before its first turn.

### What is never exported

Data that belongs to the device stays there:

- the cached campaign list;
- conversation history and pending turns (`campaign_history_*`, `campaign_pending_*`);
- every provider's key (OpenRouter's, the paid providers', the catalog providers' and custom
  providers'), which is in secure storage, not the database;
- diagnostic logs;
- the default models (#510): the default campaign settings' `model_settings` (only a full backup
  carries them, #560), and each campaign's "Don't ask for this campaign" choice
  (`model_defaults_dismissed:*`);
- each campaign's director mode (`director_mode:*`) and the Advanced features switch, which
  only change what this device shows;
- each campaign's state from before its first turn (`campaign_start_state_*`, #546). An
  imported or restored campaign cannot undo its first turn, as one first played before #546
  cannot. A full backup leaves it out too: it is a setting, not a snapshot, and Undo reads
  only the setting.

An import ignores any other settings a file carries.

### Full backup (format 10)

**Tools › Back up everything** (#560) writes one file, `azerpg-backup-<yyyy-mm-dd>.azerpg.json`,
with everything on the device worth keeping (`CampaignPorter.backupFile`):

- every campaign, sorted by ID, each exported as above (latest 25 snapshots, #552);
- `characters`: every library character that none of those campaigns uses, sorted by ID;
- `settings`: the default campaign settings **with** their `model_settings` (the default models),
  the custom providers, the theme (`theme_mode`: `system`, `light` or `dark`) and the story text
  size (`story_text_size`: one of 80, 90, 100, 110, 125, 150, 175, 200), the default house rules,
  engine rules and new places choice (`default_house_rules`, `default_engine_rules`,
  `default_new_places`), the starred characters (`favorite_characters`, #787), and the read-aloud
  speed (`read_aloud_speed`: one of 75, 100, 125, 150) and toggle (`read_aloud_auto`: a
  boolean, #769). The read-aloud voice is not included: voices differ between devices. An app
  from before #769 ignores these two keys, as it does any setting it does not know.

Its `content` has `"backup": true`, and it is written as format 10. Never a key (keys are in
secure storage, which the backup never reads) and never per-device state: the settings are only
those listed, whatever else the device's settings table holds. The size check of an export applies:
a backup over 64 MiB is not saved, and says so ("Everything on this device is too large to back
up as one file that can be restored …"). A device with no campaigns still backs up its library
characters and settings.

**Tools › Restore from backup** imports the file as any bundle is imported (below): on a fresh
install nothing clashes, so every campaign goes in as it is; a campaign already on the device
gets the usual choice (Merge, Keep both, Replace). The library characters are added, except one
whose ID is already on the device, which is kept as it is there. The default campaign settings
(with the default models), the theme and the story text size are each saved only when the device
has none of its own, as the default settings always were; custom providers are added as for any
import. It always ends with "Add your provider keys on the Providers page." Restore also accepts
an ordinary campaign export, and Import on Resume campaign accepts a backup.

Only a backup is format 10. A campaign export holds nothing format 10 added, so it is still
written as format 9 (`CampaignBundle.campaignsFormatVersion`) and an app from before #560 still
imports it. An app from before #560 refuses a backup as made by a newer version, rather than
import its campaigns and drop its characters and settings without a word. A format 9 or older
file is never read as a backup: a `backup` or `characters` in its content is ignored.

### Verifying a bundle

`checksum` is the SHA-256 of the canonical encoding of `content`. Exporting the same campaigns
twice gives the same `content` and checksum. Only `exported_at` changes. To verify a file:

1. Re-encode `content` canonically.
2. Hash the result with SHA-256.
3. Compare the hash with `checksum`.

A file whose checksum does not match was damaged or edited, and an import refuses it.

## Versions

`format_version` is the bundle format: the oldest that holds what the file has. A file with
portraits is 14 (#1365); a file with a campaign that has chosen read-aloud voices is 13 (#772); a file with a
game master story is 12 (#779), so an app from before it refuses the file as a newer one instead of
reading a campaign with no player character as damaged. A file whose
snapshots keep only their changes is 11 (#757); otherwise a full backup is 10 and a campaign
export 9 (#560). Only safety copies are written as 11: an export or a backup may go to another
device, whose app may be older, so its snapshots stay whole. A file from a newer version is refused with a request to update the app. An older version is brought up to date before it is checked, with one
step in `CampaignBundle.upgrade` for each format change.

| Version | Change |
| --- | --- |
| 1 | Campaign, characters, turns, snapshots, recap and default settings. |
| 2 | Adds `engine_state` to each campaign. |
| 3 | Adds `campaign_facts` to each campaign's `engine_state`. |
| 4 | Adds each campaign's other NPCs: `additional_npc_ids` and their characters. |
| 5 | Adds `locations` to each campaign's `engine_state`: every place, whatever its source. |
| 6 | Adds `story_summaries` to each campaign's `engine_state`: its story summary, if any. |
| 7 | Adds pin state to campaign fact rows: `pinned` and `pinned_at`, `player_unpinned` (#487). |
| 8 | Adds `lore` to world fact rows copied from a lorebook entry: `source`, `entry`, `keys`, `character_id` (#474). |
| 9 | Adds each campaign's own copies of its characters, `character_copies` on the campaign row (#515). |
| 10 | The full backup (#560): `backup`, the library `characters`, and in `settings` the default models, `theme_mode` and `story_text_size`. Only a backup is written as 10. |
| 11 | Snapshots as changes (#757): all but each campaign's latest snapshot may keep `changes` and `changes_from` instead of `state`, as the device keeps them (see [Snapshots as changes](data-model.md#snapshots-as-changes)). Only safety copies are written as 11, with every snapshot when they fit; nothing is upgraded for older versions, whose snapshots are whole. |
| 12 | Game master stories (#779, [ADR-018](../decisions/ADR-018-game-master-stories.md)): a campaign may have `story_kind: "game_master"` and no `user_character_id`. A player story must have one, a game master story must not. It plays Story (no dice) or, from #784, D&D 5e, as an adventure or, from #783, a relationship between two of its NPCs (`relationship_partner_id`). Only a file with a game master story is written as 12. |
| 13 | Read-aloud voices (#772): a campaign row may have `read_aloud_voices`, `{<speaker>: {<provider>: {name, locale}}}` where the speaker is `narrator` or a character ID and the provider is `device`, `gemini`, `elevenlabs`, `server` or `kokoro`. Only the player's overrides are kept; an unknown shape is dropped on import, never the campaign. Only a file with a campaign that has voices is written as 13. |
| 14 | Portraits (#1365, [ADR-028](../decisions/ADR-028-character-portraits.md)): `portraits`, `{<SHA-256>: <base64 JPEG>}`, the images that cards name in `extensions.azerpg_portrait`. One that is not a JPEG of at most 512 KB and 512 by 768 pixels under its own hash is dropped on import, never the campaign. Left out when the file would be too large to import with them. Only a file with portraits is written as 14; safety copies name theirs and do not hold them. |

An NPC's memories (#600) are `campaign_facts` rows owned by the NPC, no longer part of its row in
`engine_state.npc_states`. This was added without a new format version: a file written now is read
by every earlier version, which shows the memories as facts. A file written before schema 14, in
any format, still keeps them in `state.memories` of its NPC states and in its snapshots' NPC
states; decoding moves them into `campaign_facts` (`moveNpcMemories`), keeping their IDs,
visibility, importance and times, in the campaign and in each snapshot, so they import and restore
as facts. Both the campaigns-only and the full-backup formats are read this way.

A character's chosen places (#356) travel in its row, at `extensions.lorebook_review`, and the
places copied from them into a campaign travel in its `engine_state.locations`, so no format
change was needed. Its lore entries (#474) travel in the same review; the lore facts copied from
them do need format 8, because a build that writes format 7 would import a fact row and drop its
`lore`. A format 7 or older file has no lore: its world facts import as story facts and nothing is
added. A fact row's `lore` must be readable (`CampaignFact.read`), or the file is refused with
`has campaign facts that cannot be read.` A new copy gives `lore.character_id` the copied
character's new ID with the other IDs.

A campaign's own copies of its characters (#515, ADR-016) travel on its campaign row, under
`character_copies`: `{<character id>: <card>}`, made when a character is edited in that campaign.
Only the copies of the characters the bundle carries are exported (a removed other NPC's copy
stays on the device), and a campaign with none has no `character_copies` key. A format 8 or older
file imports with no copies, and a build that writes format 8 refuses a format 9 file, so copies
are never kept under the wrong IDs. Each copy must name one of the campaign's characters (its
player character, primary NPC or a listed other NPC), with that character's ID as its `id` and the
same role, or the file is refused with `has character copies that cannot be read.` An import that
gives a character a new ID (a new copy, or a character that differs from the device's) renames its
copy too, key and `id`. A merge that adds turns takes the file's copies, and keeps the device's
for the characters the file has none for (see "A merge's campaign row" below).

A format 1 file still imports. Its campaigns have no `engine_state` and are read as having none,
which is what they had on the device that exported them. A build that writes format 1 refuses a
format 2 file and asks for an update. A format 2 file imports with no campaign facts, as it had
none, and a build that writes format 2 refuses a format 3 file, so facts are never dropped
without a word. A format 3 file imports with no other NPCs, and a build that writes format 3
refuses a format 4 file, which it would import with other NPCs that name the wrong characters.
Each ID in `additional_npc_ids` must be one of the campaign's characters, an NPC, and neither of
its two main characters; an import that gives a character a new ID gives the list the new ID.
A format 4 file imports with no places, as it had none, and a build that writes format 4 refuses
a format 5 file, so places are never dropped without a word. Each place must be one the engine
reads, stored under its own ID, and a campaign's places must fit together (ADR-011): a parent or
route to a place the file does not have is refused.
A format 5 file imports with no story summary, as it had none; the next due turn writes one. A
story summary row must belong to the campaign, have the ID `<campaign>:story-summary` and a
summary that is not empty, and name a turn the file has: `through_sequence` from 1 to the number of
turns, and `through_turn_id` that turn's ID. A file with more than one is refused. A new copy
renames the row and its turn ID with the rest; a merge that adds turns takes the file's summary,
and keeps the device's when the file has none. The failed summary attempts a device keeps (#500,
`failures` and `last_attempt_sequence`) are not exported: the row carries the summary only, and a
campaign with failed attempts but no summary exports none. An imported campaign starts with no
failed attempts.
A campaign's `play_style`, when present, must be `rules` or `narrative`; one with none is played
with rules. It was added without a new format version: a build from before play styles imports a
Narrative campaign and plays it with rules, and loses nothing it stores.
A campaign's `content_limits`, when present, must be an object whose `romance` is a boolean,
`explicitness` is `fade_to_black` or `suggestive`, `handling` is `steer` or `step_out`, and
`avoided_themes` is a list of at most 12 strings of at most 80 characters, and `explicit_mode`
(#676) is a boolean, and `heat` (#698) is `sensual`, `explicit` or `intense`; each field may be left out. `explicit_mode` is written only while on, and `heat` only while it is on and not `explicit`. An
import keeps it on only on a device that has had Explicit mode's 18+ confirmation, and a build
from before it ignores it, playing the campaign with its other limits. It was also added without a new format version: a build from before content limits
ignores them, so its turns carry only the content boundaries.

A campaign's `campaign_type`, when present, must be `adventure` or `relationship`; one with none is
an adventure. It was added the same way, without a new format version.

A campaign's `house_rules` (#670), when present, must be a string; the app keeps at most 2,000
characters of it. A campaign with none has no key. A snapshot's `state` may hold the house rules its
turn was played under in `house_rules`, left out when there were none. Both were added without a new
format version: a build from before house rules ignores them. A backup also carries the default
house rules in the `default_house_rules` setting (a string), restored like the theme only where the
device has none.

A campaign's `engine_rules` (#670, part 2), when present, must be an object: the D&D 5e engine rules
that differ from the defaults, such as `{"armor_stealth_disadvantage": false, "dc_adjustment": 2}`.
A campaign on the default rules has no key. Within it, unknown keys and values of the wrong type are
ignored and `dc_adjustment` is kept within -5 to +5. A snapshot's `state` may hold them in
`engine_rules` likewise, left out for the defaults. A turn's `rule_check` outcome payload may list
the engine rules that changed its check in `house_rules` (strings). All were added without a new
format version: a build from before engine rules ignores them.

A campaign's `prompt_settings.model_settings` may name a `provider` and per-task choices
(`tasks.checks`, `tasks.outline`, `tasks.characters`, each `{provider, model}`) since #446, and so may the default
settings. They were added the same way: an export without `provider` is an OpenRouter campaign,
and OpenRouter choices are still written without it. An older app imports such a campaign and
plays it on OpenRouter, where another provider's model ID may not exist.

Since #448 `model_settings` may also hold a `backup` (`{provider, model}`) for story turns, added
the same way and left out when there is none. An older app ignores it and plays on the campaign's
own provider alone.

Since #508 a `provider` (or a task's or the backup's) may be a built-in paid provider:
`anthropic`, `openai` or `xai`. The bundle carries only the ID, never the key, which stays in the
device's secure storage. An app before #508 imports such a campaign and, before its first turn,
says it names a provider AzeRPG does not know (`provider_unknown`).

The importer also reads content from older databases:

- **Database schema 2:** campaigns without a stored recap are accepted.
- **Settings saved before #159:** default settings under `default_campaign_prompt_settings` are
  converted. Model settings that equal the old defaults become unset.

`database_schema` records the schema of the database that exported the file, for diagnosis.

## Import

An import runs in three steps. Nothing is written until the last one.

1. **Check.** The whole file is read and checked: its format, version and checksum, and every
   campaign. Each campaign needs:
   - an ID and a title;
   - both characters, each with a name and its expected role;
   - turns numbered 1 to *n*, each belonging to the campaign;
   - snapshots and a recap only of turns the campaign has, at most one snapshot per turn; a
     snapshot of sequence 0 holds the state from before the first turn (#546);
   - engine state whose rows belong to the campaign and hold models the engine can read, with
     journal entries only of turns the campaign has;
   - in each snapshot, a `state` checked with the same reader as the engine state (#556): every
     row belongs to the campaign and is readable. A snapshot with no `state`, from before
     database schema v4, holds none. A snapshot with `changes` (format 11, #757) has a string
     `changes_from` and no `state`; each state is first rebuilt from the latest down, and a
     chain whose changes name a snapshot that is not the next one, or have no whole state above
     them, is refused. Once checked, the file's snapshots are read whole, so an import, a merge
     and bringing back a safety copy treat them as before.

   A file with any problem is refused, and the first problems are named.
2. **Plan.** Each campaign is compared with this device. A campaign already here needs a choice:

   | Choice | Effect | Offered |
   | --- | --- | --- |
   | Merge | Adds the imported turns, snapshots and recap that come after the device's turns, and saves the imported engine state over the device's. It takes the file's other NPCs and character copies; the device's other campaign details and its saved characters are kept (see "A merge's campaign row" below). A merge that adds no turns changes nothing. | Only when the device's turns are the first turns of the import (same IDs, in order) |
   | Keep both | Imports a separate copy, titled "… (imported)", with new IDs for the campaign, characters, turns, snapshots and journal entries | Always |
   | Replace | Deletes the device's turns, snapshots, recap and engine state for the campaign, then saves the imported campaign, characters and rows | Always |

   Merge is suggested when it is offered, and Keep both otherwise.

   **A merge's campaign row (#553).** Merge is offered only when the file is the later story, but
   the device may have changed the campaign since, for example renamed it or changed its model
   settings or play style. A merge that adds turns therefore keeps the device's row, except:

   - `additional_npc_ids`: the file's list, then any NPC only the device lists, up to the NPC
     limit (`maxCampaignNpcs`, 6). Over the limit, the file's NPCs come first. An NPC removed on
     the other device is not removed here: a removal cannot be told from an NPC never added.
   - `character_copies`: the file's copy of each character it has one for, and the device's copy
     of the rest.

   A merge that adds no turns keeps the device's row as it is.
3. **Apply.** All writes run in one database transaction (`LocalDatabaseApi.applyChanges`). If any
   write fails, none are kept.

### Rules that protect the device's data

- Before a Replace, the replaced campaigns are kept as a safety copy (#562): see "Safety copies"
  below.
- A character whose ID is already on the device with different content is imported under a new
  ID. Only Replace overwrites it.
- A turn or snapshot ID that another campaign on the device already uses is given a new ID.
- A journal entry ID that another campaign on the device already uses is given a new ID.
- A restore skips any row in the snapshot's state that belongs to another campaign, and logs
  only its table and count (`snapshot_rows_skipped`, #556). An import refuses such a snapshot,
  so only a damaged database can hold one.
- Engine state names its campaign, its characters and its turns. Whenever an import gives one of
  those a new ID, the engine state and the state kept in each snapshot are rewritten to match, so
  a copy never points at the campaign it was copied from.
- The default campaign settings are imported only when the device has none, and never their
  `model_settings` (#510): an export leaves them out, and an import drops them from an older
  bundle. A full backup's are restored with them (#560), still only on a device with none.
- A campaign's `prompt_settings`, its model settings included, travel with the campaign row: Replace and Keep both bring the exported ones, and Merge keeps the device's, as it keeps every
  campaign field but its other NPCs and character copies (#553).

## Safety copies

Before a campaign is deleted, restored to a snapshot, or replaced by an import, a safety copy of
it is kept (#562; `SafetyCopies`, `lib/services/portable/safety_copies.dart`), so **Safety
copies** in the campaign list can bring it back.

- A copy is a campaign bundle made by `CampaignPorter.exportFile`, so it holds everything an
  export holds, by construction. It has every snapshot when the file fits the import limit, and
  the latest 25 otherwise. With it goes the campaign's state from before its first turn (#546,
  `CampaignStartState`), which an export leaves out. A copy that cannot be decoded is never kept.
- It is kept in the device database as settings: `safety_copies` lists the copies, and
  `safety_copy_<id>` holds each one. No export, backup or other file reads those keys, so a copy
  never leaves the device.
- A delete's copy is saved in the same transaction as the delete. A restore's and an import's
  are saved just before it; one left by a failed action is harmless.
- Copies are kept for 7 days, at most 10, and at most 200 MB together; past any limit the oldest
  go first, the newest is always kept.
- **Bring back** imports the copy: a campaign not on the device is added with its own IDs; one
  that is (after a restore or a replace) is replaced, after a safety copy of it is kept. The copy
  brought back is then deleted.
- When a copy cannot be made (a campaign too large to export, or one missing a character),
  nothing is changed, and the player is asked whether to go on without one.

## Platforms

| Platform | Export | Import |
| --- | --- | --- |
| Android | The system "save to" document picker (Files, Drive, and other providers) | The system file picker |
| Windows, Linux | Native save dialog | Native open dialog |

Android's share sheet is not used. The saved file can be shared from the Files app.
