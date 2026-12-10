# Roadmap

## M0 — Foundation

Repository conventions, CI, application shells, configuration, test harness, and architecture decisions.

## M1 — First Playable Session

Campaign persistence, character creation, primary NPC, SX-5 context, OpenRouter streaming, and the first playable turn.

## M2 — Character System

Markdown, JSON, and PNG import; validation; repair; provenance; NPC management.

## M3 — Living Campaign

Campaign briefs, Acts, scenes, beats, outline review, adaptive progression, and pacing prompts, built in the client's engine ([ADR-009](decisions/ADR-009-engine-on-device.md)). It starts with the engine port, local schema v4 and bundle format v2.

## M4 — Narrative Rules and Continuity

Narrative checks, NPC state, memories, relationships, journal, timeline, recaps, and continuity warnings, built in the client's engine.

## M5 — Android Beta

Reconnect handling, crash reporting, performance validation, and Android internal testing. Local-first storage replaced the offline read-only cache. Every distribution is standalone, so no staging deployment is needed ([ADR-010](decisions/ADR-010-standalone-distributions.md)).

## M6 — MVP Release

Pilot feedback incorporated, migration/recovery validated, release monitoring active, and MVP release gate satisfied.

## M7 — Pretty UI

The app looks and reads like an old storybook: a parchment theme with bundled serif fonts, book art, an open-book frame for every screen, a main menu of closed books, and book transitions between screens.

## M8 — Interactive Map

A map of the places the story has visited. Turns propose locations, the engine checks and stores them, and a deterministic layout places them. Players read them in a Places list and on a map, and correct them by hand.

- **MVP:** the location model, storage, proposals from turns, the current place, the layout, the Places list, the map view, hand correction, and building a map for a campaign that already has turns (#355).
- **After the MVP:** travel from the map (#354), outline scenes that name their places (#352), locations from character cards and SillyTavern lorebooks (#356, #357), and dragging places (#353).

## Order of the remaining work

M7 and M8 are being built before the MVP release, so the milestone numbers are not the order of work. The order is:

1. **Android release setup (#251).** The application ID, signing and the internal testing track come first, because the application ID cannot change once the app is installed. A performance baseline follows (#362).
2. **The pilot (#252), alongside M7.** The release gate needs neither the storybook look nor the map. Run it before M8's storage changes reach a build. Pilot builds come from the `release/pilot` branch, which keeps M8's storage changes out ([release-and-rollback.md](operations/release-and-rollback.md#the-pilot-branch)).
3. **M7,** in this order: theme (#332), open-book frame (#335), play screen (#339), main menu (#337), the remaining screens (#340), then transitions (#338). Art polish (#363) fits in where the frame needs it. Performance is measured again when M7 is done (#362).
4. **M8.** The engine work (#344, #345, #346, #348) does not touch the screens and can run alongside M7. The current place (#347) changes the play screen, so it follows #339. The Places list (#349) and the map view (#350) need the open-book frame and the theme.

## Shipped ahead of the MVP

Play without game rules, and relationship roleplay:

- A narrative play style for a campaign: no dice, hit points or conditions, and no rules text in the prompt (#286). Campaigns made before it keep the rules style.
- Characters with no game statistics in narrative campaigns (#287).
- A relationship campaign type: outlines that follow a relationship arc, prompts and pacing shaped for it (#288).
- How the relationship is going, shown during play and in the journal (#289).
- Structured content limits for relationship roleplay, sent as protected instructions; romantic content only between adult characters (#290).

Detailed implementation work belongs in GitHub Issues and the project board.
