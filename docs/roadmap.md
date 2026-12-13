# Roadmap

Last updated 2026-12-13. Milestones and issues live on GitHub; this page says where each milestone stands and what comes next. The milestone numbers are not the order of work.

AzeRPG installs directly: an Android APK and a Windows installer from the GitHub Releases page ([ADR-010](decisions/ADR-010-standalone-distributions.md)). Google Play distribution is on hold (#251, #656).

## Milestones

| Milestone | Status | What it covers | Open issues |
|-----------|--------|----------------|-------------|
| M0 — Foundation | Done | Repository conventions, application shells, configuration, test harness, architecture decisions, and the local check script (`pwsh tools/check.ps1`). GitHub Actions is turned off; checks run locally. | — |
| M1 — First Playable Session | Done | Campaign storage, character creation, a primary NPC, OpenRouter streaming, and the first playable turn. | — |
| M2 — Character System | Done | Markdown, JSON and PNG card import; validation; repair; provenance; NPC management. | — |
| M3 — Living Campaign | Done | Campaign briefs, Acts, scenes, beats, outline review, adaptive progression and pacing, run by the on-device engine ([ADR-009](decisions/ADR-009-engine-on-device.md)). | — |
| M4 — Narrative Rules and Continuity | Done | Narrative checks, NPC state, memories, relationships, journal, timeline, recaps and continuity warnings. | — |
| M5 — Android Beta | Done, except Google Play (on hold) | Crash reporting, performance checks before and after M7 (#362), and local-first storage. Every build is standalone, so there is no staging deployment. | #251 Play app ID, signing and testing track *(on hold)*; #656 report an AI reply in the app, a Play requirement *(on hold)* |
| M6 — MVP Release | Open, next | Rehearse a rollback, run the release gate with a pilot user, and fold in their feedback. See [release-and-rollback.md](operations/release-and-rollback.md). | #370 rollback rehearsal; #252 pilot and MVP release gate |
| M7 — Pretty UI | Mostly done | The storybook look: parchment theme and serif fonts, book art, the open-book frame, a main menu of closed books, page-turn transitions, and the credits screen. Left: the play screen and art polish. | #339 storybook play screen; #363 art polish; #367 full-resolution art sources |
| M8 — Interactive Map | MVP done | Places the story visits, proposed by turns, laid out on a map, listed in a Places page and corrected by hand ([ADR-011](decisions/ADR-011-locations-and-map.md)). Outline scenes name their places (#352), places come from character cards (#356), and existing campaigns can build a map (#355). | After the MVP: #354 travel from the map; #357 lorebook places; #353 drag places |
| M9 — Simple Mode | Done, one decision left | Import your character card, optionally NPC cards, and play. Everything else sits behind an Advanced features setting, off by default ([ADR-013](decisions/ADR-013-simple-mode.md)). | #439 after the pilot, decide which hidden features come back; #440 epic |
| M10 — Free Inference Providers | Done | Providers beyond OpenRouter: a bundled free-provider catalog, sign-up links, a key per provider, provider and model per task, custom OpenAI-compatible endpoints (Ollama, LM Studio) and a backup provider on rate limits ([ADR-014](decisions/ADR-014-multiple-inference-providers.md)). Built-in paid providers followed ([ADR-015](decisions/ADR-015-built-in-paid-providers.md), #508). | — |
| M11 — Reliable Turns | Done | Turns that don't fail, time out or lose narration already shown; prompts within budget; provider streams handled correctly. | — |
| M12 — Play Screen Polish | Done | Scrolling, Enter to send, undo and regenerate, safe Back, accessibility, and simple mode kept simple. | — |
| M13 — Data Safety | Open | Campaigns, characters, settings and keys stay safe through export, import, restore and backup; long campaigns stay small. Done: full backup and restore, safer import and export, log redaction. | #562 safety copy before restore, Replace import and delete; #564 smaller snapshots; #561 manage the character library; #563 duplicate or branch a campaign |
| M14 — 5e Rules in Play | Open | The fifth-edition sheet ([ADR-012](decisions/ADR-012-srd-character-sheets.md)) drives play: checks use the sheet's bonuses, conditions and armor give advantage or disadvantage (#571), and the model sees inventory and spells (done). Left: the rest of the rules. | #568 death saves; #569 spell slots, hit dice and rests; #570 inventory and gold; #572 level up |
| M15 — Code Health | Open, ongoing | Refactors, tests, tooling and docs from the December 2026 code review ([review-2026-12.md](review-2026-12.md)). No behaviour change unless an issue says so. | 25 issues, #573–#600 and #662 |

## Shipped outside the milestones

- **Play without game rules, and relationship roleplay:** a narrative play style with no dice or rules text (#286), characters without statistics (#287), a relationship campaign type (#288), relationship status in play and the journal (#289), and structured content limits, with romance only between adult characters (#290).
- **Long-campaign memory (epic #476, merged 2026-12-12):** facts named in play go into the prompt first and stay a few turns, pinned facts, a model-written story summary of older turns, lorebook entries as lore facts, and recall tests that check planted details 30+ turns later.
- **A campaign's own copies of its characters** ([ADR-016](decisions/ADR-016-campaign-character-copies.md), #515): editing a character in a campaign changes that campaign's turns.

## Next up

1. **The pilot (M6).** Rehearse a rollback on a device (#370), then run the MVP release gate with a pilot user (#252). After it, decide which hidden features return to simple mode (#439).
2. **The storybook play screen (#339),** then art polish (#363, #367).
3. **Data safety (M13),** starting with the safety copy before destructive actions (#562).
4. **5e rules in play (M14).**
5. **The map after the MVP (#354, #357, #353).**
6. **Google Play,** once it is off hold (#251, #656).

Code health (M15) runs alongside all of these.

Detailed work belongs in GitHub Issues and the project board.
