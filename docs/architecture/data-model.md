# Data Model

Durable entities:

- User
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

Narrative state, mechanical state, campaign structure, and private director state must remain distinguishable. Model-generated updates are proposals; the backend validates and applies them explicitly.

Schemas are versioned so imported cards and saved campaigns can be migrated safely. A field that is removed is listed in its model's `retired_fields`, so payloads saved before the removal still load.
