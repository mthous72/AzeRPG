# Data Model

Initial durable entities:

- User
- Campaign and campaign settings
- Campaign boundary profile
- Character source document
- Normalized character
- NPC state
- Relationship
- World fact
- Location
- Act
- Scene
- Beat
- Turn
- Memory
- Journal entry
- Snapshot
- Generation request and result metadata

Narrative state, mechanical state, campaign structure, and private director state must remain distinguishable. Model-generated updates are proposals; the backend validates and applies them explicitly.

Schemas are versioned so imported cards and saved campaigns can be migrated safely.
