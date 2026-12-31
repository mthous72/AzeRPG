# Data Model

Durable entities:

- Campaign and campaign settings (including content boundaries)
- Normalized character
- NPC state
- Relationship
- World fact
- Act
- Scene
- Beat
- Turn
- Memory
- Journal entry
- Snapshot
- Location

Narrative state, mechanical state, campaign structure, and private director state must remain distinguishable. Model-generated updates are proposals; the engine validates and applies them explicitly.

A campaign's entities live where the campaign is stored ([ADR-009](../decisions/ADR-009-engine-on-device.md)):
in the device's SQLite database on Android and desktop. The device database keeps acts, scenes, beats, NPC state, mechanical state and journal
entries beside turns and snapshots, and the portable bundle carries them, so a campaign moves
between devices with its engine state.

## The device database

The device database (`client/lib/services/local_database_io.dart`) is at schema version 17. Every
table but `settings` and `schema_meta` holds one JSON `payload` per row, with an `id` and an
`updated_at`; the tables of a campaign's own rows also have an indexed `campaign_id`.

| Table | One row per | Since |
|---|---|---|
| `characters`, `campaigns`, `turns`, `settings` | character, campaign, turn, setting. A campaign row's `primary_npc_id` may be absent: a campaign made from cards with no NPC has no primary NPC (#432), and the engine's `Campaign.primary_npc_id` is then null. A campaign row may list its other NPCs, by character ID, in `additional_npc_ids`, holds its play style, `rules` or `narrative`, in `play_style`, and its type, `adventure` or `relationship`, in `campaign_type` (all device only; the engine's `Campaign` has only its two characters and neither a play style nor a type; a row with no `play_style` is played with rules, and one with no `campaign_type` is an adventure). It may also hold its structured content limits in `content_limits` (device only; a row with none has only the adults-only rule), its house rules in `house_rules` (#670, device only; a row with none plays its style as written), its D&D 5e engine rules in `engine_rules` (#670, device only: only the rules that differ from the defaults; a row with none plays by the 5e rules), its read-aloud voice overrides in `read_aloud_voices` (#772, device only, no schema change: `{<speaker>: {<provider>: {name, locale}}}`, `narrator` or a character ID; absent means every voice is automatic), and its own copies of its characters in `character_copies` (#515, device only, ADR-016): `{<character id>: <card>}`, made when a character is edited in that campaign; every campaign-scoped card read returns the copy when there is one, else the `characters` row, which an edit never writes | v1 |
| `snapshots` | restore point, one per turn; from v10 all but a campaign's latest keep only their changes (see [Snapshots as changes](#snapshots-as-changes)) | v2 |
| `recaps` | campaign: its latest recap | v3 |
| `outlines` | outline version: `{id, campaign_id, version, outline}` | v4 |
| `npc_states` | NPC in a campaign: `{id, campaign_id, character_id, state}`, and `relationship_standing` when the journal follows their relationship (#1148) and `relationship_status` when one is set (#1146) | v4 |
| `mechanical_states` | character in a campaign: `{id, campaign_id, character_id, state}`. Written by the first turn that changes the character's hit points or conditions; until then the character's card holds the starting state. From #515 a turn reads the campaign card's sheet values with the row's current hit points, conditions, audit history and inventory (`campaignMechanicalState`, ADR-016); from v12 the resources are the card's maximums, and the row keeps what was spent. From v11 a dying player character's `state` also has `death_save_successes` and `death_save_failures` (0-3, #568); a character who is not dying has neither key, so rows are as before. From v12 it also has `resources_spent` (resource key → count) and `hit_dice_spent` once the story spends any (#569); neither key is there until then | v4 |
| `journal_entries` | journal entry, which names its turn | v4 |
| `campaign_facts` | memory, relationship or world fact: `{id, campaign_id, kind, owner_id, record}`, and from v8 its pin state when it has one: `pinned` and `pinned_at` when pinned, `player_unpinned` when the player unpinned it (#487); from v9 a world fact copied from a lorebook entry has `lore` (#474) | v5 |
| `locations` | place: `{id, campaign_id, location}` (see [Locations](#locations)) | v6 |
| `story_summaries` | campaign: its story summary (#475), `{id, campaign_id, summary, through_sequence, through_turn_id}`, whose `id` is `<campaign>:story-summary`; the summary covers the turns up to the one at `through_sequence`, whose ID is `through_turn_id`. After failed attempts it also has `failures` and `last_attempt_sequence` (#500; no schema change); a campaign with failed attempts and no summary has a row with an empty `summary`, `through_sequence` 0 and `through_turn_id` `""`, which the prompt ignores | v7 |

The v4 tables hold the engine's own models (`OutlineDraft`, `NPCState`, `MechanicalState`,
`JournalEntry`). `EngineStateStore` (`client/lib/services/engine_state_store.dart`) writes them and
validates what it reads. An outline holds its acts, scenes and beats, and each version is a row,
so the outline's history is kept. The latest version whose `review_status` is `accepted` is the
one the campaign is played by, and it records where the campaign is: the beat whose status is
`active`, which its scene names in `active_beat_id`. A scene's `location_id` names the place the
outline sets it at (#352), or is null; an ID that names no stored place reads as no place.

### Setting keys

The `settings` table holds these keys, besides the ones described elsewhere on this page. Unless a
full backup or an export carries them (see [Portable bundle](portable-bundle.md)), they stay on
the device. Provider keys and provider setup values are not here: they are in secure storage.

| Keys | Hold |
|---|---|
| `default_campaign_prompt_settings_v2`, `default_house_rules`, `default_engine_rules`, `default_new_places` | Defaults for new campaigns (`default_campaign_prompt_settings` is the pre-#159 form) |
| `custom_inference_providers`, `my_providers`, `openrouter_models`, `refuses_explicit` | Custom providers, the providers listed, the kept model list, models that refused an Explicit turn |
| `advanced_features`, `startup_mode`, `theme_mode`, `story_text_size`, `places_last_view`, `favorite_characters` | How the app looks and opens |
| `read_aloud_voice`, `read_aloud_speed`, `read_aloud_auto`, `read_aloud_provider`, `read_aloud_cloud_voices`, `read_aloud_cloud_confirmed`, `read_aloud_kokoro_voice`, `read_aloud_speech_server` | Read aloud |
| `meaning_memory`, `meaning_memory_offer_dismissed` | The memory model |
| `update_check_automatic`, `update_check_last`, `update_check_skipped_tag`, `whats_new_seen_version`, `whats_new_card`, `new_dots_pending`, `coach_marks_pending`, `starter_quests_shown` | Update checks and first-use notices |
| `explicit_mode_adult_confirmed`, `usage_log_enabled`, `crash_reports`, `turn_events`, `reply_reports`, `sx5_framework`, `safety_copies`, `safety_copy_<id>`, `duplicate_characters_removed`, `hidden_characters` | Confirmations, local records and caches |
| `campaign_history_<id>`, `campaign_pending_<id>`, `director_mode:<id>`, `npc_intent:<id>`, `encounters:<id>`, `encounter_request:<id>`, `model_defaults_dismissed:<id>`, `campaign_start_state_<id>` | Per campaign, declared in `campaign_setting_keys.dart` |

Deleting a campaign (#413, `CampaignDeleter` in
`client/lib/services/campaigns/campaign_deleter.dart`) removes its `campaigns` row, its rows in
every table with a `campaign_id` (`turns`, `snapshots`, `recaps` and the engine tables) and its
per-campaign settings (the last row above) in one `applyChanges` transaction: all of it, or, if that fails, none.
Its characters are kept, because other campaigns may use them; its own copies of them
(`character_copies`, #515) go with its campaign row.

A character the player deletes while a campaign uses it keeps its `characters` row, as the campaign and its export read it. Its ID goes
into `hidden_characters` (`HiddenCharacters` in `client/lib/services/characters/hidden_characters.dart`), and the library, the pickers
and the same-name check leave it out. The row is deleted once no campaign uses it: when a campaign is deleted, when an NPC leaves one,
or at the next start. No export or backup carries the list, so a restored character is in the library again.

A `campaign_facts` row holds one of the engine's `Memory`, `Relationship` or `WorldFact` models in
`record`, with its `kind` (`memory`, `relationship` or `world_fact`) and the character it belongs
to in `owner_id`: the character who remembers a memory, the subject of a relationship, and null
for a world fact. Its `id` is `<campaign>:<record id>`. A relationship between two characters
is one row, which later turns update. Facts are campaign-level, so they can belong to any
character or to the world. The primary NPC's memories are facts it owns (#600): its own
`NPCState` keeps no memory (`memories` is read only to upgrade older rows), and keeps its
relationship records and world facts as before. A row that cannot be read is left out when facts are read.

A turn row holds its `sequence`, `player_input`, `narration` and `recap`. A turn played since #266
also holds what the engine recorded for it: `proposed_updates` (the model's proposals, each with
an `id`), `applied_update_ids` (those the engine applied: NPC state, beat, mechanical change, fact and location proposals) and
`created_at`. A turn that
applies a proposal writes the NPC's `npc_states` row in the same transaction.

A turn played since #347 may also hold `location_id`: the ID of the place it ended at. A turn with
no move copies the last turn's place, so the campaign's current place is the latest turn's. A
restore rolls it back with the turn. It needs no schema or bundle change: the turn payload is
open JSON, and bundles carry it as it is. A turn saved before #347 has no `location_id`.

Every turn played on the device also writes a `journal_entries` row in that transaction: the
turn's journal entry, which names the turn and the act, scene and beat the campaign was at
(see [Journal on the device](../features/play-and-story.md#journal-on-the-device)). A turn saved
before that has no entry.

A snapshot keeps the engine state as its turn left it, in `state`: the latest outline
(`outline`), the approved outline when it is an earlier version (`approved_outline`), every
NPC and mechanical state row, and every campaign fact (`campaign_facts`). A direct turn that finishes a beat writes the approved outline's
row in the turn's own transaction, so the snapshot holds the outline as that turn left it. Restoring a snapshot removes the later turns, their snapshots and
journal entries, and the outline versions made since, and puts the kept rows back. A snapshot
taken before v4 has no `state`: the campaign had no engine state then, so restoring it clears
the engine state. Migrating from v3 adds the tables and changes no existing row. Likewise a
snapshot taken before v5 has no `campaign_facts`, and restoring it clears the campaign's facts;
migrating from v4 adds the empty `campaign_facts` table.

A snapshot keeps only the places from play (`locations`, those whose `source` is `play`), and a
restore rolls back only those: it removes the campaign's places from play, puts back the ones the
snapshot kept, as they were, and leaves places from anywhere else as they are. A place added by
hand, imported, or kept from "Build map from the story so far" is never deleted by a restore. A
place that is kept but whose parent or link target the restore removed loses that parent or link,
so the places still fit together. A snapshot taken before v6 has no `locations`: restoring it
removes the places from play and keeps the rest. Migrating from v5 adds the empty `locations`
table. A hand edit (#351) takes the places it removes, or makes the player's, out of every
snapshot of the campaign, so no restore undoes it.

Saving a campaign's first turn also saves the engine state from before it, in the setting
`campaign_start_state_<id>` (#546, `CampaignStartState`): `{turn_id, created_at, state}`, with
`state` as a snapshot's and `turn_id` the first turn's ID. A restore to sequence 0, which has no
snapshot, puts that state back when `turn_id` names the campaign's current first turn; otherwise
it clears the engine state as before. It is a setting rather than a sequence-0 row of `snapshots`
because the portable bundle requires every snapshot to belong to a turn, so it is not exported:
an imported campaign, like one whose first turn was played before #546, cannot undo its first
turn. It needs no schema change.

Undo on the play screen (#546) restores to the snapshot before the latest turn (or to the start
state for the first turn), then rebuilds the recap from the turns left. Regenerate is Undo, then
the same action played again with a new turn ID; a check is decided and rolled again.

### Death saves

From v11 (#568) a player character at 0 hit points in a D&D 5e campaign is dying (`client/lib/engine/src/death_saves.dart`). A fall to 0 starts `death_save_successes` and `death_save_failures` at 0 on their mechanical state. At the start of each of the player's turns the engine rolls a d20 seeded by the turn (`deathSaveSeed`): 10 or more is a success, 1 two failures, 20 one hit point back. The third success adds the condition `stable`, the third failure `dead` (engine source, in the audit history), and either clears the counts. Damage at 0 is a failure, and massive damage kills; healing clears the counts and `stable` with `unconscious`. The save is shown before the narration, told to the model in the system message ahead of any check, and kept on the turn as an outcome of kind `death_save` whose payload has its `summary`. Story (no dice) campaigns roll none. Migrating from v10 changes no row.

### Resources and rests

From v12 (#569) the card's `mechanical.resources` (spell slots as `spell_slots_1`…`spell_slots_9`, and class resources) and `hit_dice` (such as `3d8`) are maximums, and the story keeps only what it spent, in `resources_spent` and `hit_dice_spent` (`client/lib/engine/src/rests.dart`). `resources` is no longer one of the story's keys, so a level-up's new slots reach play. Through `mechanical_change`, the model proposes `resource_spent` and `resource_restored` (with `resource` and `amount`), `short_rest` (its `amount` the hit dice to spend) and `long_rest`. A short rest rolls the hit dice seeded by the turn (`hitDiceSeed`), each die plus the Constitution modifier and at least 1, and restores Pact Magic slots. A long rest restores hit points, hit dice and every resource; it is refused at 0 hit points. Healing from a rest is recorded in the audit history as `healing`; spending is not, because `change_type` is the backend's frozen enum, and is kept on the turn's outcomes instead. With several die sizes (#872, ADR-021 point 7) `hit_dice` is `3d10+2d6` and what was spent is `hit_dice_d<size>` in `resources_spent` (their maximums are `hit_dice_d<size>` in `resources`); `hit_dice_spent` is then unused. `short_rest` may name a size with `hit_die` (`6` or `"d6"`); without it the largest die left is spent first. A short rest restores the `pact_slots_<n>` keys by prefix (a one-class Warlock sheet, which keeps `spell_slots_<n>`, restores those), never the pooled `spell_slots_<n>` of a multiclass sheet; a long rest restores both. A build before #872 reads `3d10+2d6` as no hit dice, and a one-size `3d8` as before. Migrating from v11 changes no row.

A bard's uses of Bardic Inspiration are the resource `bardic_inspiration` (#1086). It is worked out from the sheet whenever the card is read, so a card saved without it has it in play. A die someone has given a character is in their row's `state` as `held_bonuses`, a list of `{source, die, from, ends}`; the key is absent while they hold none. `ends` is `hour`: any short or long rest in the campaign ends it, and so does a `mechanical_change` of `bonus_ended`. The engine gives and rolls the dice before the narration (`client/lib/engine/src/held_bonuses.dart`).

The spell a character concentrates on is in their row's `state` as `concentration` (#1134): `spell`, `since` (the turn it was cast), and either `turns` (those it has left, for a spell of a minute) or `until` (the story minute it ends at). `rolled` is true when the engine rolled its targets' saves, and then the spell ends once it holds nobody. The key is absent while they hold none. It is set from `casts` in the reply to the check decision, before that turn's rolls, and the slot is spent then (`client/lib/engine/src/concentration.dart`). When it ends, so do the conditions whose `from` names the spell, or its caster in the turn it was cast.

What a character has put on or taken off in the story is in their row's `state` as `gear_worn`, a map of item name (lower case) to `true` or `false`, the latest last; the key is absent while the story has changed nothing. The sheet's `equipped` flags are never written by a turn, and hold for every item not in the map. `wornSheet` (`client/lib/engine/src/worn_gear.dart`) puts the two together, and armor class, disadvantage on Stealth, the weapon of an attack, the prompt's Sheet line and the Characters view all read it. The changes come from `gear` in the reply to the check decision, applied before that turn's rolls, and from the story's `mechanical_change` of `item_equipped` or `item_unequipped`. When the player changes an item's `equipped` on the campaign's card, the map's entry for it is dropped. How long armor takes to put on or take off (SRD 5.2.1, `equipment.md`) is not enforced.

A character's mechanical state also keeps `attuned`, the names of the magic items it is attuned to (three at most), and `charges_spent`, the charges used of each item that has them (#1135). Both are device only and absent when empty.

### Promises and plans

A relationship campaign's promises (#1152) are kept on the turns as an outcome of kind `commitments` (`client/lib/engine/src/commitments.dart`). Its payload has `made` and `moved`, lists of `{number, by, to, what, due_day, due_time}` (the last two left out when no time was agreed), and `kept` and `broken`, lists of numbers. `savedCommitments` puts the turns' changes together. What the player removed is on the campaign's row as `removed_commitments`, a list of `{number, what}`; it is left out when nothing was removed.

### How things stand

Where people and things are, and what lasting condition they are in, with or without a card, is kept on the turns as an outcome of kind `standing` (`client/lib/engine/src/standing.dart`), as hazards and locks are. Its payload's `changed` lists what that turn learned: `name`, `kind` (`person` or `thing`), and, when there is something to say, `where`, `state` and `was` (the name it was recorded under before). `savedStanding` puts the turns' changes together, so Undo, restore and export need nothing of their own, and no row changes. A change replaces the record's condition, and its place when it gives one. The changes come from `standing` in the reply to the check decision, about the narration **before** that turn; with no such reply, from the story's own `standing` proposals. At most 8 are kept a turn. The app drops an entry about the player character, one whose name the narration never used, and one that tells of an armed hazard or a hidden secret the narration did not (ADR-006).

Each record also keeps the place the story was at when it told it, read from the turns, not saved. A kept lock has the place it was set at, and is also listed where its box is now, by these records (`featuresNow` in `client/lib/engine/src/moved_locks.dart`). Nothing of that is saved.

### What a check was against

The `rule_check` outcome of a narrative check may have `obstacle` in its payload: `name`, `difficulty` and, when the difficulty is another than before, `changed` with the reason. A later check against the same obstacle rolls at the kept difficulty unless the check decision says what changed about it (`client/lib/engine/src/kept_difficulty.dart`). This is AzeRPG's own rule. It is absent for a trap, hazard, lock or secret, which keep a difficulty of their own, in a fight, and when the model did not say.

### Snapshots as changes

From v10 (#564) a campaign keeps one whole engine state, in its latest snapshot's `state`. Each
older snapshot keeps instead `changes`, what turns the state of the snapshot after it back into
its own, and `changes_from`, that snapshot's ID; snapshots are ordered by `sequence`, then by ID
(`client/lib/services/snapshot_chain.dart`). So the snapshots grow by one change a turn, not by a
whole state: on the 40-turn long fixture campaign about 40 KB instead of 740 KB. `changes` has:

- `rows`: for `npc_states`, `mechanical_states`, `campaign_facts` and `locations`, the rows to
  `put` back (whole) and the IDs to `remove`; the result is in ID order, as a snapshot is taken;
- `set`: any other key whose value differs, such as `outline` or `house_rules`, with its older
  value, and a row list that is not in ID order;
- `unset`: keys the older state does not have.

Saving a turn writes its snapshot whole and rewrites the one before as changes, in the same
transaction. Changes are written only when applying them gives the older state back exactly;
otherwise that snapshot stays whole. A whole snapshot starts the chain again, so a campaign may
have several: an import writes a file's snapshots and keeps all but its latest as changes, and a
merge adds them after the device's own latest, which stays whole. A snapshot with neither
`state` nor `changes` holds no state, as before v4.

A restore rebuilds the snapshot it keeps from the latest down, then writes it whole, since it is
now the latest; changes that name a snapshot that is not the next one stop the restore before it
changes anything. Undo reads just the latest two. An export or a backup rebuilds each snapshot it
carries whole, so other devices' older apps still read it. A safety copy keeps them as changes,
in bundle format 11 (#757): on the 40-turn long fixture campaign its file is about 200 KB
instead of 910 KB. Removing a place from history
(#351) takes it out of each snapshot's `state` and of the rows its `changes` put back.

Migrating from v9 rewrites each campaign's snapshots this way, one at a time from the latest, and
changes no other row. The state before the first turn (`campaign_start_state_<id>`) stays one
whole state per campaign.

A snapshot does not keep the story summary. A restore keeps it when its `through_sequence` is at
or before the restore point and deletes it otherwise; the next due turn writes a new one. Its
failed attempts (#500) are kept or deleted with it; a row with failed attempts and no summary is
deleted when its `last_attempt_sequence` is after the restore point. The
prompt also ignores a summary whose `through_turn_id` is not among the campaign's turns.
Deleting or replacing a campaign clears it with the other engine tables. Migrating from v6 adds
the empty `story_summaries` table and changes no existing row.

A campaign fact's pin state (#487) is on its row, beside `record`, so the engine's models are
unchanged: `pinned: true` with `pinned_at` (when it was pinned, the time the most recently pinned
are picked by) and `player_unpinned: true` once the player unpinned it, so no later proposal pins
it again. A row with none is not pinned, and an unpinned row is written as before v8. Migrating
from v7 pins every stored memory whose importance is 0.9 or more, as of its `created_at`, in
`campaign_facts` and in each snapshot's copy, and changes no other row. A snapshot keeps the pin
state its turn left, and a restore brings it back with the facts, so a pin the player made after
that snapshot is undone.

A world fact copied from a lorebook entry (#474) has `lore` on its row, beside `record`, the same
way: `{source, entry, keys, character_id}`. `source` is `card` (an entry of a character's card) or
`lorebook` (a lorebook file, #357); `entry` is the entry's name (1-200 characters), `keys` its
keywords (at most 8, each 1-200 characters) and `character_id` the character whose card it is from
(null for a file). Only a world fact may have it; a row without it is not lore and is written as
before v9. Migrating from v8 changes no row: the version only makes older builds, which would drop
`lore` when they rewrite a fact, refuse the database (#311).

Schemas are versioned so imported cards and saved campaigns can be migrated safely. A field that is removed is listed in its model's `retired_fields`, so payloads saved before the removal still load.

## Story kind

A campaign row may carry `story_kind` (#779, [ADR-018](../decisions/ADR-018-game-master-stories.md)):
`player`, or `game_master`. A row without the key is a player story, which is every campaign made
before schema 13. A player story has a `user_character_id`; a game master story has none (the key is
absent) and plays either style: Story (no dice, `play_style: narrative`) or, from schema 15 (#784),
D&D 5e (`play_style: rules`), where its NPCs roll checks and have hit points, conditions and death saves in
their `mechanical_states` rows (see ADR-018). The engine's `Campaign.user_character_id` is therefore
optional on the device, and `story_kind` is a device-only field. The schema 13 and 15 upgrades change no
rows; schema 15 only makes an older build refuse a database that may hold a rules game master story.
Schema 16 (#1192) writes `anthropic/claude-haiku-5.5` into the blank OpenRouter model choices of every
campaign, because the default a blank choice means changed then. Schema 17 (#1478) does the same with
`qwen/qwen4-35b-a3b`, for the next change; a database from before 16 runs both in order, so its blank
choices become Haiku and stay so. In the saved default settings only a blank backup or refusal fallback
is written, so new campaigns get the new default. A bundle whose `database_schema` is older is read the
same way: before 16 as Haiku, at 16 as Qwen4 35B. The bundle format does not change.
A rules game master story is exported as bundle format 12, as any game master story is.

A game master relationship story (#783) also has `relationship_partner_id`: the second NPC of the
pair, one of `additional_npc_ids`, while `primary_npc_id` is the first. Only a game master
relationship story may have it, and it needs no schema or bundle change.

## NPC memories as campaign facts

Before schema 14 (#600) the memory of an `npc_state` proposal was appended to the primary NPC's
`NPCState.memories`, in its `npc_states` row, beside the campaign facts of #241. Now it is a
`campaign_facts` memory row owned by the NPC, so the prompt, pinning, the NPC state screen and
every copy of a campaign read one list. The upgrade moves what is stored:

- **Schema 14 (database).** Each `npc_states` row's `state.memories` becomes `memory` rows in
  `campaign_facts`, owned by the row's `character_id`, with the memory's own `id` (the row ID is
  `<campaign>:<id>`), visibility, importance, `confidence`, `source_turn_id` and `created_at`.
  The fact is not pinned: the memory could not be. A memory that is already a fact row is not
  made twice, and one the engine cannot read stays in the state. The step runs inside the
  database upgrade's transaction and does nothing the second time.
- **Snapshots.** Existing snapshots are not rewritten (the ones kept as changes, #564, would
  need their chain rebuilt). Every read of a snapshot's state moves the memories of its
  `npc_states` into its `campaign_facts` the same way (`moveNpcMemoriesInSnapshotState`, used by
  `SnapshotState.of`), so a restore of an older snapshot puts them back as facts, and the
  player's pins on the facts that remain are kept (#554).
- **Bundles.** The format is unchanged: a file written now holds the memories as fact rows, which
  every earlier version reads; and a file written by an earlier build, in any format (the
  campaigns-only and full-backup ones, snapshots whole or as changes), is read the same way when
  it is decoded: the memories of its `engine_state.npc_states` and of each snapshot's state become
  facts. So an older file imports with its NPC memories intact and visible, and restores them.

## Character sheets

A rules-campaign character may have a fifth edition character sheet built from the SRD 5.2.1 (#406,
[ADR-012](../decisions/ADR-012-srd-character-sheets.md)). The `characters` payload keeps it at
`extensions.character_sheet`, a device-only `CharacterSheet`
(`client/lib/engine/src/character_sheet.dart`): `ruleset` (`srd-5.2.1`), `class`, `subclass` (from
level 3), `level` (or, for a multiclass sheet, `classes` instead of those three, see below), `species`, `species_detail`, `background`, `ability_method`, `base_scores`,
`rolled_sets`, `background_bonuses`, `improvements`, `skill_proficiencies`,
`saving_throw_proficiencies`, the chosen equipment options, `equipment` (item key, name, quantity,
equipped), `gold`, `spells`, `other_proficiencies`, and the player's `overrides` with their
`override_history`.

The values derived from the sheet live in `mechanical` as before (ability scores, level, proficiency
bonus, armor class, hit points, hit dice, speed, saving throws, skills, proficiencies, inventory, and
`spell_slots_<n>` resources), so code that knows nothing of sheets reads an ordinary character. No
table or schema version changed: a sheet travels inside the character payload, and a sheet that does
not validate is kept as data and ignored.

A sheet with two or more classes (#866, [ADR-021](../decisions/ADR-021-multiclass-sheets.md)) has
`schema_version` 2 and `classes`, an ordered list of `{class, subclass, level}` whose first entry is the
starting class, instead of `class`, `subclass` and `level`; it may also have `last_levelled_class`, the
class the player levelled last. The total level is the sum, 1 to 20. A sheet with one class is
stored in the one-class form above, with `schema_version` 1, so it is byte for byte what earlier
builds wrote and read. The derived values in `mechanical` change in three ways, all inside fields and
keys that already exist: with two or more die sizes `hit_dice` is `3d10+2d6` and the dice are counted
as `hit_dice_d<size>` in `resources` and `resources_spent`; the ordinary spell slots are
`spell_slots_<n>` from the pooled caster level; and a Warlock's Pact Magic slots are `pact_slots_<n>`
(a one-class Warlock keeps `spell_slots_<n>`). An earlier build keeps a multiclass sheet as data,
because it has no `class` or `level` to read, and plays the numbers last written to the card. Bundles
carry the sheet inside the character, so no bundle format changed. An imported card's own
`extensions` are kept under `extensions.extensions`, so they are never read as a sheet.

## Places and lore kept with a character

An imported card's lorebook stays at `extensions.character_book` (or, for cards saved by older
paths, `extensions.unmapped_fields.character_book`), and a Markdown card's `# Locations` section at
`extensions.markdown_locations`, its text as written (#356). The places the player chose from
either, and the entries kept as lore (#474), are at `extensions.lorebook_review`:

```json
{"version": 1, "reviewed_at": "2026-12-12T10:00:00Z", "show_all": false,
 "places": [{"name": "Ashford Market", "aliases": ["market"], "description": "..."}],
 "lore": [{"name": "The Tidewardens", "keys": ["wardens"], "content": "...", "constant": false}]}
```

A review that cannot be read (another `version`, no `places` list) copies nothing; a place or lore
entry with no name is left out and unknown keys are ignored, so later versions can add to it. A
review saved before #474 has no `lore` key: it copies no lore, and when it is opened again its
entries that are not places start as lore. `{{char}}` and `{{user}}` are kept as written and filled
when the places and lore are copied into a campaign. No table or schema version changed for the
review itself.

## Characters from one card (#785)

One card can describe a family, a crew or a party. Each person the player pulls out of it (found by
the model chosen for character cards, added by hand, or a lorebook entry marked **Character**) is an
ordinary `characters` row, linked to the card it came from:

```json
{"id": "<new local id>", "name": "Mara", "role": "npc", "description": "...",
 "aliases": ["the smith's daughter"], "goals": ["..."], "personality": ["..."],
 "extensions": {
   "source_card": {"id": "<library id of the card>", "name": "The Ashford Family",
                   "fingerprint": "sha256:<hex>"},
   "first_mes": "<copied from the card>", "alternate_greetings": ["<copied from the card>"]},
 "provenance": {"source_format": "card_split", "source_name": "<the card's source_name>",
                "imported_at": "<now>", "repair_status": "original"}}
```

`source_format` is `card_lorebook` for a character made from a lorebook entry. The card itself is
saved to the library too, unless it is there already. The greetings are copies, so the existing
readers fill `{{char}}` with the extracted character's name.

`fingerprint` is `'sha256:' + sha256(canonicalJson([name, description, personality, scenario,
first message]))`, read as `relationshipSuggestFields` reads them (from `extensions` or
`extensions.unmapped_fields`). Every import gives a card a new ID, so a character counts as already
saved when a row links to a card with the same fingerprint or the same ID and has the same name
(trimmed, lower-case, whitespace collapsed). A re-imported card reuses the row its earlier
characters link to. Deleting the card leaves the link; the library shows its stored name.

Entries marked Character are kept in the card's `extensions.lorebook_review` as
`"characters": [{"name": "...", "aliases": ["..."], "description": "..."}]`, in the same version 1.
A review saved before has no such key, an older build ignores it, and they are never copied as
places or lore. No table, schema version or bundle format changed.

## Locations

A `Location` is a place in a campaign ([ADR-011](../decisions/ADR-011-locations-and-map.md)). The
model and its rules are in the engine (`client/lib/engine/src/locations.dart`). Each is one row
of the `locations` table: `{id, campaign_id, location}`, whose `id` is `<campaign>:<location ID>`,
as a campaign fact's is. `EngineStateStore` writes them and validates what it reads; a row that
cannot be read is left out, as a damaged fact is. It reads a campaign's places oldest first (by
`created_at`, then ID), which is the order the layout places them in.

| Field | Holds |
|---|---|
| `id`, `schema_version` | A UUID the engine makes, and the model's version |
| `name`, `aliases` | The place's name, and other names it goes by |
| `kind` | `region`, `settlement`, `building`, `room`, `wilderness` or `other` |
| `building_type` | `castle`, `manor`, `house`, `inn` or `tavern`, or null. Only a building may have one |
| `description`, `director_notes` | What the player may read, and notes for the director only |
| `parent_id` | The place this one is inside, or null |
| `visibility` | `player` or `director` (the default) |
| `discovery` | `visited` or `heard_of` (the default) |
| `position` | `{x, y}` in map units, or null until the layout places it (#348) |
| `links` | Links to other places: `{to, direction, distance}`. `direction` is one of eight compass points and `distance` is `near`, `medium` or `far`; either may be null |
| `source` | `play`, `card`, `lorebook`, `player` or `story`. Required |
| `source_turn_id`, `created_at`, `updated_at` | The turn that first proposed the place, and when it was made and last changed |

A link is stored on one of its two places. Its direction is the way from the place that holds it
to its target, and the other place reads it turned round (`LocationMap.routesOf`).

`LocationMap` checks a campaign's places together: each has its own ID, every parent and link
target exists, no place is inside itself, two places are linked at most once, and no name or alias
of one place matches a name or alias of another. Names are compared without case, extra spaces or
a leading "the", "a" or "an".

A direct turn writes the places it proposes (#346) in its own transaction. A place it creates has
`source: play` and the turn's ID in `source_turn_id`, so a restore to an earlier snapshot removes
it. A turn that changes a place from another source, such as revealing it or adding an alias,
keeps that source, so a restore does not undo the change.

A hand edit (#351) makes the place the player edits `player`: a new place, an edited place, a
merge's kept place and the place that holds an added, changed or removed route. A place that a
merge or remove only re-points keeps its source.

`card` places are copied from the characters' `extensions.lorebook_review` (#356) when a campaign
is created or an NPC joins it, in the same transaction. They are not from play, so a snapshot
restore never removes them, and a later review never takes them away. The lore entries of the same
reviews are copied in the same transaction as hidden world facts with `lore` (see above); a
constant entry is visible and pinned.

### Positions

`layOutMap` (`client/lib/engine/src/map_layout.dart`) gives a position to every place that has
none. It is deterministic and uses no model. A position is in map units: `x` grows to the east and
`y` to the south, so north of a place is a smaller `y`. Two places are never put closer than 1
unit apart.

| A place that is | Is put |
|---|---|
| The first of all | At the origin |
| Inside a place on the map | On a ring close around it (1.25 units, then 2.5, and so on). With a directed link to a place inside the same place, it goes beside that one |
| Linked to a place on the map | Along the link: 4 units for `near` or no distance, 7 for `medium`, 11 for `far`. With no direction, at the first free compass point beside its neighbour, from north clockwise |
| Joined to nothing | In a cluster 6 units east of the connected places, in columns of four |

A spot that is taken pushes the new place out: further along its link first, then to the nearest
free spot. A place that has a position keeps it, so adding a place moves no other. A change that
adds a place or a link (a turn, #346; a hand edit, #351; an import, #356 and #357) runs the layout
before it saves, in the same transaction. A turn also saves any older place the layout gave a
position to, such as an imported place that had none. A hand edit that joins a place to the map
for the first time (it had no parent, no routes and nothing inside it) clears that place's
position first, so the layout moves it beside its new neighbour. A restore needs none: it puts
places back as they were stored, positions included.
