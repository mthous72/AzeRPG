# MVP Scope

## Included

- Android-first Flutter client
- OpenRouter integration
- One user character and one primary NPC
- Additional NPCs
- Markdown, JSON, and embedded PNG card import
- Card validation and LLM-assisted repair
- SX-5 framework context
- Campaign Acts, scenes, and beats
- Adaptive outline progression
- Freeform play input
- Narrative checks: abilities, skills, saves, DCs, advantage/disadvantage, HP, damage, basic conditions, used by every campaign
- Persistent sessions, recaps, journal, continuity, and snapshots
- Private director layer with optional director mode
- Read-only offline access to saved content
- Simple mode by default, with every other feature behind Advanced features ([ADR-013](../decisions/ADR-013-simple-mode.md))

## Explicitly deferred

Full tactical combat, multiplayer, multiple user-controlled characters, public sharing, maps, scene generation, music, marketplace features, and autonomous between-session progression.

Three things outside this scope are built or planned anyway (see the [roadmap](../roadmap.md)): a narrative play style and relationship roleplay have shipped, and the storybook look (M7) and a campaign map (M8) have milestones. None of them is part of the release gate, which is met with rules-style campaigns.

## Release gate

A pilot user must be able to create or import characters, repair a card, generate an outline, start a scene quickly, play across multiple sessions, observe primary-NPC continuity, see the outline adapt, and restore a snapshot after a failed or unsatisfactory turn.
