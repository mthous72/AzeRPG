# Play and story

How turns are played and remembered: rules, campaign types, content limits, outlines, the journal and the screens around them. Build targets, provider modes and data locations are in [platform support](../platform-support.md).

## Turns on the device

Direct and offline turns run through the campaign engine on the device
(`client/lib/services/turns/device_turn_engine.dart`), a port of the retired backend's turn flow.

A direct turn sends the engine's prompt. The protected layers (engine instructions with the
output contract, SX-5, rules, and the campaign's content boundaries) are the system message. The
campaign, the two characters with what the player may know of the NPC's state, and the active
scene and beat are user content, followed by the earlier turns and the player's action, all in
one user message (#527). The
scene and beat are where the campaign is in its approved outline (see
[Outlines on the device](#outlines-on-the-device)); a campaign with no approved outline has no
scene layer.

Older turns reach the prompt through a story summary (#475) in direct mode: after a turn is
saved, once 10 or more turns older than the latest 8 are not covered by one, the story model is
asked in the background for a summary of them, extending the one before. It never delays the
turn, its cost is counted in the session cost, and a failure is not shown: it is asked for again
after the next turn, then, while it keeps failing, after 2, 4 and at most 8 turns (#500); a saved
summary resets the wait, which is kept with the summary across restarts and restores. It uses the campaign's reasoning setting as story turns do (#481, #499): on
OpenRouter a model that reasons first is asked to reason as little as it can, unless the campaign
lets it reason as it likes. A summary cut off at the output limit is not saved.
The next prompt's story so far starts with it. The summary is kept on the
device, travels in campaign exports, and is dropped by a restore to before the last turn it
covers. Offline turns make no summary and are otherwise unchanged.

Pinned facts (#487) are sent in every direct prompt. The model pins a memory, relationship or
world fact by proposing it with `"pinned": true`, and a memory proposed with an importance of 0.9
or more is pinned too; the player pins and unpins facts on the
[NPC state screen](characters-and-places.md#npc-state-on-the-device). The prompt sends the 6 most recently pinned, ahead
of the other facts and outside their limit of 8 a kind. Visible ones are listed under
`Pinned facts:` in the scene context; hidden ones only in the engine's protected instructions.
Pins are kept on the device, in snapshots and in campaign exports. A memory saved with an
importance of 0.9 or more before pins existed is pinned when the database is upgraded; a campaign
imported from an older export has nothing pinned.

The model replies with narration and NPC state proposals. Only the narration is streamed to the
player. When the reply ends, the engine validates the proposals and applies them to the primary
NPC's state, and the turn, its snapshot, the recap and the new state are saved in one
transaction. The player sees `Applied state updates: N` when N proposals changed the state (in a
relationship campaign, nothing; see
[How the relationship is going](#how-the-relationship-is-going)). A
reply that cannot be read (`model_invalid_output`) fails the turn and saves nothing. A
proposal the engine refuses is left out and the turn is still saved (#519): an NPC state
proposal with an unknown field or a score outside -1 to 1 is dropped whole while the others
are applied, and a proposal whose envelope is malformed or holds a number that cannot be
stored, such as `1e999`, is dropped. The player is not told; the `turn_stream` event counts
the drops. A reply in plain text is still accepted as narration with no proposals.

The primary NPC's memories are campaign facts (#600), the same as any character's: one memory
system, not two. The turn contract no longer offers `memory` among an `npc_state` proposal's
fields; the model records what the NPC remembers with a `memory` proposal. A reply that still
sends `memory` in an `npc_state` proposal (an older model, or a reply saved by an older build) is
read as that proposal: the engine records a memory fact owned by the primary NPC, with the visibility
and importance the proposal gives (`isNpcMemoryAlias` in `client/lib/engine/src/campaign_facts.dart`).
The NPC's own state keeps nothing of it, neither in its memories nor in its update history, so the
memory is stored once; the proposal's other fields apply as before, and its ID is listed once in the
turn's applied updates. The character layer has no `NPC memories:` section (`npcMemoryLines` is
gone): the memories reach the prompt as known facts, pinned facts, the primary NPC's hidden-facts
tier and the director-only rules, under the caps of #476. The player can pin them on the NPC state
screen like any other fact, and the screen and the relationship milestones read only the facts.

When the campaign's approved outline has an active beat, the engine instructions also ask the
model to say when the turn's narration finishes that beat: a `beat_transition` proposal with the
status `completed`, `skipped` or `invalidated` and a reason. The engine checks the proposal and
finishes the beat, with the proposal's source and reason recorded on the beat and in the
outline's change history. The next planned beat in story order then becomes active, in the next
scene when the scene's beats are finished, and the outline is saved in the turn's own
transaction. The player sees, for example, `Beat completed: <beat>. Next: <next beat>`, or
`The outline is finished.` after the last beat, and the scene shown above the history moves on.

A beat proposal the engine refuses is left out and the turn is still saved, because the story
the player read stands either way. The engine refuses a status a turn may not set (`replaced`
needs a new beat, which a turn cannot supply), a second beat proposal in one turn, a proposal on
a turn that was not asked for one, and a proposal for a beat that is no longer the active one
(the player approved another outline while the model wrote). The turn's `applied_update_ids`
names the proposals that were applied, so a refused one is in `proposed_updates` only.

**The NPC's own goals (#1150).** A small model mostly forgets the primary NPC's `pursuit` when
it is only listed with the character, so on every third turn outside a fight the instructions
tell the narrator that the NPC comes back to it. The judge below is also asked, when the NPC
has a `current_activity`, what they are doing now; a changed answer replaces the line, unless
the story reply set it.

**Follow the story (#1185).** After the story, a direct turn may make one more small request: a
judge (`client/lib/engine/src/outline_judge.dart`) that says whether the active beat was met and,
in a relationship campaign, which way and how far the NPC's feeling moved. It fills in only what
the story reply left out: a finished beat (never a skipped one, which only the story reply
proposes, #1303), or a score for the player character (one step of the
relationship pace for a large move, half for a small one). The engine checks both as it does the
model's own. A beat that needs the relationship to grow warmer (or colder) is completed or
skipped only on a turn whose score for the player character moves that way, whoever proposed it;
at the end of the scale the judge's answer counts instead. What a beat needs is stored on it
(`relationship_direction`: `warmer`, `colder` or `either`), set by the template arc and asked of a
model that writes a relationship outline; a beat without one (an older outline, or one added by
hand) is judged by what the judge says it needs, and is not completed on a turn that went the
other way. In a relationship campaign with a kind (#1146), and a status that can end, the judge is
also asked whether one of the two broke it off for good (#1422). If they did, and the story reply
proposed no status, a romance becomes *separated* and a friendship or a family *estranged*. It is
asked only while they are courting or partners, friends or best friends, or family not yet
estranged; never of a rivalry, which has no status for it, and never whether they grew closer. A judge that fails or cannot be
read changes nothing. It is on by default, adds a request a turn, and is turned off per campaign
under Play settings, **Follow the story** (Advanced features).

**A strain waits until somebody opens one (#1453).** In a campaign about the player and one NPC, a
beat that needs the two to move apart (`colder`, such as "A disagreement") is *held* while the NPC is
unsure of the player or warmer (`client/lib/engine/src/strain.dart`). The story model gets neither the
beat nor the scene's objective, and cannot finish the beat. The judge is asked one more thing: whether
the player or the character brought something between them in this turn. If one did, the turn keeps a
`strain_opened` outcome with the beat's ID, and the next turns play the beat as any other. Undoing that
turn holds it again. When the judge is off or its answer cannot be read, a fallen score opens the strain;
when it says nobody did, a fallen score does not. A strain nobody opens is passed over after 4 turns.

**A beat is brought to its point before it runs out (#1454).** In the same campaigns any other beat is passed
over on its 8th turn. From its 6th turn (`closesBeat` in `client/lib/engine/src/stall.dart`) the story model is
told to have the NPC commit to their own side of the beat, in words and with one act, and never to decide for
the player. A strain never gets this, nor does a beat that does not say which way it goes, as in an outline
made before #1185. Turns are counted from the saved turns, so Undo takes the count back.

A direct turn can also record memories, relationships and world facts for the whole campaign
(`client/lib/engine/src/campaign_facts.dart`). The engine instructions ask for them as
proposals of the types `memory` (a character, what they remember, and optionally an importance),
`relationship` (one character's feeling about another: a value from -1.0 to 1.0 and a short
label) and `world_fact` (a statement and a status of `known`, `unknown` or `private`). Each has
a visibility: `player` for what the player character saw or was told, `director` for anything
else; a proposal that gives none is `director`. A proposal names a character by name or ID, and
only the campaign's player character and primary NPC may be named. A memory belongs to the
character who remembers it, a relationship to its subject, and a world fact to no one. A
relationship replaces the one between the same two characters, in that direction.

The engine checks each fact proposal and keeps the good ones in the turn's own transaction. It
refuses, leaves out and counts a proposal with fields a fact does not have, one that names a
character who is not in the campaign, a relationship of a character with itself, one the fact's
model refuses (empty text, a value out of range, an unknown visibility or status), a memory or
world fact already recorded, and any beyond five in one turn. As with a beat proposal, the turn
is saved either way, because the story the player read stands.

The player sees each fact they may know, in plain words, with the turn's outcome:
`Edrin remembers: <memory>`, `Edrin toward Ari: friendly (<label>)` (hostile, wary, neutral,
friendly or close, from the value) and `New fact: <statement>`. A fact whose visibility is
`director`, and a world fact whose status is `private`, is never mentioned. Later prompts list
the facts the player may know at the end of the scene context: up to eight memories, eight
relationships and eight world facts. First come those that refer to another NPC or a known place
named in the player's action or the last two turns (by name or alias, as whole words, ignoring
case and punctuation; not the player character or the primary NPC), then those that referred to
one named in the action or the two turns before it on any of the last three turns, so a name
keeps its facts in the list for about five turns after it was last said; then the most recently
changed. They are listed oldest first, each on one line (#521) and cut to 300 characters.
Nothing is stored for this: it is worked out again from the saved turns each time. The
retired backend's prompt, which the engine fixtures hold, has neither the request for facts nor
the list.

A direct turn can also propose places (`client/lib/engine/src/location_proposals.dart`). The
engine instructions ask for a `location` proposal when the narration names a new place or tells
something new about a known one. Only `name` is required. A proposal may also give `aliases`,
`kind`, `building_type`, `description`, `parent` (the place it is inside), `links` (each to
another place, with a direction and a distance), `visibility` and `discovery`. Other places are
named by their names. At most 3 apply in a turn.

A proposal whose name or alias matches a known place updates it; otherwise it creates a place
from play, hidden and heard of unless it says otherwise. An update may add aliases and links,
reveal the place and mark it visited. When the place came from play, an update may also change
its kind, building type and description, and give it a parent when it has none. A place from a
card, a lorebook or the player keeps its own details. No proposal renames a place, hides a place
the player knows, or sets a visited place back to heard of. An alias another place has, and a
parent or link that names no known place, are left out, and the rest of the proposal is kept.
The engine refuses a proposal with other fields, one the place's model refuses, one that changes
nothing, and any beyond 3. The turn is saved either way, and the log counts each of these
without quoting the model.

The player sees `New place: <name>` for each new place they may know, and
`Place revealed: <name>` for each hidden place the turn revealed. A hidden place is never
mentioned. Later prompts list up to 12 places the player knows at the end of the scene context,
and up to 8 hidden places only in the protected engine instructions. Each name is cut to 100
characters, and each alias and description to 200. Offline turns propose no places.

A direct turn can also say where the scene is now with a `move` proposal
(`client/lib/engine/src/move_proposals.dart`). It names one known place, or one the same turn
proposed, and has no other field. The place becomes the current place, and is revealed and marked
visited. When the place changes, the player sees `Now at: <name>`. The turn row keeps the place it
ended at, and a turn with no move keeps the last one. Offline turns make no move, but they keep
the place too. The play screen shows `Place: <name>`, and later prompts start the scene context's
place list with `Current place: <name>`. A hidden current place is never shown.

The Places page lists the places the player knows, each under the nearest place it is inside
that the player also knows. It marks the current place and places only heard of. A place's page
shows its kind, description, what it is inside and contains, its routes to known places, its
first and last visit as turn numbers, and the turns that ended there. Director mode also shows
hidden places and their director notes. When the stored places do not fit together, the list is
flat and has no routes.

The map shows the same places at their laid-out positions, each with its marker and name, and the
routes between them. It opens fitted to the page and centred on the current place. Drag to move
it, and pinch, scroll or use the zoom buttons to zoom. The current place has a ring and
`You are here`. Places only heard of are faded. Director mode also shows hidden places. Tap a
place to open its page. Open the map from the play screen's **Map and places** button or the `Map | Places`
switch.

Before the narration, a direct turn asks the model whether the action needs a narrative check
(`client/lib/engine/src/check_decision.dart`). This is a second, small request: the instructions,
the scene and beat, the end of the last narration and the action, with no SX-5 text, character
sheets or history, at most 200 output tokens, and light reasoning whatever the campaign's
reasoning switch (#517): a check decision never needs reasoning. The model answers that no check
is needed, or
names a kind of check (ability, skill or saving throw), an ability and a difficulty. It cannot
set a number: the engine gives each difficulty its target (easy 10, moderate 15, hard 20, very
hard 25), takes the player character's ability score from their stored mechanical state (10 when
none is recorded) and rolls. The dice depend on the turn's ID, so a turn that failed and is
tried again gets the same roll.

The player sees the roll before the narration, for example
`Dexterity (stealth) check: d20 12, ability +2 = 14 against 15. Failure.` The narration prompt
ends its system message with the result, after the protected layers, saying it is final, so
the narration follows it (#527).
The check is saved on the turn (`rules_results` and `outcomes`), and the conversation shows it
between the action and the narration whenever the campaign is opened. An answer that cannot be
read asks for no check and the turn goes on; if the request itself fails, the turn fails as it
would for the narration request (a refusal or a missing key; a free limit switches to the backup
as for the narration). A 5xx, a timeout, a network failure or a dropped stream is sent again
once first, then switches to the backup or fails, as for the narration (#530). A reply cut off at the output limit is an answer,
not a failed request (#517): when what arrived can be read, it is used; when it cannot, the
question is asked once more on the same provider and model with up to 3,000 output tokens
(`checkDecisionRetryOutputTokens`), and if that cannot be read either the turn goes on with no
check. The roll's seed is the same either way, and every request's usage counts toward the
session cost. The bonus comes from the player character's current mechanical state
(`CheckStats` in `client/lib/engine/src/check_stats.dart`, #565): the current card's ability
scores, proficiency bonus and skill and saving throw totals, so a level-up or an override on the
card counts at the next check, while hit points and conditions stay as the story left them. A
skill check uses the skill's own ability (Stealth is Dexterity, whatever ability the model
named) and adds the skill's total; a saving throw adds its save's total; an ability check adds the
named ability's modifier. When the player character has a fifth edition character sheet
(#406, [ADR-012](../decisions/ADR-012-srd-character-sheets.md)), a skill or saving throw the sheet
marks proficient shows the proficiency bonus (`proficiency +3`), and the rest of a total above
the modifier and proficiency, such as Expertise, shows as `other`. A check is rolled with
advantage or disadvantage (#571, `client/lib/engine/src/check_advantage.dart`) from the player
character's conditions and worn armor, as the SRD says: poisoned or frightened gives disadvantage
on ability checks (frightened applies while the condition is recorded, since the engine cannot
know whether the source is in sight), and armor whose rules give stealth disadvantage on Stealth
checks; prone hinders only attack rolls, which the engine does not roll. Exhaustion follows SRD
5.2.1: every check and saving throw takes 2 per level (at most 6), added to the other modifier and
shown on its own (`exhaustion 2: -4`). The check decision may also add `"advantage":
"advantage"` or `"disadvantage"` for the situation; any other value is ignored. Any advantage and
any disadvantage cancel. The roll shown to the player says why (`Dexterity (Stealth) check with
disadvantage (Chain Mail): ...`), and the turn's `rule_check` outcome keeps the sources and penalties.
A D&D 5e campaign's engine rules (#670, see House rules below) can turn each of these off and move
every target number.

Each direct turn also keeps the two characters' hit points and conditions
(`client/lib/engine/src/turn_mechanics.dart`). The engine instructions give both characters' current
hit points and conditions and ask for a `mechanical_change` proposal for each change the narration
makes: damage or healing by a whole number of hit points, or a condition added or removed, for
`player` or `npc`. The engine checks each proposal and applies it with `MechanicalStateEngine`, which
records it in the character's audit history with its source and reason. Hit points stay between 0
and the maximum. Damage that takes a character from above 0 to 0 hit points adds the
`unconscious` condition, and healing from 0 removes it, whoever added it (#567); the engine
records both in the audit history with the source `engine`. Conditions are free text,
matched without regard to case. At most 8 changes apply in a turn.

In a D&D 5e campaign the engine rolls the amount, and healing costs what the rules say (#1124).
A character with a sheet needs a healing spell on it and a slot of its level or higher, which is
spent (a higher slot rolls more dice); a potion must be carried and is used up; Second Wind needs
fighter levels (its uses are not tracked yet, #1133). A heal that cannot be paid for is refused.
A character with no sheet, and no inventory for a potion, heals as the story gives, and a source
the rules do not list costs nothing.

In a D&D 5e campaign the engine keeps the spell a character concentrates on (#1134), for the SRD spells that need it and a
caster who has the spell on their sheet. The check request says when an action casts one or lets it go. The slot is spent before
the story, a second spell ends the first, and a cast with no slot left is refused. Each time the caster is hurt the engine
rolls a Constitution save against 10 or half the damage. The spell ends when that fails, when they fall or are incapacitated,
and when its time is up: one of a minute after ten turns, when the clock moves, or when the fight ends. The conditions it put
on anyone end with it.

A spell cast from a higher slot, as in "with a 4th-level slot" or "at level 4", keeps that level while it is held: it does that
level's damage each time, and holds as many targets as that level allows.

Sleep takes two saving throws. A creature that fails the first can do nothing, and at the end of the next turn saves again or
falls asleep for the rest of the minute. Damage wakes it, as does someone shaking it awake in the story, or the caster losing
concentration. Elves, and creatures immune to Exhaustion, are not affected.

Completing a quest beat of the outline pays the player character, in a player's story played with dice (#1345): 10 gp at
levels 1 to 4, 100 gp at 5 to 10, 1,000 gp at 11 to 16 and 10,000 gp above, and in a campaign that levels by XP a quarter of
what the level takes. The amounts are AzeRPG's own. The story's own gift of coin or XP to the player that turn is passed over,
though what a sale brings is not, and items it gives still count. A skipped or invalidated beat pays nothing, and Undo takes the
reward back.

For twelve of them, such as Hold Person, Web and Suggestion, the engine also rolls the target's saving throw, before the story and
before anyone attacks. The player sees the roll and who is held. The spell ends when it holds nobody any more. With no foe on
record, and for every other spell, the story still tells what the spell does.

Some spells change numbers for those they are on. Bless adds 1d4 to the attack rolls and saving throws of the caster's side, and
Bane takes it from foes who fail their save. Shield of Faith adds 2 to an ally's armor class while it is held. Mage Armor, for 8
hours, gives one without armor a base armor class of 13 plus Dexterity, and putting armor on ends it. Barkskin, for 1 hour, keeps
an armor class at 17 or more. Neither of the last two needs concentration.

Hex and Hunter's Mark add 1d6 to each of their caster's hits on one target, necrotic for Hex and force for the mark. When
that target falls or flees, the next one the caster attacks takes its place, at no cost. A higher slot holds either for longer,
and a ranger casts Hunter's Mark free a few times between long rests (Favored Enemy).

The engine casts Shield by itself for a character who has it prepared, when 5 more armor class would turn a hit into a miss. It
takes their reaction and their lowest slot, and lasts until their next turn. It is never cast against a 20.

Blindness/Deafness and Charm Person need none either, and the engine rolls their saving throws. A target that fails against the
first is blinded for a minute, or deafened where the action asks for that, and saves again at the end of each of its turns. One
charmed cannot attack the caster, is easier for the player to sway if the player cast it, and is free again after an hour or with
the first damage, whoever deals it.

- A character's state starts as the `mechanical` section of the card the campaign plays them
  with (its own copy, or the saved character, #515), read when it is first needed. The campaign
  keeps a row in `mechanical_states` from the first change on, saved in the turn's own
  transaction, so the card is never changed and the same character can start fresh in another
  campaign.
- **Campaign state (#515, ADR-016).** Each turn reads a character's state as the campaign card's
  sheet values (maximum hit points, armor class, ability scores, level, proficiency and the rest)
  with the values the story keeps from that row: current hit points, conditions, the audit
  history, inventory and resources (`campaignMechanicalState` in
  `client/lib/engine/src/mechanics.dart`). So an edit of the campaign's card reaches the next
  turn, and what the story did to the character is kept. Current hit points above a lowered
  maximum are lowered to it.
- Narrative checks use the ability scores of that state, so a card's scores count from the first
  turn.
- A proposal the engine refuses is left out and the turn is saved, as for beat proposals: an
  unknown character or change, an amount that is not a whole number from 1 to 1000, a condition
  that is empty or longer than 100 characters, other fields, or damage or healing for a character
  with no hit points recorded. A proposal that would change nothing, such as healing at full
  health, is ignored.
- The player sees each change, for example `Ari takes 5 damage (7/12 hit points).` or
  `Edrin is now frightened.`, and the play screen shows a line for each character who is below
  their maximum hit points or has a condition, such as `Ari: 7/12 hit points · poisoned`.
- A snapshot keeps the states, so a restore puts hit points and conditions back.

Offline turns make no mechanical changes, but the play screen still shows the state the campaign
has.

A direct turn may also be saved with continuity warnings, where it contradicts what the campaign
has established (`client/lib/engine/src/continuity_warnings.dart`). They never block play: the
turn is saved as it would be without them, and the play screen shows each one after the turn's
narration. The engine notes three contradictions itself, from the state it keeps:

- The turn took the player character to 0 hit points: they are unconscious until healed. This is
  said once for each fall (#567), not on every turn they stay at 0.
- The story removed a condition from a character who did not have it.
- The story put a place more than one compass point away from where the map has it, and the
  player knows both places. The map is kept.

The engine instructions also ask the model to report others, such as an action that needs an item
the character does not have or contradicts a known world fact, with a proposal
`{"type": "continuity_warning", "updates": {"problem": "<one sentence>"}}`. The player reads it, so
the model is told to keep director-only information out of it. The engine keeps at most 3 a turn
and refuses one that is empty, longer than 300 characters, has other fields, or repeats another.
Warnings are saved in the turn's `outcomes` as outcomes that are not authoritative: they change no
state and are not counted as applied updates. Offline turns have none.

An offline turn runs the same steps with a templated narration in place of a model's reply. It
has no model to ask, so it rolls no checks. It
carries no proposals, so it leaves the engine state as it is, and the outline where it was.

A turn needs its campaign to be stored on the device (`campaign_not_found` otherwise), and a
direct turn needs both of its characters (`context_character_missing`).

### After the player character dies

The note that says they died offers to undo the last turn, to have someone
who can revive them do it (#1126), to carry on without them, or to **play as
someone else** (#1330): any living main or other NPC of the campaign, or a
new character: a saved player character who is not in the campaign, or one
made then.

- The chosen NPC becomes the player character. The dead one stays in the
  campaign as one of its other NPCs. Choosing the main NPC leaves the
  campaign without one.
- The new character has the dead one's XP. Gear and coin stay with the body.
- One who joins the campaign is raised to the dead one's level, with the
  app's choices for what each level leaves open. They bring what their own
  card carries. Their name must differ from everyone's in the campaign. The
  places and lore kept with their card are added.
- The next turn tells the narrator who died and who the player now plays.
- The age limits read whoever is the player, so they apply to the new one.
- Each switch is kept on the campaign with the turn it was made after.
  Undoing, or restoring, to before that turn takes it back, and one who
  joined with it leaves the campaign. Their saved card stays.

Relationship campaigns and game master stories do not offer it, and Story (no
dice) has no dice deaths.

## Play styles

Each campaign on the device is played in one of two styles (`client/lib/engine/src/play_style.dart`),
kept in its row's `play_style` as `rules` or `narrative`. The app names them **D&D 5e** and
**Story (no dice)** (#668); the stored values are unchanged.

- **D&D 5e** (`rules`), the default and the style of every campaign made before play styles: narrative
  checks, ability scores, hit points and conditions, as described above.
- **Story (no dice)** (`narrative`): no game mechanics. A direct turn asks for no check, so it makes one model request
  instead of two. The prompt's rules layer holds instructions to resolve every action through the
  story alone, never through dice, checks, hit points, conditions or statistics, in place of the
  rules text. It lists no hit points or conditions and asks for no `mechanical_change` proposals;
  any the model sends are ignored. Continuity warnings name no hit points. The play screen shows no
  status lines and no check results, and the journal marks no checks.

The style is chosen on the new campaign page, shown in each campaign's details on the resume page
with Advanced features on, and changed under **Play style** in the play screen's **Play
settings**; a change applies from the next turn. Switching keeps everything stored: hit points,
conditions and checks already rolled are hidden and unused while a campaign is Story (no dice), and
shown again when it goes back to D&D 5e. The style travels in the portable bundle. Offline turns,
which use no mechanics, are the same in both styles.

## Campaign types

Each campaign on the device is one of two types (`client/lib/engine/src/campaign_type.dart`), kept
in its row's `campaign_type`:

- **Adventure**, the type of a campaign with no main NPC and of every campaign made before campaign types: acts,
  scenes and beats with objectives to reach, as described below.
- **Relationship**: relationship roleplay, such as a friendship, a romance, a rivalry or family
  drama. The story follows the arc of the relationship between the player character and the
  primary NPC rather than a quest.

A new campaign with both a player character and a main NPC is a relationship that starts at
Strangers unless the player chooses otherwise (#1067). With Advanced features on, that also makes
its default play style Story (no dice); an adventure's is D&D 5e. Choosing a play style, or changing
the engine rules, before adding the second character keeps that choice. In Simple mode, **Off
(adventure)** makes an adventure, and so does a card suggested as one (#667). A row with no stored
type is still read as an adventure.

A relationship campaign differs in four places:

- **Outline.** In direct mode the outline's system message also asks for a relationship arc, such
  as meeting, growing trust, a test or conflict, a turning point and a resolution, with acts as
  its stages and beats as emotional milestones (a first confidence, an argument, a
  reconciliation) whose objectives say how the relationship should change. Offline, a template arc
  (`RelationshipOutlineProvider`) is spread across the acts, scenes and beats asked for; it always
  starts with meeting and, with more than one beat, ends with the resolution.
- **Prompt.** Every turn's engine instructions also tell the model to play the NPC as a person with
  their own feelings, boundaries and life, never a quest giver, to favour conversation, small
  moments and time passing, and to let the NPC's feelings change slowly and believably.
- **Beats.** While a beat is active, the model is also told that a beat is finished when the
  relationship changes the way its objective describes, not when a task is done.
- **Pacing.** A stalled scene's suggestion is worded for the relationship ("give the relationship a
  chance to move: ask a question, share something or let time pass") rather than "keep the scene
  moving".

The type is chosen on the new campaign page, and is not changed afterwards. Choosing
**Relationship** also picks the Narrative [play style](#play-styles), which the player can change
back. The type travels in the portable bundle.

### How the relationship is going

In a relationship campaign the player can follow the relationship while playing
(`client/lib/engine/src/relationship_status.dart`):

- **Where it is kept.** Every turn tells the model to keep how the primary NPC feels about the
  player character in its `npc_state` proposals' `relationships`, under the player character's
  name, from -1.0 to 1.0, changed in small steps. A score under `player`, `the player`, `you` or
  `user` is read too.
- **How fast it moves.** A turn's move from where the score began is limited (#1046). A larger
  change the model proposes is cut to the limit, and the rest of the turn's updates stand. A game
  master pair is limited the same way. The starting score and a status the player sets are not.
- **Kind and status (#1146).** A relationship campaign can be about a *friendship*, *romance*,
  *rivalry* or *family*, or be *open* (the default, and every campaign made before). It is chosen
  when the campaign is made and changed in Play settings (with Advanced features on), where the
  player can also set what the two are to each other now, from the kind's list:

  | Kind | Statuses |
  | --- | --- |
  | Friendship | strangers, acquaintances, friends, best friends, estranged |
  | Romance | strangers, friends, courting, partners, separated |
  | Rivalry | strangers, rivals, respected rivals, allies, enemies |
  | Family | close, distant, estranged, reconciled |

  A romance needs an age of 18 or over on both characters' cards, and content limits that allow
  romance; without them it is played as open. The kind is kept in the campaign's row as
  `relationship_kind`, and the status on the primary NPC's `npc_states` row as
  `relationship_status`, so Undo and restore put the status back. `relationshipStatusProblem` says
  which status the story may move to: it has to fit the feeling (no *partners* while hostile) and
  what they were (no *reconciled* without a rift). *Separated*, *estranged* and *distant* fit any
  feeling: either of the two can break it off. The player may set any.

  In a campaign with a kind, the story model is told the kind, its statuses and the one they have
  now, and may propose another with a `relationship_status` proposal. The engine checks it against
  the feeling the turn leaves. One it refuses changes nothing and gives a continuity warning, not
  repeated while the next turn asks for the same. With no status set, the model is asked to name the one that
  fits. A status the player sets while a reply is being written stays. An open campaign's prompt is
  as it was.
- **Pace.** A relationship campaign can be a *slow burn*, *steady* (the default) or *quick*,
  chosen when it is made and changed in Play settings (with Advanced features on). Above neutral the
  score climbs slowly, so strangers become close in no fewer than 85, 66 or 33 turns (#1142), and
  one turn's fall undoes at most four turns of climbing. At and below neutral a fall, and a climb
  back, go up to 0.07, 0.15 or 0.3 a turn.
- **Fights and crises.** When the judge (see *Follow the story*) says the two came through a
  fight, a rescue or another grave danger together, the score climbs eight turns' worth at once
  (0.06 at steady). The score reached that way is then hard to lose: at or below it, a turn takes
  off no more than one turn's climb. At most one counts in six changes of the score, and setting
  the relationship by hand clears it (#1142). Slow burn and quick also
  add a line to the engine's instructions. It is kept in the campaign's row as `relationship_pace`
  (#1050).
- **What the model is told.** Every turn states how the NPC feels now, with the score, in the
  per-turn instructions, so the fixed text stays cacheable (#1045). A game master pair states both
  directions. A relationship that did not start between strangers also has a fixed line saying how
  it stood when the story began.
  The latest three changes to the score go with it, each with its recorded reason, in the protected
  instructions only (#1047). In a game master pair this covers the primary NPC's feeling; the
  other direction is a fact and keeps no history.
- **On the play screen.** The first status line says how the NPC feels, in one of five bands, and
  how the last turn moved it, with no numbers: for example "Mara is warming to you (closer this
  turn)". The bands are *hostile* (-1.0 to -0.5), *wary* (to -0.15), *unsure* (between -0.15 and
  0.15, and before any score), *warming* (from 0.15) and *close* (from 0.5). The move is worked out
  from the NPC's update history, so it follows a restore. In a campaign with a kind the bands and
  scores are the same, and the words fit the kind (#1147), here and on the NPC state page:

  | Kind | Hostile | Wary | Warming | Close |
  | --- | --- | --- | --- | --- |
  | Open | is hostile toward you | is wary of you | is warming to you | is close to you |
  | Friendship | is hostile toward you | is wary of you | likes you | cares deeply about you |
  | Romance | is bitter toward you | is guarded with you | is falling for you | is in love with you |
  | Rivalry | despises you | distrusts you | is coming to respect you | respects you |
  | Family | is bitter toward you | is guarded with you | is opening up to you | is devoted to you |

  Between wary and warming every kind says "is unsure about you". A rivalry's move is "on better
  terms" or "on worse terms" instead of "closer" or "more distant". A followed character's line has
  the words of an open campaign, as the kind is about the primary NPC, and what the story model is
  told does not change with the kind.
- **After a turn.** Nothing is listed below the story about the NPC, not even
  `Applied state updates: N` ([#479](https://github.com/mthous72/AzeRPG/issues/479)): the story
  shows how the NPC feels, and the status line above tracks the relationship. Before #479 each
  change was listed ("Mara trusts you more", "Mara feels more hope"), which told the player what
  the narration should show. The NPC state page still shows the NPC's emotions and memories.
- **In the journal.** A turn that first brings the relationship to *warming* or *close* (a band it
  never reached before) has the `event_type` `relationship_milestone`, shown as "A milestone in
  the relationship". A fall to a colder band is `relationship_setback` ("A setback in the
  relationship"), and a climb to a warmer band that is no milestone, such as one it had fallen
  from, is `relationship_recovery` ("The relationship is mending", #1148). Those two need the score
  to be 0.05 past the band's edge, so a relationship at an edge is not marked every few turns.
  Where the journal has each relationship is saved on the NPC state's row
  (`relationship_standing`, beside `state`), so it does not depend on the update history, which is
  cut in a long campaign. A turn on which the story changes the status is
  `relationship_status:<status>`, shown as "They are now partners" over anything else the turn did;
  the first status named says what they already were, so it marks nothing (#1146). The player setting the relationship marks nothing. A turn that finishes a beat of the arc stays
  `beat_finished`, unless it also breaks a promise, which is `promise_broken` ("A promise was broken",
  #1152).

**Promises and plans** (#1152) are kept in a relationship campaign until they are met or broken
(`client/lib/engine/src/commitments.dart`). Adventures have none.

- **Made.** The reply proposes a `commitment`: who promised whom, what, and when, in days from today
  and a part of the day. The app works out the story day from the clock, so the model does no sums.
  It keeps at most two a turn, only between characters it knows (one of the two may be a passer-by),
  only when the player's line or the story said it, and not one that is already open.
- **In the prompt.** Every turn lists up to eight open ones, outside the fact limits, those whose
  time has come first, and the last three that were kept or broken. When the time comes or has gone
  by, the end of the prompt asks for it to be spoken of, unless one of the last three replies did. It
  stops asking three days after. It never decides for the player's character whether they keep one.
- **Settled.** The reply proposes `kept`, `broken` or `moved`. The app takes it only for an open
  promise, and only when the player's line or the story names what was promised, so none is broken
  without the player reading of it.
- **What a broken one does.** The journal marks the turn. When the player's character broke a promise
  to the main NPC, the NPC's feeling falls by a full step of the campaign's pace. An NPC who breaks
  their own is remembered for it, but does not like the player less for it.
- **The player** sees them at the top of the journal, with when each is due, and can remove any. A
  removed one leaves the prompt and is not made again.

They live on the turns that changed them (outcome `commitments`), so Undo, restore, branches and
exports need nothing more.

A player's relationship campaign can follow up to two more of its NPCs (#1158), chosen on the
campaign's NPCs page with **Follow**. Each has their own feeling about the player character, kept
as a relationship fact with its history: the same step limit, recent reasons, status line and
journal milestones as the primary NPC's. The model is also asked to keep what the followed NPCs
and the primary NPC feel about each other, for director mode only unless shown openly; those
feelings have the step limit and no status line. A child is never followed. A campaign that
follows none plays as before. Game master stories follow their pair only.

An adventure is as before.

### When the arc is finished

Once every beat of a relationship campaign's approved outline is finished, a note under
the story offers how to go on (`ArcService`, #1156). A game master story has no choice.

- **New chapter** plans the next arc with the last outline's shape and starts it at once,
  with no review page. It is planned from how the relationship stands now, never from a
  first meeting.
- **Keep playing** plays on with no arc: turns carry no beat instructions. Sending an
  action without choosing does the same.

Nothing ends a story (#1457): a player who is done stops playing, and no ending is
recorded. That the player has chosen to keep playing is kept in the campaign's row as
`arc_end`.

## Content limits

Besides the free text content boundaries in its settings, each campaign on the device can have
structured content limits (`client/lib/engine/src/content_limits.dart`), kept in its row's
`content_limits`:

- **Romance**: on or off. Off keeps every relationship non-romantic.
- **How explicit**: *fade to black*, which cuts away before anything sexual, or *suggestive*,
  which allows affection, romantic tension and kissing but nothing explicit. Explicit content is
  only in Explicit mode, below. The Google Play build has no such choice: it always fades to
  black, also for a campaign set to *suggestive* or with no limits stored.
- **Themes to avoid**: up to 12 short themes the story leaves out.
- **If a limit is reached**: the NPC *steers away* in character, or the narrator *steps out* of
  the story, says so plainly and offers to continue another way.

The limits are written as text in the protected safety layer of every direct turn and outline,
after the content boundaries. Campaign instructions are player text in a separate user message,
so they cannot override them (ADR-006). The safety layer always ends with an adults-only rule:
romantic or sexual content only between adult characters, never with a child or a character who
is or seems under 18, whatever the settings, the campaign or the player say. The requests that
write character or story text (campaign fill, character generation and card reading, the story
summary and the NPC action draw) carry the same rule (#1049).

A card can also record a character's **age** (`extensions.story.age`), and an age the card's text
states (an `Age: 17` line, "she is 17 years old", "a high school student") is read too
(`character_age.dart`). No sexual content with a minor, ever, so this fails closed:

- Explicit mode needs **every** character recorded or stated to be 18 or over, or under 18. With
  an age unknown the campaign plays fade to black, and Content limits names each character with no
  age, with a button that opens their card.
- A child may be in an Explicit campaign, but never in the scene (`scene_presence.dart`). A child is
  there until a reply's `scene_cast` report leaves them out without the turn naming them, or the
  player says so under **Who's here** in Content limits. It is worked out from the saved turns, so
  Undo takes it back. While a child is there, the turn is sent with Explicit mode off and told to
  write nothing sexual.
- A player character under 18 is in every scene, so turns romance and Explicit mode off.
- Outlines and story maps have no scene: any child in the campaign keeps them from being Explicit.
- Each turn is also checked in code (`age_gate.dart`): sexual words are refused, in the player's
  input and in the reply before it is shown or saved, when a child is in the scene, is named in that
  text, is reported there by the reply, or the text speaks of a child. The check matches plain words
  and does not catch euphemism. A child with no card is known only from the model's report.
- A card's sexual greeting or example lines are used only where every character is a known adult.
- The Google Play build refuses sexual content between adults too, in play and in anything
  imported, typed in or filled in (#251, see
  [the sexual content check](../architecture/prompt-assembly.md#the-sexual-content-check)).

A campaign with no limits stored gets that rule alone. A new campaign stores the defaults its
settings show (romance on, fade to black, steer away) when none are chosen (#1048); campaigns saved
without limits stay as they are.

The limits are set, optionally, on the new campaign page, and changed under **Content limits** in
the play screen's **Play settings**; a change applies from the next turn. They travel in the portable
bundle. Offline turns, which ask no model, are unaffected.

**Explicit mode** (#676) is a sub-menu of Content limits, on the new campaign page and in the
play screen's dialog, with one switch, off by default for every campaign. It is stored as
`explicit_mode: true` in the row's `content_limits` (left out while off, so older limits read and
export unchanged). The first time it is turned on on a device, the app asks "Explicit mode is for
adults only. Are you 18 or older?"; the answer is a device setting (`explicit_mode_adult_confirmed`),
never exported or backed up, and Cancel leaves the switch off. While it is on, Content limits shows
"Explicit mode is on" in place of the romance, explicitness and limit-handling choices, and the
safety layer holds only the themes to avoid and the adults-only rule: no romance, explicitness or
limit-handling text. The adults-only rule is always sent; nothing removes it. While it is on, the sub-menu also has a **Heat** selector (#698): *sensual*
(desire and touch, direct but not graphic), *explicit* (graphic, plain words; the default) or
*intense* (as explicit, with coarse language and dirty talk in dialogue and longer scenes). It is
stored as `heat` in `content_limits`, only while Explicit mode is on and not the default, so older
limits and builds read unchanged. Its text, which asks for intimate scenes to be written in full
with no cutting away, no disclaimers and each character in their own voice, goes in the safety
layer of story turns only, after the themes and before the adults-only rule, which still ends it;
outlines and story maps do not get it. The sub-menu says in
one line that the model provider's own policies and filters still apply; a refused reply is shown
as any provider error. A change applies from the next turn, and restoring a restore point leaves
it as it is (the setting is in the campaign row, not the engine state a restore point keeps).

A build made with `--dart-define=AZERPG_EXPLICIT_MODE=false` (default on), such as a store build
that cannot allow explicit content (#251), has no sub-menu and plays a campaign that has Explicit
mode on with the default limits (fade to black, steer away) and its themes to avoid. An imported
campaign keeps Explicit mode on only on a device that has had the 18+ confirmation; otherwise it
is imported with it off, and the import message says so.

Explicit mode's own code (the heat text, its switch, the refusal warning and the refusal fallback
picker) is in `client/lib/explicit/`. Shared code reaches it only through
`client/lib/explicit_feature.dart`, which is a constant null in a build without Explicit mode, so
the release compiler leaves that folder out of the app. `client/test/explicit_boundary_test.dart`
fails when other code imports it.

## House rules

Each campaign on the device can have house rules (#670, `client/lib/engine/src/house_rules.dart`):
the player's own rules as free text, such as "Never ask for a roll in social scenes", kept in its
row's `house_rules`, at most 2,000 characters. They work with every play style: D&D 5e and Story
(no dice).

- **In the prompt**: a "House rules" section right after the play style's rules, in the protected
  rules layer of every direct turn, and after the instructions of the request that decides whether
  an action needs a check. It says the house rules replace the standard rules wherever they
  conflict, and cannot change the content and safety rules, which follow in the safety layer. The
  text is the player's, so each line is sent as a list item with its whitespace run together: it
  cannot start a heading of its own. They are in the fixed text a provider caches (#532), since they
  rarely change.
- **Empty** house rules send nothing, so the prompt is exactly as before.
- **Where**: the new campaign page, under the play style, with Advanced features on, and the play
  screen's **Play settings**, under **House rules**; a change applies from the next turn. The box shows about how many
  tokens they add, counted as the engine counts (#589). Simple mode shows neither (ADR-013).
- **Default**: the Campaign settings page (the defaults for new campaigns) has the same box, with
  Advanced features on. Its text, kept in the `default_house_rules` setting rather than the default
  prompt settings, fills the new campaign page's box; the player may edit or clear it there, and the
  campaign keeps its own copy. Changing the default never changes a campaign already made. An empty
  default is not saved, so nothing changes until one is set.
- **Carried**: exports, imports and backups carry them. Each restore point keeps the house rules its
  turn was played under, so Undo and a restore put them back. A change made after the last turn and
  not yet played is kept, so Regenerate plays the turn again under it.

They are not the campaign's **Instructions** (`custom_instructions`), which stay general guidance in
the campaign layer.

### Engine rules (D&D 5e)

Text cannot change what the engine computes itself, so a D&D 5e campaign also has **Engine rules**
(#670, `client/lib/engine/src/engine_rules.dart`), each defaulting to the 5e rule. They are the rules
the engine applies to a check today (#565, #571):

| Rule | Default | Off or changed |
|---|---|---|
| Conditions give disadvantage | on: poisoned or frightened gives disadvantage on ability checks | no disadvantage from conditions |
| Conditions fail saves | on: paralyzed, petrified, stunned or unconscious fails Strength and Dexterity saving throws without a roll; the check shows what the conditions imply (incapacitated, prone, Speed 0) | no automatic save failures |
| Armor hinders Stealth | on: armor with stealth disadvantage gives it on Dexterity (Stealth) | no armor disadvantage |
| Exhaustion penalty | on: -2 per level on every check and saving throw | no exhaustion penalty |
| Long rest lowers exhaustion | on: finishing a long rest removes one level of exhaustion (the highest, if there are several) and the rest says so | a long rest leaves exhaustion alone |
| Advantage from the situation | on: the check decision may ask for advantage or disadvantage | the request leaves that line out, and any call is ignored |
| Check difficulty | as written: easy 10, moderate 15, hard 20, very hard 25 | -5 to +5 added to every target number |

- **Stored** in the campaign row's `engine_rules`, holding only the rules that differ from the
  default (`{"armor_stealth_disadvantage": false}`); a campaign on the 5e rules has no key. Unknown
  keys and values of the wrong type are ignored and the difficulty is kept within -5 to +5, so any
  stored value reads.
- **Shown**: a check made under a changed rule says so after its outcome, naming only the rules that
  changed that check: `Dexterity (Stealth) check: d20 9, ability +2 = 11 against 17. Failure. House
  rules: no armor disadvantage; DC +2.` The narrator's `[rules result]` carries the same line, and
  the turn's `rule_check` outcome keeps them in `house_rules`, so a loaded turn shows them again.
- **Where**: under the House rules box on the new campaign page (Advanced features on) and in the
  **House rules** section of **Play settings**, for the D&D 5e play style only: Story (no dice) rolls
  nothing. A change applies from the next turn.
- **Carried**: exports, imports and backups carry them; restore points keep them with the house
  rules text, so Undo and a restore put them back, each on its own, and a change not yet played is
  kept.
- **Default** engine rules change nothing: the check-decision request, the check and its line are
  exactly as before.

Not settings yet: the 0 hit point rule (#567; death saves, #568, will bring the 0 hit point
options), the target numbers per difficulty (the difficulty change covers them), and rules the
engine does not compute, such as natural 20s and 1s, which are no part of a check in 5e. Later 5e
features add their own options here, such as rests (#569) and levelling (#572).

## Outlines on the device

`OutlineService` (`client/lib/services/outlines/outline_service.dart`) generates a campaign's
outline from a brief, a mode (guided, freeform or surprise me) and the numbers of acts, scenes
per act and beats per scene. An outline has 1 to 3 acts (#410); outlines saved earlier with more
acts still load and play. It saves the result in the local database as the campaign's next
outline version, a draft for the player to review.

In direct mode a model writes the outline. The system message holds the outline instructions,
the reply format, the campaign's places, its characters' cards (#411) and the campaign's content
boundaries and [content limits](#content-limits); the campaign, the brief and the constraints are
user content. The cards are the player character's, the primary NPC's and the other NPCs', up to
8, each as pruned JSON (`client/lib/engine/src/outline_cast.dart`): no images, bookkeeping,
greetings, dialogue examples, lorebooks or very long fields, and at most 3,000 characters per
card. When no character card can be read, the system message is as it was before. The model writes only text: the engine builds the acts, scenes and
beats, their IDs and links, and starts every beat as planned. A reply is refused
(`outline_invalid_reply`) and nothing is saved when it is not in the format, has the wrong number
of acts, scenes or beats, or repeats director notes in a player summary. Asking again can
succeed. The request is given the output tokens an outline of its size needs, even when the
campaign's limit for a turn is lower.

In offline mode the engine's template outline is saved. It needs no network, and its text does
not reflect the brief or the characters.

`OutlineService.review` records the player's decision on a draft. The latest version the player
accepted is the approved outline, the one the campaign is played by; a draft or a rejected
outline does not steer play. Accepting an outline starts it: its first planned beat becomes the
active beat.

The outline itself records where the campaign is. The active beat is the beat whose status is
`active`, and its scene names it in `active_beat_id`; the act and scene are the ones that hold
it. When no beat is active, the position is the first planned beat in story order (acts, then
their scenes, then their beats). There is no second record of the position, so it is saved,
exported and imported with the outline. Each direct turn's prompt carries the active scene and
beat, and the conversation screen shows the scene's title and the beat's objective above the
history.

A scene has stalled when four turns or more were played on its active beat without the beat
finishing (`client/lib/engine/src/stall.dart`). The turns counted are the saved turns whose time
is later than the beat's latest move to active, so the count follows a restore, and a turn saved
with no time is not counted. The conversation screen then shows a pacing suggestion under the
scene: the engine's own wording, which names the scene, the beat and the beat's objective and
never the director's notes. The suggestion is advice only. It sends nothing and changes nothing
in the outline, and the player can dismiss it; a dismissed suggestion stays away until play
reaches another beat or the screen is opened again. Offline turns never finish a beat, so in
offline mode every beat is offered the suggestion after four turns.

A snapshot keeps a campaign's latest outline version, and the approved outline as well when a
newer draft comes after it. So a restore puts the outline back where the kept turn left it:
beats that later turns finished are active or planned again. A snapshot taken before turns could
move an outline holds the latest version only, which was enough then: the approved outline did
not change between turns.

The player can also change an outline's shape (`client/lib/engine/src/outline_edits.dart`):

- **Split** adds a new planned beat after a beat. The beat itself stays as it is, and the new
  beat names it as its parent.
- **Replace** puts a new beat in a beat's place. The old beat is kept with the status
  `replaced`, and its last transition names the new beat. When the old beat was the active one,
  the new beat is active and play continues with it.
- **Move** swaps a planned beat with a planned neighbour in its scene.

A beat that is planned or active can be split or replaced. Only planned beats move, and only
past other planned beats, so the story already told stays in order; beats do not move between
scenes. A finished beat is history and cannot be changed. Each of these changes is saved as the
campaign's next outline version, with its source and reason in the change history, and the
version it was made from is kept. The new version has the review status of the one it was made
from: made from the outline in play, it is the outline in play, and play goes on from the same
beat (or from the new beat that replaced it). An edit to a beat's title and summary still
changes the version in place.

The outline review screen (`client/lib/screens/outline_review_page.dart`) is where the player
does this. It opens from a campaign's row in **Resume campaign** and from the play screen's
**Outline** tab of the Story page, which **Recap** opens (#955, Advanced).

- A campaign with no outline shows a form: the brief, the mode, and the numbers of acts, scenes
  in each act and beats in each scene.
- A campaign with an outline shows its newest version: its status, which version the campaign is
  played by, and each act, scene and beat with its objective and player summary. Director notes
  are shown only in [director mode](#director-mode).
- The player can edit a beat's title and summary, approve the outline, or regenerate. Each edit
  and approval is recorded in the outline's change history.
- Each beat that may be changed has a menu to split it, replace it, or move it earlier or later.
  The menu offers only what the engine allows for that beat. The result is shown as the new
  version, with a note that the earlier version is kept.
- Regenerating saves a new version and keeps the old ones. Approving a version while another is
  in play asks first, because play then continues from the first beat of the new outline.
- If the outline is gone when the player acts on it (a snapshot was restored, for example), the
  screen says so and shows what the campaign has now.

## Director mode

A campaign's outline and its NPC's state hold a director-only layer: the director notes of
scenes, beats and their possible outcomes, the NPC's private notes, and the memories,
relationship records and world facts hidden from the player. Director mode shows that layer.

- It is a setting of each campaign on this device, off by default
  (`client/lib/services/settings/director_mode_store.dart`). It is kept in the local database's
  settings under `director_mode:<campaign id>`, so it survives a restart.
- The outline review screen, the NPC state screen, the journal screen and the play screen's
  [Last prompt](#last-prompt) view each have a **Director mode** switch, which says what it
  reveals and that these are spoilers. The switch on any of them sets the same setting.
- With it on, the outline screen also shows the director notes of each scene and beat and of
  their possible outcomes, and the NPC state screen also shows the private notes, the card's
  [guarded topics](characters-and-places.md#characters-without-game-statistics) and the hidden
  relationships, memories and world facts, and the journal also shows the director notes of
  each entry's scene and beat. Every such text is marked `Director only:`. The Last prompt view
  shows the prompt the latest story turn sent, under one `Director only:` note.
- With it off, both screens show what they did before, and the NPC state view holds no
  director-only text at all. The Last prompt view shows only the switch.
- It changes only what these screens, the play screen's Last prompt view included, show. A
  turn's prompt is the same either way: what the model is given as public never includes the
  director-only layer.
- It is not part of the campaign. An exported bundle does not carry it, so an imported
  campaign starts with director mode off.

## Last prompt

With Advanced features on, a campaign played in direct mode has a **Last prompt** entry (#471):
on the play screen, **More** > **Behind the scenes** > **Last prompt**. It stays enabled while
a turn plays. It opens a page with the prompt the latest story turn of this play session sent to
the model.

- With the campaign's [director mode](#director-mode) off, the page shows only the director mode
  switch. The prompt can name hidden places and holds the engine's own layer, so it is a spoiler.
- With it on, the page shows the total ("About N tokens in M messages") and each message, by
  number and role, with its layers (`[engine]`, `[scene]`, `[Story so far]`, `[Recent turns]` and
  so on). Each message and layer has an approximate token count: characters / 4.
- **Copy prompt** puts the exact prompt text on the clipboard, as `<system>` and `<user>`
  blocks.
- The prompt is held only in the play screen's memory. It is never saved, cached, exported,
  logged or put in a crash report, and it is gone when the play screen closes. A failed or
  cancelled turn keeps the prompt it sent; only the next story prompt replaces it.
- It is the narration prompt only: the request that asks whether an action needs a check is
  not shown. An opening is a story prompt too: a generated one, and a card greeting the model
  rewrites (#477). A turn replayed from storage and an offline turn send no prompt, so they leave
  the view as it was. Offline mode has no Last prompt action.

## Story text size

The play screen's **Text size** button, at the start of the input row, opens a small panel to
make the story text larger or smaller (#418).

- It scales the story text only: the transcript (narration, player turns, the narration being
  streamed, check results, continuity warnings and the empty-state lines) and the input line.
  The app bar, the header rows (recap, place, scene, character status, pacing suggestion), the
  check summaries under the transcript, the banners and the panel itself
  keep their size.
- The sizes are 80, 90, 100, 110, 125, 150, 175 and 200 percent. The panel has **Smaller
  text**, the size now, **Larger text** and **Reset** (back to 100%). It stays open while the
  size changes, so the text can be watched as it changes.
- It stacks with the system text size: at system 200% and story 150%, story text is shown at
  300%. A non-linear system scale (Android 14 and later) keeps its shape.
- It is one setting of this device, used by every campaign. It is kept in the local database's
  settings under `story_text_size`, so it survives a restart
  (`client/lib/services/settings/story_text_size_store.dart`). It is not part of any campaign:
  a campaign export does not carry it (a full backup does, #560), and deleting a campaign keeps
  it.
- On desktop, Ctrl + (or Ctrl =, or Ctrl and numpad +) makes the text larger, Ctrl − (or numpad
  −) smaller, and Ctrl 0 (or numpad 0) resets it. The shortcuts also work while the input line
  has focus, and type nothing into it. They do nothing while a dialog or another screen is on
  top of the play screen.
- Each change is announced to screen readers ("Text size 125%"), also at the smallest or
  largest size. On Android the panel's size readout is a live region instead, because Android
  has deprecated announcement events; a hardware-keyboard shortcut with the panel closed is not
  spoken there.

## Time in the story (#1110)

Every campaign keeps a day and a time of day, starting on the morning of day 1. Each reply is
asked to propose `time_passed` with `moments` (nothing), `minutes` (10), `hour`, `hours` (4 hours) or `day` (until 8 the next morning); the engine adds it,
and a rest takes at least its own time (1 hour short, 8 hours long). So does a journey, a sleep until
morning or a timed wait that the player's line plainly states, in English; questions, plans,
memories and speech are passed over. Time the line says runs into the evening reaches 7 in the
evening. The prompt states the day and
part of day each turn. The clock is kept on the turn that moved it (outcome `world_clock`), so Undo,
restore, branches and exports need nothing more. It stands still during a fight. Promises
are due by it (#1152), and the journal tells their times from it. No screen shows the clock itself,
and nothing reads it for rest limits or durations yet.

## Memory enhancement: finding memories by meaning (#1088, #1167)

**Settings > Memory enhancement**, **Tools > Memory enhancement** on the home screen, or the
optional item on **Get started**, offers an optional model that lets the story find a memory when the player
uses other words for it ([ADR-025](../decisions/ADR-025-on-device-memory-model.md)). On Windows and
Android, on a device with at least 4 GB of memory. The download is 105 MB, can be cancelled,
turned off and removed, and is kept in `models/` under the app's support folder. Story text never
leaves the device. Without it, or if it fails, memory works by matching words, as before. Where it
can be used and is not downloaded, a banner at the bottom of the home screen says so until the
player answers it.

## Narration variety

On by default for each campaign, with or without Advanced features. It keeps the narration from
settling into the model's likeliest wording (`client/lib/engine/src/narration_variety.dart`,
[playtest](../research/narration-variety.md)):

- **Opening:** when no card greeting or opening hook is used, one extra request asks for five ways
  to open and the engine draws one. If it fails, the story opens as before.
- **Later replies:** the app counts the phrases, first words, gestures and endings the last replies
  overused, and asks the narrator to leave them out. This makes no request. It also counts
  (#1241) refrains of two or three words that three replies share, a character's full name said
  aloud in three of the last five replies, and replies whose speech says the player's own words
  back (two of the last five). On DeepSeek flash a named refrain goes from the next reply, and
  the full-name part is untested. Apart from this setting, every turn of a story with a player
  ends its player action with a standing rule against saying the player's words back
  (`echoDirective`), which took that from 65% of replies to 13%
  ([playtest](../research/narration-variety.md)).
- **Where**: the play screen's **Play settings**, under **Narration variety**, with Advanced
  features on. Kept on this device (`narration_variety:<campaign id>`).

## Advanced features

**Advanced features**, a switch on the **Settings** screen (**Settings** on the home screen), turns
the app's advanced features
on or off (#430, [ADR-013](../decisions/ADR-013-simple-mode.md)). Off, the app is simple mode:
import your cards and play. On, it is the full app.

- It is off by default, on a new install and also after an upgrade from a build without it.
  The switch is on the Settings screen either way.
- It is one setting of this device, used by every campaign. It is kept in the local database's
  settings under `advanced_features`, so it survives a restart
  (`client/lib/services/settings/advanced_features_store.dart`). It is not part of any
  campaign: an exported bundle does not carry it, and deleting a campaign keeps it.
- If it cannot be saved, the change still applies until the app closes, and the home says so.
- **Start-up (#789, #936).** The app opens in the mode used last, Simple on a first install; the
  Simple / Advanced screen is gone (#936). **Settings › Start-up mode** (**Same as last time**,
  **Always Simple**, **Always Advanced**) changes it; the setting is `startup_mode` in the same
  settings, with the same rules (`client/lib/services/settings/startup_mode_store.dart`).
  Unreadable, it is the mode used last.
- **Get started (#1165).** A first install (no campaign, and `starter_quests_shown` unset) opens
  on a checklist: **Connect your storyteller** and **Start your first story** (**Starter quests**,
  **Use my own character card**, **Make my own campaign**, all off until a storyteller is
  connected), and the optional **Memory enhancement** and **Hear your story better** (#1166: this
  device's voice and the natural voice, each to hear and choose, **Read new replies aloud**, and
  **More voices** for the full settings; see [Read aloud](read-aloud.md)). It also offers
  **Already have a backup? Restore it** (the same restore as under Tools) and the optional
  **Make it yours** (#1168: story text size with a sample, theme, Simple or Advanced). Each state is read from the saved key and the stories, not from a flag. **Explore
  first** goes home. Until a storyteller is connected the home shows **Finish setting up**; the
  page is always under **Tools › Get started**. The usage log notice sits at the top of it.
  Closing the app on the page opens it again next time.
- **Starter quests (#936).** The screen offers **A D&D adventure** (*The Lantern Road*: a level 1 fighter with a
  full SRD sheet, and one NPC), **A relationship story** (*Harbour Lights*: Story (no dice), starts
  at Strangers, romance allowed, Explicit mode off for the campaign) or **Skip**. One tap makes
  an ordinary campaign. Showing it sets the device setting `starter_quests_shown`, and it
  stays under **Tools › Starter quests**. The content is
  `client/assets/starter_quests/starter_quests.json`.
- It changes only what the screens show. Every turn saves the same memory either way, and
  turning it on shows everything saved while it was off. The play screen (#431), creation
  (#432, #433), the key step (#434), the home and the campaign list (#435) and the Campaign NPCs
  screen (#436) are simple.
- **The home.** Both modes have **Settings** and **Tools**. Off, it shows **New campaign** and
  **Continue** on the closed books. **Tools**
  holds **Get started**, **Providers**, **Characters**, **Starter quests**, **Memory enhancement**, **Back up
  everything**, **Restore from backup** (#560, in both modes; see
  [Backup and restore](backup.md#backup-and-restore)), **Check for updates** (on a build with an
  update channel) and **Credits and licenses**. **Campaign settings** and **Crash reports** are
  hidden. Credits and licenses shows in both modes, because the SRD 5.2.1 CC-BY and the font
  licenses require attribution. On, the home is **New campaign**, **Resume campaign** and
  **Campaign settings**, and **Tools** adds **Crash reports** (#435, #449). **Turn events** is not
  on the home screen: it is on the play screen, under **More** > **Behind the scenes** (#956).
- **Continue.** Off, the campaign list is titled **Continue**: tap a campaign to play it, open
  its **Edit characters** (#515), or **Delete** it (it asks first, without suggesting export). **Refresh campaigns** stays. Import,
  **Export all campaigns**, and each campaign's Export, Outline, Journal and **Restore snapshot**
  are hidden (#435).
- **The play screen.** Off, it shows the story, the input row with **Text size** and **Send**,
  **Recap** and **Characters** (icons at every window width, #514, with **Edit** on each
  character, #515), **Stop** while a turn plays, the pacing
  suggestion, check results in the story, and the banners that
  say play needs OpenRouter or a turn failed (with **Retry** and **Dismiss**). **Dismiss** on a
  failed turn checks whether it was saved; if not, it drops it and puts the action back in the
  input row (#509). **Campaign NPCs**, **Reload campaign**, **Export story** and **Read-aloud
  settings** are under **More** at every window width. A thin progress bar
  shows while a turn plays. The place, scene and objective, character status, turn outcomes,
  continuity warnings, **Play settings**, **Map and places**, **Behind the scenes** and the Story
  page's Journal and Outline tabs are hidden; the story's state is still worked out and saved
  each turn. On, the buttons are **Play settings**, **Recap**, **Characters**, **Map and places**
  and **More**, which holds **Reload campaign**, **Export story**, **Read-aloud settings** and
  **Behind the scenes** (the status line, session cost, **Last prompt** and **Turn events**).
- **The character step.** Off, setting up a new character only imports a card (#433). The file
  picker opens as the page appears; cancelling it goes back. A card that can be used shows a short
  review: its portrait when the file is a PNG, its name and the first four lines of its
  description, with **Use this character** and **Choose another**. A card that cannot be used
  shows one sentence and **Choose another**:
  - `This file is too large to be a character card (limit 20 MB).`
  - `This file cannot be read as a character card.`
  - `This card has no name, so it cannot be used.`
  - `This card has errors that stop it from being used.`

  A card with a lorebook or a `# Locations` section is followed by a short lorebook screen: one
  dense row per entry, its name and **Place** / **Lore** / **Skip**, places listed first, then
  lore, then skipped entries, **Show places from the start**, **Skip** and **Keep** (#356, #474).
  The review then says what was kept, such as `2 places and 4 lore entries from the lorebook.
  Places are hidden until the story reveals them.`

  **Randomize**, **Generate with LLM**, **Suggest fixes**, the sheet builder, the card form and
  the diagnostics, provenance and preserved-data panels are hidden. **Use this character** saves
  the card exactly as the full app does, with its provenance and preserved data, and a PNG
  card's picture as the character's portrait (#1365). Editing a saved character keeps the full editor.
- **Campaign NPCs.** Off, the screen lists the campaign's other NPCs, each with its name, status
  line, **Edit** (#515) and **Remove** (#551, which asks `Remove <name>?` first), and one **Add NPC
  card** button (#436). It opens the import-only
  character step at once; **Use this character** adds the NPC to the campaign, and the next turn's
  prompt includes it. A campaign has at most 6 NPCs here, counting the main NPC: at 6 the button
  is disabled with `A campaign can have at most 6 NPCs.` A card whose name the player character,
  the main NPC or another NPC already has, without regard to case, is refused with
  `Another character is already called <name>. Choose a different card.` The card stays in the
  device library. An NPC added to a campaign with no main NPC joins the others; it is never made
  the main NPC. The main NPC is not listed, so it cannot be removed. Removing an NPC keeps its
  character on the device. Picking saved NPCs is hidden.

## Journal on the device

Each turn played on the device, direct or offline, saves a journal entry in the turn's own
transaction (`turnJournalEntry` in `client/lib/engine/src/journal.dart`). The entry holds what
the player did (`Turn: <action>`) and the narration the player was shown, cut to the lengths a
journal entry allows. It needs no model request. It names the act, scene and beat the campaign
was at when the turn was played (`act_id`, `scene_id`, `beat_id`): for a turn that finishes a
beat, that is the beat it finished. A campaign with no approved outline, or one whose outline
is finished, has entries with no place. An entry's `event_type` is `beat_finished`,
`relationship_milestone`, `relationship_setback` or `relationship_recovery` (a relationship
campaign only), `state_update`, `rule_resolution` or
`narrative`, the first that applies. A restore removes
the entries of the turns it removes, and the portable bundle carries the journal.

The journal screen (`client/lib/screens/journal_page.dart`) shows the campaign's turns in
order, oldest first, as its timeline. It is the **Journal** tab of the Story page, which the
play screen's **Recap** opens with Advanced features on (#955), and it also opens
from each campaign's row in **Resume campaign**, beside **Restore snapshot**, in offline and
direct mode. It reads the local database each time it opens
(`client/lib/services/journal/journal_service.dart`).

- Each turn is one entry: its number, what the player did, what happened, the beat it was
  played on, and a mark when it finished a beat, changed the NPC or rolled a check.
- A heading names the act and scene where the scene changes.
- An entry shows `Place: <name>`, the place its turn ended at. It is read from the turn row's
  `location_id`, and shown only when the player may know the place.
- A turn saved before this (or by the backend) has no stored entry. The screen tells it from
  the turn itself, in the same words, with no scene or beat. Nothing is written for it.
- The journal holds only what the player wrote and was shown. `JournalService.load` is the one
  place that decides what a reader sees: it gives the director's notes on an entry's scene and
  beat only when asked with `director: true`, which the journal screen does when the campaign's
  [director mode](#director-mode) is on.
- A campaign whose stored journal cannot be read (`campaign_invalid`) or that is not on the
  device (`campaign_not_found`) shows a message and a **Try again** button. Outlines that cannot
  be read only cost the entries their scene and beat titles.

## Reporting a reply

A flag under every narration, the opening included, reports it to the developer (#656, in both
modes). The player picks a reason and may add a note. The reply's text goes with it only when they
tick **Include the reply text**, which is off to begin with.

- The report is kept on the device first, then sent. One that cannot be sent waits, and is sent the
  next time the app starts online.
- The reply then shows **Reported**, also after a restart. When it is the latest, the player is
  offered Regenerate or Undo.
- **Tools › Reports** lists the reports, to copy, send again or delete. Anything else a model wrote,
  such as an outline or a character, is reported there with a note.

What a report holds, and where it goes: [ADR-027](../decisions/ADR-027-reports-of-ai-replies.md).
