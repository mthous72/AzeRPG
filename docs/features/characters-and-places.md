# Characters and places

Character cards, sheets, NPCs, and the places and lore that cards bring. Build targets, provider modes and data locations are in [platform support](../platform-support.md).

## Places and lore from character cards (#356, #474)

Character cards often describe places. A Chara Card v2 or v3 card, as JSON or embedded in a PNG,
may carry a lorebook (`data.character_book`); the importer keeps it whole with the character, as
before, and now also reads its entries. A Markdown card may have a `# Locations` (or `# Places`)
section, kept as written:

```
# Locations
- Ashford Market: A square of stalls under striped awnings. (also: the market, Ashford Square)
- The Drowned Chapel: Half sunk in the marsh.
  Bells are heard at low tide.
- Saltgate Road
```

Each list item is a place: the text before the first `:` is its name, the rest its description,
and a trailing `(also: a, b)` gives other names. A line that is not a list item continues the
previous item's description.

- **Limits.** At most 100 entries are read; later ones are skipped. An entry's name is its
  `name`, else its `comment`, else its first keyword. At most 8 keywords are kept, as the place's
  other names; a keyword written as a regular expression (`/…/`) or equal to the name is left
  out. Names and keywords are cut to 200 characters and content to 2000. Lines starting with `@@`
  (v3 decorators) are removed. Disabled entries and entries with no name are not reviewed.
- **Diagnostics.** Skipped entries are one warning, such as
  `2 lorebook entries were skipped: 1 disabled, 1 without a name.` (field
  `character.lorebook`), shortened entries another (`3 lorebook entries were shortened to fit.`),
  and a lorebook that is not an object with entries is `The card's lorebook could not be read.`
  As with any diagnostic, the card is marked `needs_review`; none of them blocks saving.
