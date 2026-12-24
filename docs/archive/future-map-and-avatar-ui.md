# Future Map and Avatar UI

## Status

Post-MVP direction. The MVP remains conversation-first, but current domain boundaries must leave room for a richer campaign workspace.

The campaign map is now being built as M8 — Interactive Map (see the [roadmap](../roadmap.md)). Its location model and rules are decided in [ADR-011](../decisions/ADR-011-locations-and-map.md). The avatar work has no milestone yet.

## Product direction

The long-term interface connects three views:

```
Campaign map
    ↕
Current scene
    ↕
Character interaction
```

### Campaign maps

Support future map layers such as:

- World
- Region
- Settlement
- Dungeon
- Scene

Map entities should be linked to campaign locations, scenes, Acts, NPCs, factions, objectives, clues, travel routes, and discovered events.

The map system should support fog of war and discovered versus undiscovered information without requiring the engine to reveal private director state.

### Character avatars

Character records should support:

- Portrait or avatar assets
- Multiple expressions or states
- Current mood
- Relationship cues
- Mechanical status
- Display preferences

The interaction view may show the active character's avatar alongside dialogue and scene narration. Avatar state should be presentation data derived from authoritative character state, not a replacement for it.

### Future character interaction

A richer character panel may include:

- Portrait and current expression
- Dialogue
- Relationship summary
- Known facts
- Current goals when revealed
- Inventory or status
- Relevant action controls
- Conversation history

## MVP preparation

The MVP should include only the foundations needed for future expansion:

- A location entity linked to scenes.
- Optional portrait references on character records.
- A media asset abstraction separate from narrative state.
- Stable IDs for characters, locations, scenes, and campaign objects.
- API responses that can add map and avatar metadata without breaking clients.
- Flutter components that can evolve from portrait placeholders into interactive panels.

The MVP does not include map editing, generated maps, rich scene art, animation, or audio.
