# ADR-018: Game Master Stories

## Status

Accepted (2026-12-16). Epic [#778](https://github.com/mthous72/AzeRPG/issues/778); this record and the data
model are [#779](https://github.com/mthous72/AzeRPG/issues/779). The prompt
([#780](https://github.com/mthous72/AzeRPG/issues/780)), the creation screens
([#781](https://github.com/mthous72/AzeRPG/issues/781)) and the play screen
([#782](https://github.com/mthous72/AzeRPG/issues/782)) follow. Relates to
[ADR-002](ADR-002-campaign-hierarchy.md) (the campaign), [ADR-009](ADR-009-engine-on-device.md)
(the engine lives on the device) and [ADR-016](ADR-016-campaign-character-copies.md) (a campaign's own
copies of its characters).

## Context

Every campaign so far has a player character: the player plays one person in the story and the
model plays the NPCs and the world. Some players want to run the story the other way, as the game
master: they direct the scene, and the characters in it (the NPCs) act and talk, with no character of
the player's own in the scene. Today a campaign cannot be saved without a player character, and
the code reads the player character in the prompt, the turn engine, the summary, the exports and the
bundle.

## Decision

1. **A game master story is a kind of campaign, not a new thing.** A campaign row has a `story_kind`
   key: `player` (the default, and what a row without the key means) or `game_master`. Existing
   campaigns stay player stories with no row changed. The key is written only for a game master
   story, so a player story's row is as it always was.
2. **The player character is optional only for that kind.** A player story must have a player
   character; a game master story must have none (`user_character_id` is absent, not an empty
   string). Both directions are validated, in the engine's `Campaign` model, when a row is read
   (`storyKindProblem`), when a bundle is read, and when the store creates a campaign. Nothing
   else makes the field optional.
3. **The first version is Story (no dice) and an adventure only.** A game master story plays the
   `narrative` style, with no checks or dice, and has the adventure type. The rules style and the
   other campaign types need a player character to roll for, and stay out until there is a reason.
4. **Readers do not assume a player character.** Every place that reads the player character takes
   a missing one as "none": the cast, the characters list, the card lookup, NPC state, the
   outline, lorebook import, the story export, the summarizer and the check stats. The turn
   engine refuses to play a game master story, with a clear message, until the prompt for it
   exists ([#780](https://github.com/mthous72/AzeRPG/issues/780)). A story that could be created but
   not played is better than one played with a prompt that talks to a player who is not there.
5. **Database schema 13, bundle format 12.** The schema bump changes no rows: it makes an older build
   refuse the database (`LocalDatabaseNewerException`) rather than fail on a story it cannot read.
   A bundle is written as format 12 only when it holds a game master story; any other bundle is
   written as before, so an older build still imports it. An older build refuses a format 12 file
   with its usual message for a newer file. The release notes carry the line `Database upgrade: back
   up before installing.`
6. **The interface is not widened yet.** `CampaignStore.createCampaign` keeps its signature; the
   local store adds `createGameMasterStory`. The creation screens ([#781](https://github.com/mthous72/AzeRPG/issues/781))
   decide what the interface offers.

## Consequences

- No migration and no row rewrite: a downgrade is refused by the schema version, not broken by the
  data.
- A player story is exactly what it was, in the database and in exported files.
- Every future reader of `userCharacterId` must handle null; the engine's `userCharacterId` is a
  `String?`, so the compiler says where.
- Game master stories cannot be played until #780 lands; that is intended, and the refusal is in
  one place (`DeviceTurnEngine.loadTurn`).

## Readers of the player character (#779)

| Reader | On a game master story |
| --- | --- |
| `Campaign.userCharacterId` (engine model) | `String?`; null for a game master story |
| `engineCampaignOf` | passes the ID and kind only when they are strings |
| `DeviceTurnEngine.loadTurn` | refuses with `gameMasterNotPlayable` (until #780) |
| `DeviceTurnEngine` stats, greetings, character lookup | take null as no character (`CheckStats.none`, no card) |
| `StorySummarizer` | falls back to the name "the player character" |
| `CampaignCards`, `CampaignCastService`, `CampaignCharactersService` | read the row's ID as an optional value |
| `NpcStateService`, `OutlineService` | cast comes from the NPCs only |
| `LorebookImporter`, `StoryExporter`, `CharacterLibraryService` | ignore a missing player character |
| `LocalCampaignStore` (create, summary) | no player card, no member for it, no lone-NPC check against it |
| `CampaignBundle`, `CampaignPorter` (export, import, duplicate, branch) | the player character is exported and imported only when there is one |