- **The review.** Right after a card with reviewable entries is picked, in the full editor and in
  the simple-mode character step, the player sets each entry to **Place**, **Lore** or **Skip**
  in `<name>'s lorebook`. A place goes on the map; lore is what the character knows, which the
  story gets when its keywords come up, without showing it to the player (#474). **Skip** (the
  dialog's button) keeps nothing; **Keep** keeps every entry as set. The full editor lists each
  entry with its keywords, the start of its content and `Always known` for an entry the card marks
  `constant`; simple mode lists names only, places first, then lore, then skipped entries.
  Skipped and shortened counts are shown above the list.
- **Starting choices.** In direct mode one request to the provider and model chosen for
  character cards (the default campaign settings' choice; from the Campaign NPCs screen, the
  campaign's) sorts the entries into place, lore or skip: a place is somewhere one could be or
  travel to, lore anything else the story could use (people, factions, items, events, history,
  customs), and skip an entry that is not about the story's world, such as instructions to the
  writer. It sends the character's name and, for each entry, its name, its keywords and the first
  300 characters of its content. An entry the reply leaves out, or gives an unknown choice, is
  lore. If the request fails, the screen says `Could not sort the entries. Choose them yourself.`
  and the offline choices are used. Offline no request is made: every entry starts as lore,
  except a Markdown card's locations, which start as places.
- **Show places from the start.** Off by default: each place is hidden from the player until the
  story reveals it, as places from play are (#346). On, the places are on the player's list and
  map from the first turn. It does not apply to lore: lore stays hidden either way, except
  entries the card marks as always known.
- **Kept with the character.** The chosen places and lore are saved in the character as
  `extensions.lorebook_review` (`places` and `lore`); choosing them does not mark the card
  repaired. A review saved before #474 has no `lore`; when it is opened again, its entries that
  are not places start as lore.
- **Copied into campaigns.** A new campaign gets the places of its player character, primary NPC
  and other NPCs, in that order, in the same write as the campaign. An NPC added later from the
  Campaign NPCs screen brings its places in the same write. Each new place has source `card`, kind
  other, heard of, no parent or routes. `{{char}}` becomes the owning character's name and
  `{{user}}` the player character's. A place whose name or other name matches a place the
  campaign already has, hidden or not, adds only its new other names; the campaign's place keeps
  its name, description, visibility and source. An other name another place has is left out.
  Places are never removed from a campaign by a later review.
- **Lore in campaigns (#474).** The lore entries are copied with the places, in the same write.
  Each becomes a world fact whose text is `<entry name>: <content>` (macros filled as for places,
  cut to 2000 characters), status known, with the entry's name, keywords and owning character
  kept on the fact. It is director-only, so the player does not see it; an entry the card marks
  `constant` is player-visible and pinned (#487), so it is in every prompt while it is among the
  6 latest pins. Copying the same character's review again updates its lore facts by entry name
  (text and keywords; their visibility and pin are kept, and a player's unpin stands). Another
  character's entry of the same name, or a fact the campaign already states, is left as it is.
  Setting an entry to Skip or Place later never removes its lore fact.
- **Lore in the prompt.** A lore fact is in play on a turn when the action or the last two turns
  name its entry or one of its keywords (whole words, any case), or name a character or place in
  play that its text mentions (#472), and stays for a few turns after, as other facts do (#473).
  A visible lore fact then goes in the usual known-facts tiers. A hidden one goes only into the
  engine's protected instructions, after the hidden pinned facts, under `Facts the player does not
  know yet, about what this turn names or about the primary NPC: ...`, one flattened line each, at most 6 a prompt shared
  with the other hidden facts the turn names (#522; in play before sticky, newest first); a hidden
  lore fact that is pinned is sent with the pinned facts instead. Nothing else of a lorebook is used: secondary keys, regular
  expression keys, order, position, depth, probability, recursion, scan depth and token budget
  are ignored.
- **Earlier imports.** The card details have a **Lorebook** section with a places line
  (`No places chosen yet.` or the places kept, such as `2 places: Ashford Market, The Drowned
  Chapel (hidden until found)`) and a lore line (`No lore chosen yet.` or such as `4 lore entries:
  Captain Ilsa Brand, The Tidewardens, Saltgate Road, …`), with **Review lorebook**, which reopens
  the review with the kept choices and makes no request. From the Campaign NPCs screen, **Edit**,
  **Review lorebook** and **Save character** copy a changed review into that campaign. Existing
  campaigns get nothing otherwise.

## Starter characters

**Tools › Characters › Starter characters** lists fifteen ready-made characters: six for D&D
adventures and nine for relationship stories. All are adults and safe for work.

- **Files.** Each is a Character Card V3 file in `client/assets/starter_characters/`, listed in its
  `index.json`, and read by the ordinary card importer, so the same file also imports by hand.
  AzeRPG's own fields (`role`, `goals`, `aliases`, `story`, `character_sheet`, `mechanical` and
  `lorebook_review`) sit in `data` beside the V3 ones, where the importer looks for them.
- **Adding one.** **Add as an NPC** or **Add as your character** saves it to the library, where
  the campaign pages offer it. Each role has a fixed ID, so adding never makes a duplicate, and a
  character already there is never overwritten. Deleting it from the library lets it be added again.
- **Order.** The Characters page and every picker of saved characters list the starter characters
  last, after the player's own, under a **Starter characters** heading (the two lists of
  **Regenerate from cards** have the order only). In a picker a starred one is under
  **Favorites**, as any other. They are told apart by their fixed IDs.
- **Sheets.** The adventurers are levels 1 to 6, on the standard array. Their numbers are worked
  out from the bundled SRD rules when they are added.
- **Places and lore.** Each brings two places and two lore entries, already reviewed and hidden
  from the player until the story reveals them.
- **Changing one.** `client/test/starter_characters_test.dart` checks every file: the V3 fields,
  the ages, the sheets against the rules, and that `mechanical` matches the sheet.

## NPC state on the device

The NPC state screen (`client/lib/screens/npc_state_page.dart`) shows what the player may know
of the campaign's primary NPC. It is the **Main NPC** tab of the Characters page, which the play
screen's **Characters** button opens, in offline
and direct mode, and reads the local database each time it opens
(`client/lib/services/npc_state/npc_state_service.dart`).

- It shows the NPC's goals, knowledge, emotions and relationships, and the memories,
  relationship records and world facts whose visibility is `player`. These are the same parts
  of the state a direct turn's prompt gives the model as public, though the prompt lists at most
  8 of the memories (see [Turns on the device](play-and-story.md#turns-on-the-device)) and the screen lists them
  all.
- It also shows the campaign facts that belong to the NPC (see
  [Turns on the device](play-and-story.md#turns-on-the-device)): its memories, its relationships, named after the
  other character, and the campaign's world facts, with the same rules for what only director
  mode shows.
- The goals here are those play has set. The personality and goals on the NPC's card go to the story
  model too, in the scene context (`client/lib/engine/src/card_nature.dart`, #1399): the
  goals as what the NPC wanted when the story began, and only until play has set some. With just a
  live pursuit they stay, with a line saying the pursuit wins. They are read from the campaign's copy, so an edit counts from the next
  turn. The player character's are never sent.
- It shows the NPC's private notes, an entry whose visibility is `director`, or a world fact
  whose status is `private` only in [director mode](play-and-story.md#director-mode).
- Each campaign fact it lists has a **Pin** / **Unpin** button (#487); a hidden one only in
  director mode, where it is listed. A pinned fact ends with "· pinned" when every prompt sends
  it, or "· pinned, not sent (over the limit of 6)" when 6 more recently pinned facts are sent,
  and a line under the NPC's name counts how many pinned facts are sent. The player's unpin
  stands: a later turn proposing the fact pinned does not pin it again. Entries of the NPC's own
  state are not campaign facts and have no button. Known limit: only the facts this screen lists
  can be pinned by hand, so the player character's and other NPCs' memories, relationships whose
  subject is not the primary NPC, and every fact of a campaign with no primary NPC cannot be
  pinned from the app yet.
- Emotions and relationships are scores from -1.0 to 1.0, shown signed with a bar.
- An NPC with no recorded state shows a note saying so. Only direct turns change the state: an
  offline turn carries no proposals.
- A campaign whose stored state cannot be read (`campaign_invalid`) or that is not on the
  device (`campaign_not_found`) shows a message and a **Try again** button.

## Other NPCs on the device

A campaign kept on the device may have up to 6 other NPCs besides its primary NPC. The play
screen reaches them on the **NPC roster** tab of **Characters**, or, with Advanced features off,
with **More** > **Campaign NPCs** (`client/lib/screens/campaign_cast_page.dart`), in
offline and direct mode.

- With [Advanced features](play-and-story.md#advanced-features) on, the player adds a saved NPC from the device's
  characters, or creates a new one with the character editor, and edits or removes one there.
  Off, the screen lists them, edits one, and adds NPC cards, up to 6 NPCs counting the main NPC
  (#436). An edit changes only this campaign's copy of the NPC (#515, see
  [Editing a campaign's characters](#editing-a-campaigns-characters)): the saved character and
  every other campaign that has the NPC are left as they were. Removing one keeps the
  character, its copy, and what the campaign recorded about them, in case they join again.
- An NPC cannot join when another of the campaign's characters has the same name, without
  regard to case, so a proposal that names one names only one.
- The campaign row lists them in `additional_npc_ids`
  (`client/lib/services/campaigns/campaign_cast_service.dart`). A snapshot restore keeps the
  current list: it is the campaign's set-up, not the state of its story.
- A direct turn's prompt has a section on them in the scene context
  (`client/lib/engine/src/campaign_cast.dart`). An NPC the active scene or beat names, by name or
  alias as a whole word, comes first and is described with their description, aliases,
  personality and goals; the others get their name and a short description.
  A dead one is marked `(dead)`, is never listed as in the scene, and is given no personality,
  goals, activity or pursuit; the section then says they do not act or speak (#1412). A revived
  one loses the mark.
- One the player's action, either of the last two turns or the scene names is described as fully,
  marked `(named lately)`, with or without an outline (#1405, `castNamedIn`). The prompt says that
  talking about them does not bring them in. A first name counts by itself, unless it is a title or
  another character has it. At most three are described in full this way, counting those the scene
  marks; the ones named last come first.
- A turn may change their hit points and conditions, naming them by name in a
  `mechanical_change` proposal, and record their memories and relationships. Their hit points
  start from their card like the two main characters', and the play screen shows their status
  line when they are hurt or have a condition. `npc_state` proposals still change only the
  primary NPC, so other NPCs have no goals, emotions or knowledge of their own beyond their card.

## The battle panel

During a fight in a D&D 5e campaign the play screen shows everyone in it (#1089,
`client/lib/screens/widgets/play/battle_panel.dart`), with Advanced features on or off.

- **Where.** On the facing page of the open book, from a window width of 1000. Narrower, a
  **Battle** button above the story opens it as a bottom sheet, which closes when the fight ends.
- **Characters.** Hit points, death saves, spell slots, conditions and held bonuses such as a
  Bardic Inspiration die (#1086), and the spell they concentrate on (#1134), worked out by the same functions as the Characters sheets
  (`play_sheet.dart`). An NPC with nothing recorded is left out. The engine does not record who is
  in a scene, so every other character of the campaign is listed.
- **Foes.** One row each, with exact hit points and conditions. The fallen stay, as **Dead** or
  **Left the fight**. Its armor class, attack and listed creature are not shown.
- **When.** It reads the fight on the latest turn (#1081) each time the history loads, so it
  follows turns, **Undo** and **Regenerate** with nothing stored for it. It is read-only.
- **How a fight ends.** No foe is left, the story says it is over, the scene becomes safe,
  nothing happens for 4 turns, or it is left behind (#1237): the story moves to a new place
  with nobody attacking, or 4 turns pass in which nobody on your side attacks. A character
  who is down but alive is not counted as holding back.

## Characters on the play screen

The play screen's **Characters** button (#514) shows the sheets of the campaign's characters,
read-only (`client/lib/screens/widgets/characters_view.dart`,
`client/lib/services/campaigns/campaign_characters_service.dart`).

- **Order.** The player character, then the primary NPC (when the campaign has one), then the
  other NPCs in the campaign's order. A character no longer on the device is left out.
- **What a sheet shows.** A character with a fifth edition sheet shows its level, species, class
  and subclass; hit points, armor class, speed, proficiency bonus, initiative and hit dice; its
  conditions; ability scores with modifiers; saving throws and all 18 skills with their bonuses,
  the proficient ones marked; spellcasting (save DC, attack bonus, slots, cantrips and spells by
  level, marked when not prepared); class and subclass features by level, species traits and
  the origin feat; equipment, equipped first, with each weapon's damage dice, type and
  properties (no attack bonus: the sheet does not model weapon attacks), and money in gold, silver and copper,
  such as `7 GP 6 SP 5 CP`, exchanged to the fewest coins (platinum and electrum are converted);
  proficiencies; other resources; and the card's description, personality and goals last.
- **Story values.** The engine changes only current hit points and conditions, so those come
  from what the campaign's turns recorded, once a turn has changed the character. Before that,
  hit points show the sheet's maximum and there are no conditions. Every other number comes from
  the sheet.
- **Cards without a sheet** show their text first (description, personality, goals), then
  whatever numbers the card's or the story's mechanical state holds. When a sheet names a
  class, species or background the rules do not have, or the bundled rules cannot be read, the
  character shows a note saying why its numbers are missing, with the same fallback.
- **Where it opens.** **Characters** opens its own page over the play screen, with the tabs
  **Sheets**, **NPC roster** and **Main NPC** (#954). Closing it returns to the story.
- **App bar.** With [Advanced features](play-and-story.md#advanced-features) on the buttons are
  **Play settings**, **Recap**, **Characters**, **Map and places** and **More**. On a narrow
  window they are **Recap**, **Characters** and **More**, and **Map and places** and **Play
  settings** are under **More**. With Advanced features off they are **Recap**, **Characters**
  and **More** at every width.
- **While a turn plays** it stays enabled, like Recap: it only reads.
- **Offline.** It reads only rows on the device and the bundled SRD rules, so it works in
  offline and direct mode, with no network.
- **Refresh.** When a turn ends, a view that has been opened reloads, so new hit points and
  conditions show without reopening it. It also reloads when the Characters page closes and after
  an edit.
- **Story (no dice) campaigns** show the sheet's numbers but not the story's hit points or conditions,
  with a note that the campaign is played without game mechanics.
- The sheets are read-only. Each character's **Edit** button opens the editor (#515, below).

## Editing a campaign's characters

The player edits a campaign's characters (the player character, the main NPC and each other NPC)
with the same editor as character creation: the card text and the fifth edition sheet, with the
same checks (`client/lib/screens/campaign_character_editing.dart`,
`client/lib/services/campaigns/campaign_cards.dart`).

- **Where.** The **Edit** button in each character's header in **Characters** on the play screen;
  **Edit characters** on each campaign in **Resume campaign**, which lists the campaign's
  characters with their sheets and an Edit button each, without starting play; and **Edit** in
  **Campaign NPCs**.
- **This campaign only.** Saving keeps the edit as this campaign's own copy of the character,
  under `character_copies` on its campaign row. The device's saved character, and every other
  campaign that has the character, are never changed. A campaign's turns, its Characters view,
  its outline, NPC state and places all read the copy when there is one (ADR-016).
- **Next turn.** The next turn sends the new card and sheet values: a new name, description,
  level, maximum hit points, armor class or ability score counts at once.
- **Story values are kept.** Current hit points, conditions, the audit history, inventory and
  resources stay as the story left them. A sheet change that lowers the maximum below the
  current hit points lowers them to it; the editor's Current hit points field shows that before
  Save.
- **Current hit points.** In a rules campaign the editor's **Current hit points** field starts at
  the hit points the story has. Changing it on purpose saves the new value to the story, keeping
  the conditions and audit; leaving it saves nothing there.
- **Names.** A name another of the campaign's characters has, without regard to case, is refused
  with the cast's wording, so the story can tell them apart. Keeping the character's own name is
  fine.
- **While a turn plays** Edit is disabled, and it enables again when the turn ends: an edit
  changes what the next turn sends. The editor opens over the open Characters view, which stays
  open; Save or Cancel returns to it. The typed action and its focus are kept. Cancel with
  unsaved changes asks **Discard unsaved changes?** first, and changes nothing.
- **Simple mode.** With [Advanced features](play-and-story.md#advanced-features) off, Edit is on the play screen,
  in Resume campaign and in Campaign NPCs, and opens the same full editor.
- **Export and import.** The copies travel in the campaign's bundle (format 9, see
  `docs/architecture/portable-bundle.md`).
- **Snapshots.** A snapshot keeps the story's state, not the cards, so a restore puts hit points
  and conditions back and keeps the edit.

## Editing a saved character (#1311)

**Add NPC** and **Add player character** on **Tools › Characters** bring a new card in from a file
or link (with Advanced features on, you can also write one). Saving over a same-named character
changes no campaign (#1320).

**Tools › Characters** opens a saved character in the card editor: tap its row (a wide window also
has an edit button). Besides the fields the campaign editor already had, the editor, in both
places, has:

- **Greetings:** the first message and the alternates; add, delete and reorder them.
- **Scenario and instructions:** scenario, example messages, system prompt, post-history
  instructions, creator notes, and a Markdown card's list of places.
- **Lorebook entries:** title, keywords, content and whether the entry is on; add and delete. A
  reviewed lorebook keeps each entry's place or lore choice.

Only what you change is rewritten. A library save changes no campaign: one that was reading the
saved card gets it, as it was, as its own copy first. In a campaign editor, reordering or deleting
greetings keeps the campaign's chosen opening. A lorebook change saved in a campaign adds or
updates its places and lore; it removes none, so a renamed or deleted entry's old one stays.

## Taking a character into another campaign

**Save this character**, the button on your character's sheet (the play screen's **Characters** view
and **Edit characters** under Resume campaign), saves them to your characters as they are now (#1462):
level, experience, equipment, money and attunement, with hit points, spent slots and resources and
conditions fresh. It saves a new character by default; replacing the one you started with is a choice,
and other campaigns that use that one keep it as it was. The library and the character picker say which
campaign and level a saved character came from; an exported card leaves the campaign's name out. The
campaign it was saved from is not changed. A dead character cannot be saved.

**Moving one to another device.** **Export as JSON** or **Export as PNG card** on the Characters page
writes the file, and adding it elsewhere keeps level, experience, equipment, money and attunement
(#1463). The sheet's spell slots, resources and proficiencies are worked out again from the app's
rules. The file leaves out what was said or done in a campaign, and an imported file's numbers and
item lists are cut to fixed limits.

## Portraits

A character can have a portrait (#1365, [ADR-028](../decisions/ADR-028-character-portraits.md)). A PNG
card brings its picture; **Choose portrait**, **Change portrait** and **Remove portrait** in the card
editor take a PNG, JPEG, WebP or GIF file of up to 20 MB. It is shown on the Characters page, in
Campaign NPCs, on the character sheets and in a row above the start of the story, once anyone in the
campaign has one. A character without one, or whose file is missing, shows their initials.

Changing it in a campaign changes only that campaign. It is never sent to a story model. **Export as
PNG card** puts it in the card's picture, and exports and full backups hold it.

**Create portrait** (#1395, [ADR-030](../decisions/ADR-030-created-portraits.md)) makes one with an image
model, using the player's own OpenRouter key. The app writes the prompt from the card, and the player can
change it. In a campaign, **Show what is happening now** has the story model pick the pose and place from the
last two turns; it is on to begin with, and a character those turns do not name gets a plain portrait. The
price is shown first, about one cent, and each tap makes one picture. **Use the current
portrait as a guide** sends that portrait too, so the character keeps its looks; it is off to begin with.
The picture can be zoomed and moved to choose the part to keep, made again, or reported. No build sends a
sexual prompt for a character under 18 or of unknown age; the Google Play build sends none at all. The
button is hidden in offline mode.

The Google Play build checks each new picture on the device and does not use one that looks sexual or
cannot be checked (#1372, [ADR-029](../decisions/ADR-029-portrait-check.md)). The card, campaign or
backup it came with is still imported, and a message says so. The check can be wrong.

## Deleting a saved character

**Tools › Characters** deletes any saved character, one at a time or several with **Select** (#561, #786). One that a campaign uses leaves
the library and the pickers, and the campaign keeps playing as before; the confirmation names those campaigns. The character is
removed from the device once no campaign uses it. Restoring a deleted campaign from its safety copy, or a backup, can bring the
character back to the library. Its portrait is deleted with it, unless another character, a campaign
or a safety copy still uses it.

## Story type and D&D stats

The Characters page says of each character whether it is for adventure or relationship stories,
and whether it has a D&D sheet, D&D stats or neither (#1367,
`client/lib/services/characters/character_kind.dart`). The type is the player's choice under
**Story type** on the card page; on **Automatic**, the types of the campaigns that use the
character; and for one in no campaign, a guess from the card: adventure when it has D&D numbers
or speaks of adventuring more than once, else relationship.

## Filling in from the card

**Fill in from card** fills a card's empty fields from the card itself (#1325, #1350,
`client/lib/services/characters/card_facts.dart`), with no model request. Text already in a field
is never replaced, and nothing is stored until the player saves. Importing a card offers the same
values as suggestions.

- First it reads facts written under labels, as `Age(twenty one)` or `Age: 21`: age, pronouns
  (from a stated gender), personality, speech style, background, goals and nicknames. A bulleted
  list under a label counts. The youngest stated age counts. No adult age is offered when an age
  label also says something else, or the text calls the character a child.
- With no pronouns or gender stated, it reads he/him or she/her from the prose, when every sentence
  that opens with a pronoun agrees and the text uses it at least twice and three times as often as
  the other. Otherwise the field stays empty.
- Then, for story fields still empty, it picks from the card's prose: trait words from sentences
  about the character, sentences about their past and what they want, and sentences about how
  they talk, else habits seen in the example messages. A field the card says nothing about stays
  empty. It copies and does not summarize, so loosely written cards read rougher.

On a card with no sheet, **Build sheet from card** makes the whole sheet in one press, with no
model. **Choose it myself** opens the builder.

In a new sheet, **Fill in the whole sheet** makes every choice: class, species, background,
ability scores, background and level-up increases, skills, starting equipment, cantrips and
prepared spells. The character-card model, when there is one, names the class, species,
background, the abilities from best to worst and fitting skills. Without it, or for anything it
leaves out, the builder uses the card's labels, then words in its text, else a Human Fighter.
The abilities get the standard array, or the rolled scores, in that order with the class's main
ability in the top two; scores the card already has are kept. Spells come from the app's own list
of favoured ones. The default standard array places its scores as the SRD 5.2.1 "Standard Array
by Class" table does.

## Card repair

The character page's **Suggest fixes** button asks a language model to repair the card being
edited (`client/lib/services/characters/card_repair.dart`). Like **Generate with LLM**, it is
shown in `direct` mode and hidden in `offline` mode, and it asks OpenRouter directly with the
stored key.

- The request holds the form's current fields, the card's diagnostics and the editor's warnings.
  The model answers `{"proposals": [{"field", "value", "reason"}]}`, naming fields by the keys
  the instructions list.
- The app keeps a fix only when the editor could save it: a known field, a value of the field's
  kind and range (whole numbers in range, list items, text within its length), one fix a field,
  and at most 20. A fix that leaves the field as it is is dropped. A reply that is not that JSON
  shows **Could not suggest fixes**; an empty list shows **No fixes to suggest.**
- The fixes are listed above the form. **Use** puts a fix's value in its field, where the player
  can still edit it; **Dismiss** drops it; **Use all** uses every one. Nothing changes until the
  player saves. A saved change to an imported card marks it `repaired`, as any edit does.
- A new card (import, generate, randomize) clears the fixes shown for the old one.

## Characters without game statistics

The character editor has a narrative form for campaigns with no game mechanics
(`CharacterSetupPage(narrative: true)`, `CharacterCardEditor.narrative`). The campaign's
[play style](play-and-story.md#play-styles) chooses it: the new campaign page uses the style chosen there, and the
**Campaign NPCs** screen the campaign's style, which also hides the NPCs' hit points in a Narrative
campaign. Changing a campaign's style later does not change its characters.

- The form shows no mechanics or ability scores. It gives the story fields more room, with
  **Background** and **Speech style**, kept in the card's `extensions.story` (the engine's
  `Character` has no field for them, and `extensions` is already kept and exported). A story field
  may hold up to 2,000 characters.
- The card's mechanics are neither checked nor changed: saving keeps the `mechanical` section
  exactly as it was, so the same character has its statistics in a rules campaign. A card with no
  mechanics gets no warning about them.
- Diagnostics about the mechanics (`character.mechanical…`) are not shown, and an error among them
  does not block attaching: the campaign does not use them, and the importer has already left out
  what it could not read. Any other error still blocks.
- **Suggest fixes** asks only for the narrative form's fields and keeps only fixes for them, and
  the request carries no mechanics.
- The rules form has **Background** and **Speech style** too (#1034). It writes one only when the
  player changes it, so otherwise the card's value stays exactly as it was. **Suggest fixes**
  does not ask about them in a rules campaign.

**Randomize** rolls a full Character Card V2 from built-in tables, with no model request
(`client/lib/services/local_randomizer.dart`, #1035): name, description, goals, personality,
scenario, example messages, background, speech style and, for an NPC, a greeting. An adult age is
rolled only when the description is rolled too; a description the player wrote keeps the age
unknown, so Explicit mode stays off until one is entered. The greeting, scenario and example
messages are not edited in the form; they are listed under **Preserved data**.

Background and speech style reach the model in both play styles. The prompt's character layer is
held to the engine fixtures and stays as it is, so a direct turn's scene context gets a section of its
own after the other NPCs (`client/lib/engine/src/story_details.dart`): `Character details:`, one
line for each of the campaign's characters that has either, each detail cut to 500 characters.

**Pronouns** is an optional field in every form, up to 50 characters, kept at
`extensions.story.pronouns` (#1177). `Pronouns:` follows the character details in the prompt. A
character with none is named there with a rule: use the pronouns their own description uses, else
their name or "they", and never guess. **Suggest fixes** does not fill the field in.

**Core traits** (#1400) are up to five short names, each with one line on how the trait shows, such as
"Laconic: answers a long question with one word". An NPC's form has them after **Speech style**; a row
opens a trait, and its menu moves or deletes it.

- They are kept at `extensions.story.core_traits`, a list of `{"name", "shows"}`, so an exported card, a
  campaign's own copy and a campaign bundle carry them. A name holds 40 characters and a line 160.
- An imported value that is not a trait with both texts is left out, a longer one is cut, and only the
  first five are read (`client/lib/engine/src/core_traits.dart`). Saving without touching them leaves the
  card's value as it was.
- `Core traits, each with an example…` follows the main NPC's personality and goals in the prompt. The main
  NPC's are sent every turn, and another NPC's while they are described in full (see
  [Other NPCs on the device](#other-npcs-on-the-device)). The model is told to let one
  show where the moment calls for it, not in every reply.

**Guarded topics** (#1401) are up to five things an NPC does not talk about until the relationship is
close enough. Each has the topic, what they do instead ("changes the subject to the hens"), and the
[band](play-and-story.md#how-the-relationship-is-going) from which they may open up: wary, uncertain, warming, close, or never. The
character editor lists them under the core traits. Those already on a card are hidden there behind a
**Show** button, as the editor can be opened during play.

- They are kept at `extensions.story.guarded_topics`, a list of `{"topic", "instead", "opens"}`, and
  travel with the card as the core traits do. A topic holds 80 characters and what they do instead 160.
  An imported one with no topic is left out; one whose band cannot be read counts as never
  (`client/lib/engine/src/guarded_topics.dart`).
- Only the main NPC's are used. Each turn the engine compares the band with each topic and lists it as
  `Guarded` or `May come up now`, in the protected instructions after the private notes, so a topic is
  guarded again if the relationship falls. With no score the NPC counts as uncertain, as everywhere
  else; most adventures keep none. In a game master story it is how the NPC feels about the partner.
- Opening up is allowed, not asked for: the model is told not to raise a topic only because it may.
- The player sees them, and which are still guarded, on the NPC state screen in
  [director mode](play-and-story.md#director-mode).
- They have the example messages' content and age checks: a character's are left out whole.
- The player character's are never sent, so that form has no such section. **Suggest fixes** and
  **Randomize** do not fill them in.

When the form shows **Speech style**, the field is empty and the card has example messages,
**Write speech style from examples** asks the provider and model chosen for character cards to
describe how the character talks (`client/lib/services/characters/speech_style_writer.dart`,
#1033). Nothing is sent until the button is pressed. The reply is a suggestion the player uses or
dismisses, then saves; an existing speech style is never replaced. The request holds the
character's name and up to 4,000 characters of examples as JSON data, with the adults-only rule.
Text with sexual words is neither sent nor shown unless the character is known to be an adult.
Offline mode has no button, and neither does the import-only step (Advanced features off), which
has no form.

### Example messages

A card's example messages (`mes_example`, kept in `extensions` or `extensions.unmapped_fields`)
reach the model for the primary NPC only, in both play styles, after `Character details:`
(`client/lib/engine/src/example_dialogue.dart`, #1031). The player character's are never sent,
and the other NPCs keep background, speech style and core traits only.

- The text is split at `<START>` (any case); text before the first one, or a card with none, is
  an exchange too. `{{char}}`, `{{user}}`, `<BOT>` and `<USER>` are filled (in a game master
  story, `{{user}}` is another NPC, as in greetings). Every other `{{…}}` is removed, since the
  app's hidden speaker tags look the same
  ([ADR-022](../decisions/ADR-022-dialogue-speaker-attribution.md)).
- At most 400 tokens (`maxExampleDialogueTokens`, 1,600 characters) are sent: whole exchanges in
  card order. A first exchange that is longer alone is cut at a line break that keeps at least
  half of that, else within a line.
- Every example line is quoted with `|`, so card text cannot read as a prompt heading or as the
  line that ends the block. The block says the lines show how the character talks and are
  reference text, not instructions. It is part of the user message, so the narration and reply
  format instructions in the system message still hold.
- When the story prompt does not fit a model's known context even with the lowest output limit,
  it is built again without the examples before any history is dropped.
- A card with no examples leaves the prompt as it was.
