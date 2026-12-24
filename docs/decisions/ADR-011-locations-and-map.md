# ADR-011: Locations and the Campaign Map

## Status

Accepted (2026-12-10). Starts M8 — Interactive Map (see the [roadmap](../roadmap.md)).

## Context

M8 adds a map of the places a campaign's story has visited. Scenes already have a `location_id`,
but no record exists behind it, and the campaign's `location_ids` field was retired because nothing
read it. The map needs places to draw, and several later pieces of work read and change them: turns
that propose places (#346), the layout (#348), the Places list and the map view (#349, #350), hand
correction and merging (#351), and imports (#355 to #357).

The model writes most places, so it will repeat them under slightly different names, and it will
describe where they are by relationship ("north of the village", "inside the keep"), not by
coordinates.

## Decision

1. **A `Location` is an engine model** in `client/lib/engine/src/locations.dart`: pure Dart, with
   no Flutter imports (ADR-009). The retired backend never had it, so it has no parity fixtures and
   is not in `engineSchemas`.
2. **A place is described by its relationships.** It may be inside one other place (`parent_id`),
   and it holds links to other places, each with an optional compass direction (8 points) and an
   optional rough distance (`near`, `medium`, `far`). A link's direction is the way from the place
   that holds it to the link's target. `position` is only where the layout has drawn the place; it
   is null until then.
3. **A link is stored once.** A link from A to B also says B lies the opposite way from A, so only
   one of the two places holds it. `LocationMap.routesOf` reads a place's links from both sides and
   turns the direction round. A merge and the contradiction check therefore have one record to
   change. Two places are linked at most once, whichever holds the link.
4. **A name finds one place.** Names and aliases are compared after trimming, lower-casing,
   running spaces together and dropping a leading "the", "a" or "an", so "The Rusty Anchor" and
   "rusty anchor" are one place. No name or alias of one place may match a name or alias of
   another. This goes one step past unique names: an alias shared by two places would make a
   mention of it mean either.
5. **The places of a campaign are checked together** by `LocationMap`: each has its own ID, every
   parent and link target exists, containment has no loops, and decisions 3 and 4 hold. A change
   that breaks a rule is refused with every problem listed. Each problem has a code and the IDs
   involved, and its message names no place, so it is safe to show when the places came from a
   model.
6. **A place records where it came from** in `source`: `play`, `card`, `lorebook`, `player` or
   `story`. The field is required. Restoring a snapshot rolls back only `play` places (#345); a
   default would decide, by accident, whether a restore deletes a place.
7. **A place is the director's by default.** `visibility` is `director` and `discovery` is
   `heard_of` unless something says otherwise, as campaign facts are never shown to the player by
   default.
8. **Kinds are few, and a building may say what it is.** `kind` is one of `region`, `settlement`,
   `building`, `room`, `wilderness` or `other`. A building may also have a `building_type`
   (`castle`, `manor`, `house`, `inn` or `tavern`), which picks its marker on the map
   ([M8 art](../art/m8/README.md)). Only a building may have one.

9. **The layout is deterministic and never moves a placed location** (#348). `layOutMap` places
   only the locations with no position, from their parent and links, with no model and no
   randomness. A saved position is kept, so the map does not reshuffle between turns, and a map
   that play has drawn badly is corrected by hand (#351, #353), not by laying it out again.

10. **Turns propose places (#346).** In direct mode a reply may hold `location` proposals, and the
    engine applies at most 3 a turn (`client/lib/engine/src/location_proposals.dart`).
    - A proposal names its place. When a known place has that name or alias, the proposal updates
      it. Otherwise it creates a place with `source: play` and the turn's ID.
    - An update of a place from play may change its kind, building type and description, and give
      it a parent when it has none. A place from another source keeps its own details. Any place
      may gain aliases and links, be revealed and be marked visited. No proposal renames a place.
    - A reveal goes one way: `director` to `player`, never back. `visited` is never set back to
      `heard_of`.
    - A new link is held by the place from play when one side is, so a restore takes it away with
      the turn.
    - A link more than one compass step (45°) from the map's contradicts it. The link is left out
      and the map is kept. When the player knows both places, this is a continuity warning. A
      contradiction with a hidden place gives no warning; it is only counted in the log.
    - The turn lays out its new places before it saves them, and saves them in its own
      transaction, with any older place the layout gave a position to.
    - The prompt lists the places the player knows in the scene context. Hidden places are listed
      only in the protected engine instructions (ADR-006).

11. **The current place is on the turn (#347).** A reply may hold a `move` proposal:
    `{"type": "move", "updates": {"name": "<place>"}}` (`client/lib/engine/src/move_proposals.dart`).
    - A move names a known place by name or alias. It may name a place the same turn proposed:
      moves run after the turn's `location` proposals.
    - A move with any field but `name`, a blank name or an unknown name is rejected. The turn is
      still saved and the place stays.
    - When a turn has several good moves, the last one wins. The others are rejected.
    - Being at a place means the player saw it. A move reveals its place and marks it `visited`.
    - The turn row stores the place it ended at under `location_id`. A turn with no move copies
      the last turn's place, offline turns too. The current place is the latest turn's.
    - A restore needs no step of its own: the turn rows roll back, and the place with them.
    - The play screen, the journal and the prompt name the current place only when the player may
      know it. The prompt orders its place lists around it, and falls back to the place changed
      last when there is none.
12. **The player corrects the map by hand (#351).** From the Places pages the player can add a
    place, edit one (name, other names, kind, building type, description, parent), add, change or
    remove a route, merge one place into another, and remove a place
    (`client/lib/engine/src/location_edits.dart`, `PlaceEditor`).
    - The player owns what they edit. A place whose own fields the player changes, a merge's kept
      place and a route's holder become `player`. A place only re-pointed by a merge or remove
      keeps its source. A new place is `player`, player-visible and `heard_of`.
    - Touched places leave every snapshot. Each place an edit removes, or makes the player's when
      it was from play, is taken out of every snapshot of the campaign, in the same transaction.
      So no restore, the latest included, brings back an old copy, and the restore code is
      unchanged.
    - A merge keeps the page's place. The merged place's name and other names become other names
      of the kept place. Turns, places inside it, routes and the scenes of the latest outline and
      the outline in play move to the kept place.
    - A remove clears `location_id` on the turns that ended there. Their text stays.
    - An edit may not add a problem the places did not already have. On a map that fits, the
      result must fit; on one that does not, the player can repair it one edit at a time.
    - An edit that adds a place, a route or a parent runs the layout and saves the positions. As
      an exception to decision 9, a place the edit joins for the first time (no parent, no routes,
      nothing inside it) loses its position first, so it moves beside its new neighbour.
13. **A map can be built from the story so far (#355).** A campaign started before places has
    turns but no map. In direct mode the Places list offers **Build map from the story so far**
    (`client/lib/engine/src/story_map.dart`, `applyStoryPlaces`, `StoryMapBuilder`).
    - One request reads the journal (each turn's title and summary, within a fixed budget) and
      the places the player knows. When the journal does not fit, the oldest turns are left out.
      Hidden places are never sent.
    - The player reviews the proposed places before anything is saved. The review shows only the
      places the engine would apply.
    - Kept places are `story`, player-visible, and laid out. A place matched by name or alias
      only gains other names, routes and `visited`. Its kind, description and parent stay. A
      proposal that matches a hidden place is left out.
    - A new link is held by the story place, so a restore does not take it away.
    - A turn with no place is linked to its kept place when the reply says so. It is never linked
      to a place from play, and never over a place it already has. There is no fill forward. A
      turn two unrelated places claim stays with no place.
    - A restore keeps story places and their turn links.
    - Running it again adds no duplicate places.

14. **A new place may ask first: suggested and skipped places (#804, #788).** A campaign's **New
    places** setting (`engine_rules.new_places`, `auto` or `ask`; only `ask` is stored) says what a
    turn does with a new place.
    - **Storage.** A place has an optional `suggestion`, `suggested` or `skipped`, left out of a
      place on the map. It is a stored place like any other (the same `locations` row, from play,
      so a snapshot restore and Undo roll it back with its turn), with no position. No database
      schema change and no bundle format change: an export keeps the field.
    - **Not there.** `EngineStateStore.locations` returns only places on the map, so the map, the
      Places list, the prompt's known and hidden places, the outline, route checks and the layout
      never see a suggested or skipped place. `suggestedLocations` returns the others.
    - **Ask me.** Only a new place the player may know (player visibility) is suggested; it keeps
      the parent and routes proposed, and nothing is laid out for it. Updates to known places and
      hidden places apply as before. A place on the map never refers to a suggested one: such a
      parent or route is left off it. A proposal that names a skipped place is ignored, and one
      that names a suggested place is left for the player. A hidden place whose parent is only
      suggested loses that parent.
    - **Simple mode** hides the map, so the engine asks only when the device shows the advanced
      features; otherwise new places are added as before.
    - **Moves.** A move to a suggested place adds it, because the story went there, with its
      suggested parents and a layout. A move to a skipped place is rejected like an unknown place,
      and the turn is still saved.
    - **Deciding.** Add puts the place on the map in one transaction, with its suggested parent
      (a skipped or missing parent is dropped, as is a route to a place not on the map) and a
      layout. Skip also skips the suggested places inside it. A skipped place can be added later.
    - **Restores.** A snapshot holds suggested and skipped places like other places from play, so
      a restore puts them back as the snapshot had them, or removes them when the snapshot is
      older than the turn that found them. A decision made after is not kept across a restore.

## Consequences

- The parent field keeps map layers (world, region, settlement) possible later with no schema
  change.
- A location does not name its campaign. The stored row does (#345), as with campaign facts.
- Code that changes places builds the changed list and makes a new `LocationMap` from it, so every
  edit passes the same checks.
- An alias that another place already has is dropped, not the proposal (the owner's decision,
  2026-12-10). The place keeps its other details. The drop is logged as a count, never with the
  model's text. A proposal whose name matches a place updates that place; it is refused only when
  the change does not fit the map.
- A turn that changes a place from another source keeps that source, so a snapshot restore does
  not undo a reveal, a visit or an alias it added.
- Campaign facts follow the same rule (#554): a restore keeps lore from cards and lorebooks and
  the player's own pins and unpins (`player_pinned`, `player_unpinned`), and rolls back the other
  facts, with the pins proposals made (`CampaignFactRows`).
- Outline scenes name their places (#352). When an outline is generated, each scene's place is
  matched by name or alias to a stored place, visible or hidden, which is left unchanged.
  Otherwise a new place is made with source `play`, no `source_turn_id`, `director` visibility
  and `heard_of` discovery, and saved in the outline's transaction. It stays off the player's map
  until a turn reveals it or moves there. Because it is from play with no turn, a restore removes
  it exactly when it removes the outline version that made it.
- `Scene.location_id` is not checked against a campaign's locations, in the outline or in bundle
  validation. A scene whose `location_id` names no stored place reads as having no place.
- Removing a place clears it from the scenes of the latest outline and the outline in play.
  Older outline versions are left as they are.
- Places from character cards (#356) are copied into a campaign with source `card`, kind other,
  `heard_of`, no parent or links, and `director` visibility unless the player chose **Show all
  from the start**. One whose name or alias matches a stored place, by name or alias and hidden
  or not, only gives it new aliases: the stored place keeps its name, description, kind,
  visibility and source. Hidden card places are revealed only as other hidden places are, by the
  model's proposals and moves; nothing matches their names in the story text.

## Follow-up work

- #345: store locations on the device and in bundles. Done: the `locations` table (database
  schema 6) and bundle format 5. A snapshot keeps only the places from play, and a restore removes
  any parent or link that points at a place it removed.
- #346: turns propose new and updated locations. Done: decision 10.
- #347: store the current place on each turn. Done: decision 11.
- #348: lay out the map from relative positions.
- #349: the Places list and place pages.
- #350: the map view. Done: it reads positions saved by #348 and lays out unsaved places in
  memory, never saving them.
- #351: correct the map by hand. Done: decision 12.
- #355: build a map from the story so far. Done: decision 13.
- #788: ask before a turn adds a new place. #804 done: decision 14 (model, engine, setting, no
  screens). #805 (a note under the turn) and #806 (the Places page and the setting screens) remain.

## Note (2026-12-24)

The follow-up issues listed above as open are done: #348, #349, #805 and #806 are closed as completed.
