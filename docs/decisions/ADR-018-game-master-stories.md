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
3. **Either play style, as an adventure or a relationship.** A game master story plays `narrative`
   (Story, no dice, the default) or `rules` (D&D 5e). Its type is adventure, or relationship between
   two of its NPCs (#783, see "Relationships between NPCs"). Under `rules` its NPCs roll the checks
   and have the hit points, conditions and death saves (#784, see "Checks and hit points for NPCs").
   Until #784 the rules style was refused, because there was no player character to roll for.
4. **Readers do not assume a player character.** Every place that reads the player character takes
   a missing one as "none": the cast, the characters list, the card lookup, NPC state, the
   outline, lorebook import, the story export, the summarizer and the check stats. The turn
   engine refuses to play a game master story, with a clear message, until the prompt for it
   exists ([#780](https://github.com/mthous72/AzeRPG/issues/780)). A story that could be created but
   not played is better than one played with a prompt that talks to a player who is not there.
5. **Database schema 13 (15 from #784), bundle format 12.** The schema bump changes no rows: it makes an
   older build refuse the database (`LocalDatabaseNewerException`) rather than fail on a story it cannot
   read. Schema 15 is the bump for the rules style: an older build's `storyKindProblem` rejects a game
   master story that plays `rules`.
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
- Until [#780](https://github.com/mthous72/AzeRPG/issues/780) the turn engine refused to play a game
  master story. #780 replaced the refusal with the prompt below.

## Readers of the player character (#779)

| Reader | On a game master story |
| --- | --- |
| `Campaign.userCharacterId` (engine model) | `String?`; null for a game master story |
| `engineCampaignOf` | passes the ID and kind only when they are strings |
| `DeviceTurnEngine.loadTurn` | plays it (#780; the refusal #779 had is gone) |
| `DeviceTurnEngine` stats, greetings, character lookup | take null as no character (`CheckStats.none`, no card) |
| `StorySummarizer` | falls back to the name "the player character" |
| `CampaignCards`, `CampaignCastService`, `CampaignCharactersService` | read the row's ID as an optional value |
| `NpcStateService`, `OutlineService` | cast comes from the NPCs only |
| `LorebookImporter`, `StoryExporter`, `CharacterLibraryService` | ignore a missing player character |
| `LocalCampaignStore` (create, summary) | no player card, no member for it, no lone-NPC check against it |
| `CampaignBundle`, `CampaignPorter` (export, import, duplicate, branch) | the player character is exported and imported only when there is one |

## The prompt (#780)

A game master story's turns use their own protected instructions, chosen by `story_kind`:

- The engine instructions say the model is the narrator and plays every character, and the user is
  the game master and plays no one. The narration rules are third person, characters may think, feel
  and decide, each reply moves the story on, and nothing ends in a question or a list of options.
- The input conventions say the whole input is a direction for the story, never something a
  character says, and is never quoted or mentioned.
- The turn's last message is `Game master direction: …` in place of `Player action: …`; the history
  labels each turn `Direction:` and `Narrator:`.
- An empty direction is sent, stored and shown as `(Continue the story.)`, and the prompt says to
  carry on from where the story stands. A player campaign still refuses an empty action.
- The opening is written from the premise; a card greeting is used only when there is none, with
  `{{user}}` filled with another NPC's name.
- The protected text written for a story with a player (the facts, places, continuity and safety
  parts and the framework) is said in a game master story with `gameMasterWording`: "the reader",
  "a character", "the game master". The stored value `"player"` (what a reader may know) stays.
- The story summary has its own instructions and labels each turn's text `direction`.

Not yet done: the outline prompt keeps `player_summary` and its "player" wording for a game master
story (the outline comes with its creation screen, [#781](https://github.com/mthous72/AzeRPG/issues/781)).

## Creation (#781)

New campaign first asks **Play a character** or **Direct a story**, in simple mode too. Direct a story
has no character step: the player picks at least two and at most `maxCampaignNpcs` NPC cards (the first
leads), from the library or by import, and says how the story opens: a premise they write, a greeting of
the first NPC's card (with `{{user}}` filled by the second NPC's name), or nothing, so the model opens
it. It is saved through `GameMasterStoryStore.createGameMasterStory` as an adventure, or a relationship (#783),
that plays Story (no dice), or D&D 5e from #784.
A card greeting opens a story only when one was chosen, so "let the model open" never reads a card. The
Continue list marks the story "Directed story".

## Play (#782)

The play screen of a game master story is for directing. The box says "Direct the story, or leave empty
to continue" and the button is **Continue**, enabled with the box empty; Enter sends. An empty turn is sent
as `(Continue the story.)` and shows no note. A direction shows as an italic margin note, "Direction: …",
never in the story text. Undo puts the direction back in the box (nothing for an empty turn); Regenerate
plays the same direction, or continues again. A new directed story starts with Director mode on, so the
hidden layer shows; the player can turn it off. The story text export labels directions instead of a
player. The page learns the kind through `PlayStyleService.isGameMaster` when play opens.

## Checks and hit points for NPCs (#784)

A game master story played with `rules` (D&D 5e) has no player character, so the NPCs of its cast
take the part the player character has in a player story. Nothing in a player story changes, in
either play style; its prompts are as they were, byte for byte.

- **Whose check.** The check decision reply has an optional `"character"`, the name of the NPC of the
  cast (the primary NPC or any of `additional_npc_ids`) who makes the check, matched without case.
  A game master story needs it: no name, or a name outside the cast, rolls no check and the turn
  goes on (`TurnTrace.checkActorUnknown`). A player story does not ask for it and ignores it. The
  engine rolls with that NPC's sheet and state (`CheckStats`; an NPC with no sheet rolls as every
  score 10), with the same seed as a player's check. A direction such as "Teo tries to pick the
  lock" is what the decision reads, with the cast names and its own instructions.
- **A down NPC cannot make a check (#858).** An NPC who is down, meaning dead, dying, stable, at 0
  hit points or unconscious (`isDown`), is left out of the `Characters:` line and the instructions
  say not to name one. A check naming one anyway rolls nothing and the turn goes on
  (`TurnTrace.checkActorDown`, `check_actor_down` in the trace report). When every NPC of the cast is
  down no decision is asked for. The NPC still rolls death saves and takes damage as above; only
  acting is refused. A player story is unchanged.
- **Shown to the game master.** The roll text starts with the NPC's name (`describeCheck(actor:)`),
  and is the same margin note as a player's check. The saved `rule_check` outcome has a device-only
  `actor` key in its payload. `NarrativeCheckRequest` and `RuleCheckResult` are not changed.
- **Hit points, conditions, rests, items and resources** are the proposals the model already makes,
  by character name, applied to the NPC's `mechanical_states` row. There is no `"player"` target and
  no XP.
- **Death saves.** Each NPC with recorded hit points that is dying rolls a seeded save at the start
  of a turn, in cast order, each with its own die (`deathSaveSeed(turnId, characterId:)`). An NPC at
  0 hit points follows the player's rules (`npcsDie`): failures for damage at 0, death by massive
  damage, `stable`. In a player story an NPC at 0 stays unconscious until healed.
- **The prompt.** Under `rules` the engine layer lists the cast by name, says a character at 0 hit
  points is dying, and has no "player character" and no `xp_gained`. A narrative game master story
  has no layer, no decision call and no saves.
- **One check per turn,** and relationship stories may play `rules` too.
- **Validation.** The refusal is lifted in `storyKindProblem`, `LocalCampaignStore` and the creation
  page, which offers Story (no dice), the default, and D&D 5e. The play style dialog changes it later.
  The bump to schema 15 changes no rows; the bundle format stays 12, so an older format 12 build
  refuses a rules game master bundle at `storyKindProblem`.

## Relationships between NPCs (#783)

A game master story may be a relationship story: it follows the relationship between two of its NPCs.
The row is `campaign_type: relationship` with `primary_npc_id` the first NPC, and a new device key
`relationship_partner_id`, the second, who must be another NPC of `additional_npc_ids`. The key is
valid only on a game master relationship story (`storyKindProblem`, `campaignRelationshipPartner`);
it needs no schema or bundle change, because only a bundle that already has a game master story is
format 12.

Creation: "Follow a relationship" appears with two or more NPCs, and picks the pair, the first two
chosen by default. The first of the pair leads the story, so its card's greeting is the one offered.

Prompt: `gameMasterRelationshipInstructions`, the outline instructions and the beat contract name the
pair. How the first feels about the second is the primary NPC's state, under the second's name, with
the machinery of a player relationship; how the second feels about the first is a campaign-fact
relationship from the second to the first, which the player sees and may edit. Since #1159 the
second also has a state, keyed by their character ID, holding that score's history (`pair_feeling.dart`),
so both directions have the pace's step limit, send their recent reasons and journal their
milestones, and the status line shows both with their moves. A story with a fact and no state
starts from the fact's score. A start band is not offered: the pair starts as
strangers. The NPC state page offers no "feels about you" band, as there is no "you".

