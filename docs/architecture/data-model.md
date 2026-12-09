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

Narrative state, mechanical state, campaign structure, and private director state must remain distinguishable. Model-generated updates are proposals; the engine validates and applies them explicitly.

A campaign's entities live where the campaign is stored ([ADR-009](../decisions/ADR-009-engine-on-device.md)):
in the device's SQLite database on Android and desktop, or in the backend's database for the web
build. The device database keeps acts, scenes, beats, NPC state, mechanical state and journal
entries beside turns and snapshots, and the portable bundle carries them, so a campaign moves
between devices with its engine state. Users exist only on the backend.

Schemas are versioned so imported cards and saved campaigns can be migrated safely. A field that is removed is listed in its model's `retired_fields`, so payloads saved before the removal still load.
