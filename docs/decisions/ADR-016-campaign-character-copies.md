# ADR-016: A Campaign's Own Copies of Its Characters

## Status

Accepted (2026-12-12). Issue [#515](https://github.com/mthous72/AzeRPG/issues/515); plan
`thoughts/shared/plans/2026-12-12-issue-515-edit-characters-plan.md`; research
`thoughts/shared/research/2026-12-12-issue-515-edit-characters-research.md`. Amends
[ADR-012](ADR-012-srd-character-sheets.md) (a sheet change made in a campaign reaches its turns).

## Context

A campaign row holds only its characters' IDs. Every card read went to the device-wide
`characters` table, which is also the saved-characters library, so editing a character (the only
place was Campaign NPCs, with Advanced features on) changed it in every campaign that had it.
The player needs to edit a campaign's characters (card text and fifth edition sheet) from the
play screen and from Resume campaign, and the edit must change only that campaign.

The story's state of a character (`mechanical_states`) was a full copy of the card's `mechanical`
block, made on the character's first story change and read from then on. A sheet edit (a level,
maximum hit points, armor class, ability scores) never reached a campaign whose character had
been hurt or healed, although the engine only ever changes current hit points and conditions.

## Decision

1. **Same-ID copies on the campaign row.** A campaign may hold its own copy of any of its
   characters under `character_copies` on its row: `{<character id>: <card JSON with that id>}`.
   The copy is made the first time the character is saved from a campaign editor. No new table,
   no SQL migration and no database schema bump: campaign rows are JSON and every writer spreads
   the payload, so the key survives them. The library row is never written by an edit.
2. **One seam.** `CampaignCards` (`client/lib/services/campaigns/campaign_cards.dart`) is the one
   place a campaign's card is read: the copy when there is one, else the library row. The turn
   engine (`LocalTurnStore.character(campaignId, id)`), the story summary, the Characters view,
   Campaign NPCs, the NPC state page, the outline and the card places copier read through it.
   Campaign creation and the bundle export and import read library rows on purpose. Saving an
   edit goes through `CampaignCards.save`, reached from the unchanged `CharacterSetupPage` through
   a `CampaignCopyStore` that forces the character's ID and slot.
3. **The campaign state rule.** A character's mechanical state in a campaign is the campaign
   card's `mechanical`, with the story-tracked keys (`hit_points_current`, `conditions`,
   `audit_history`, `inventory`, `resources`) taken from the story row when one exists, current
   hit points lowered to the maximum (`campaignMechanicalState`). Saving an edit writes the story
   row only for a deliberate change of current hit points in the editor.

## Alternatives rejected

- **A new character row with a new ID per campaign.** Every campaign-scoped table names the
  character ID (`mechanical_states`, `npc_states`, fact owners, `lore.character_id`, places,
  snapshots and turns), so the copy would need all of them re-keyed, and the copy would appear in
  other campaigns' "Add an NPC" candidates with a duplicate name.
- **A campaign-scoped table.** Possible behind the same seam (schema v10) if copies make campaign
  rows heavy; not needed for text cards.
- **Editing in place when the character is in one campaign only.** The row is the saved-characters
  library, so this would still change the player's saved character.

## Consequences

- Bundle format 9 carries the copies on the campaign row; an import renames them with their
  characters. Format 8 and older import with no copies; a build that writes format 8 refuses a
  format 9 file, so copies are never kept under stale IDs.
- No database schema bump. An older build ignores the copies and plays the library cards, and
  keeps the key because it spreads the payload.
- After this change only campaign creation and an import write `characters` rows.
- Amended by #1311: the library editor writes `characters` rows too. Before it saves a changed
  card, `CharacterLibraryService.update` gives every campaign that reads that row the card as it
  was, as its own copy, so a library edit changes no campaign. A campaign editor's save also
  moves the campaign's `opening_greeting` / `opening_user_greeting` index with the greeting it
  names when the greetings are reordered or deleted.
- Amended by #736: a character edited on the new campaign page (a reused saved character or a
  card just imported) is passed to `createCampaign` as `characterCopies` and stored as the new
  campaign's copy in the same write; the card places copier reads it from the unwritten row.
  The saved character is not written and no new one is saved.
- Sheet values now follow the campaign's card in campaigns whose story rows were frozen before
  #515 (amends ADR-012). No story value is lost: the engine changes only hit points and
  conditions.
- Snapshots keep engine state only, so a restore puts hit points and conditions back and keeps a
  card edit.
- Deleting a campaign deletes its copies with its row. Removing an other NPC keeps its copy, as it
  keeps the story state; adding it again uses the copy.
