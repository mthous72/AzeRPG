# User Journeys

## Create and play from cards (Advanced features off)

1. Choose **New campaign**.
2. Import your character card, or choose one already saved on this device (#736).
3. Optionally add NPC cards, up to 6, imported or chosen from the saved NPCs. The first is the
   main NPC; the others join the cast. With none, the story starts without an NPC.
   **Edit** on a chosen character changes it for this campaign only: the saved character is not
   changed and no new one is saved (#736).
   Optionally choose **Fill in the rest** to have the story model write the empty fields from the
   cards; review them before they apply (#714).
4. Choose **Play**. With a main NPC the campaign is a relationship, starting at Strangers or
   where the NPC's card suggests; choose how the NPC feels about your character before playing, or
   **Off (adventure)** to make an adventure. With no NPC it is an adventure. Either is played as a
   story (no dice), titled from the cards' names, and opens with a card greeting retold by the narrator, or a generated opening when there is
   none. When both your card and the main NPC's card have greetings, pick the one to open with
   before choosing **Play**.
5. Enter freeform dialogue or action.
6. To bring in another NPC, open **More** → **Campaign NPCs** → **Add NPC card** (up to 6 NPCs
   in all).

## Direct a story (game master)

1. Choose **New campaign**, then **Direct a story** (in both modes).
2. Choose at least two NPC cards, saved or imported. The first leads the story.
3. Choose how it opens: a premise you write, a greeting from the first NPC's card, or let the
   model open. Optionally follow the relationship between two of the NPCs, or play D&D 5e
   instead of Story (no dice).
4. On the play screen, type a direction, or leave the box empty and choose **Continue**. The NPCs
   act and talk; you play no one.
5. **Undo** puts your direction back in the box, and **Regenerate** plays it again.

## Create and play (Advanced features on)

1. Create a campaign from guided setup, freeform brief, or Surprise Me.
2. Create or import a user character, or choose a saved one (#736).
3. Create or import the primary NPC, or choose a saved one. **Edit** on either changes it for
   this campaign only (#736).
4. Review campaign boundaries and narration settings.
5. Generate and review the Act/scene/beat outline.
6. Approve the outline and start the first scene.
7. Enter freeform dialogue or action.
8. Review narration, contextual checks, and consequences.
9. Save automatically and continue later from a recap.

## Repair a character

1. Upload Markdown, JSON, or PNG.
2. Detect the source format.
3. Parse and normalize fields.
4. Show missing, conflicting, and inferred data.
5. Generate a repair proposal (**Suggest fixes**, with a language model).
6. Approve or edit proposed fields.
7. Validate and assign the character to a campaign.

## Continue a campaign (Advanced features off)

1. Choose **Continue** on the home screen. It lists the campaigns on this device.
2. Tap a campaign to play it from where you left off.
3. To change a character's card or sheet without playing, choose the campaign's **Edit
   characters**, then **Edit** on the character (#515). Only this campaign changes.
4. To remove one, choose its **Delete**. It asks first, and a safety copy is kept for 7 days
   (see below and "Bring back a campaign").

## Undo or regenerate the latest turn (both modes)

1. When no turn is playing, the latest reply has **Regenerate** and **Undo** under it (#546).
2. **Regenerate** plays your action again for a new reply, without asking. A check the action
   needed is rolled again.
3. **Undo** asks first. The reply is removed, its effects are rolled back, and your action goes
   back in the box to change and send again. Changes made since that turn, such as hit points
   edited in Characters, are rolled back too; places, lore and the facts you pinned or unpinned
   are kept.
4. The opening scene can be undone and regenerated as well. The first turn of a campaign
   started before this feature, or imported from a file, cannot: use **Restore snapshot** for
   older turns.

## Recover a campaign (Advanced features on)

It uses the journal and **Restore snapshot**, which show with Advanced features on.

1. Open the campaign.
2. Read the latest recap and current objective.
3. Inspect recent journal and NPC state if needed. The journal opens from the campaign's row in
   Resume campaign, and from the play screen as the **Journal** tab under **Recap**; the NPC state
   is the **Main NPC** tab under **Characters**.
4. Restore a snapshot if the latest turn is unsatisfactory. The journal numbers each turn, and
   the snapshot list beside it restores to a turn.
5. Continue play.

## Edit a campaign's characters (both modes)

1. On the play screen, open **Characters** and choose **Edit** on a character; or choose a
   campaign's **Edit characters** in the campaign list; or **Edit** an NPC in **Campaign NPCs**.
2. Change the card text or the fifth edition sheet in the same editor as character creation, and
   choose **Save character**. **Cancel** asks before discarding changes.
3. The edit changes only this campaign's copy of the character: the saved character and other
   campaigns stay as they were. The next turn uses it. Current hit points, conditions and what
   the story recorded are kept, unless you change **Current hit points** on purpose.
4. Edit is disabled while a turn plays, and the typed action is kept.

In both modes, a campaign's row in the campaign list (**Continue**, or **Resume campaign** with
Advanced features on) has **Edit characters** (#515) and **Delete**. It asks first; once
confirmed, the campaign, its turns, snapshots, journal, outline and places leave the device, and
its characters stay. A safety copy is kept for 7 days (#562), so the deletion can be undone.

## Bring back a campaign (both modes)

Before a campaign is deleted, restored to a snapshot, or replaced by an import (**Replace**, from
**Import campaigns** or **Tools › Restore from backup**), AzeRPG keeps a safety copy of it on this
device (#562).

1. In the campaign list, choose **Safety copies** (the bin-with-arrow icon). It lists the copies,
   newest first, with why each was kept, when, and how many turns it has.
2. Choose **Bring back** on one, and confirm. The campaign is put back as it was, with its turns,
   restore points, journal, places, house rules, engine rules and content limits. If it is on the
   device now (after a restore or a replace), that campaign is replaced, and a safety copy of it
   is kept first, so this can be undone too.
3. Copies are kept for 7 days, at most the newest 10. They never leave the device: they are not
   in exports or backups.
4. If a copy cannot be made (for example, a campaign too large to export), nothing changes and
   AzeRPG asks whether to go on without one.
