# Roadmap

Last updated 2026-12-24 (main 0a097a8). Milestones and issues live on GitHub; this page says where each milestone stands and what comes next. The milestone numbers are not the order of work.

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
| M6 — MVP Release | On hold | Rehearse a rollback, run the release gate with a pilot user, and fold in their feedback. See [release-and-rollback.md](operations/release-and-rollback.md). | #370 rollback rehearsal *(on hold)*; #252 pilot and MVP release gate *(on hold)* |
| M7 — Pretty UI | Mostly done | The storybook look: parchment theme and serif fonts, book art, the open-book frame, a main menu of closed books, page-turn transitions, the credits screen, and the play screen in the open book (#746 to #750: book prose, quill composer, marginal notes). Left: chapter breaks and art polish. | #339 storybook play screen epic and its children #751 chapter breaks, #363 art polish and #367 full-resolution art sources *(all on hold)* |
| M8 — Interactive Map | Done | Places the story visits, proposed by turns, laid out on a map, listed in a Places page and corrected by hand ([ADR-011](decisions/ADR-011-locations-and-map.md)). Outline scenes name their places (#352), places come from character cards (#356) and lorebook files (#357), and existing campaigns can build a map (#355). | — |
| M9 — Simple Mode | Done, one decision left | Import your character card, optionally NPC cards, and play. Everything else sits behind an Advanced features setting, off by default ([ADR-013](decisions/ADR-013-simple-mode.md)). | #439 after the pilot, decide which hidden features come back *(on hold)*; #440 epic *(on hold)* |
| M10 — Free Inference Providers | Done | Providers beyond OpenRouter: a bundled free-provider catalog, sign-up links, a key per provider, provider and model per task, custom OpenAI-compatible endpoints (Ollama, LM Studio) and a backup provider on rate limits ([ADR-014](decisions/ADR-014-multiple-inference-providers.md)). Built-in paid providers followed ([ADR-015](decisions/ADR-015-built-in-paid-providers.md), #508). | — |
| M11 — Reliable Turns | Done | Turns that don't fail, time out or lose narration already shown; prompts within budget; provider streams handled correctly. | — |
| M12 — Play Screen Polish | Done | Scrolling, Enter to send, undo and regenerate, safe Back, accessibility, and simple mode kept simple. | — |
| M13 — Data Safety | Done | Campaigns, characters, settings and keys stay safe through export, import, restore and backup; long campaigns stay small. Full backup and restore, safer import and export, log redaction, a safety copy before destructive actions, smaller snapshots, a character library you can manage, and duplicating or branching a campaign. | — |
| M14 — 5e Rules in Play | Done | The fifth-edition sheet ([ADR-012](decisions/ADR-012-srd-character-sheets.md)) drives play: checks use the sheet's bonuses, conditions and armor give advantage or disadvantage (#571), and the model sees inventory and spells. Death saves, spell slots, hit dice, rests, inventory, gold and level up are in. | — |
| M15 — Code Health | Done, manual checks left | Refactors, tests, tooling and docs from the December 2026 code review. No behaviour change unless an issue says so. Stronger lints and the Dart 3.13 floor are in (#590, #831). The `flutter_secure_storage` 11 upgrade shipped in #854, after step A (#845) and with `file_picker` 13 in #851. The manual upgrade checks on Windows and Android are not done yet; see [issue-590-secure-storage-upgrade.md](plans/issue-590-secure-storage-upgrade.md). | — |

## Shipped outside the milestones

- **Play without game rules, and relationship roleplay:** a narrative play style with no dice or rules text (#286), characters without statistics (#287), a relationship campaign type (#288), relationship status in play and the journal (#289), and structured content limits, with romance only between adult characters (#290).
- **Long-campaign memory (epic #476, merged 2026-12-12):** facts named in play go into the prompt first and stay a few turns, pinned facts, a model-written story summary of older turns, lorebook entries as lore facts, and recall tests that check planted details 30+ turns later.
- **D&D 5e for stories you direct (#784):** a game master story can play the rules style; its NPCs roll checks and have hit points, conditions and death saves ([ADR-018](decisions/ADR-018-game-master-stories.md)). Two fixes from its playtest: no condition is removed from a dead character (#857), and an NPC who is down cannot make a check (#858).
- **Read aloud with the device's voices (#769), and a player for returned audio clips with a cache (#813),** and a daily check for newer releases with a link to the download (#773).
- **Places, selection and cards:** ask before a turn adds a place to the map (#788), select and delete several characters, campaigns or places at once (#786), favorite characters (#787), choose Simple or Advanced at start-up (#789), XP or milestone levelling (#801), and several characters pulled from one card (#785).
- **NPC memories are campaign facts (#600, #839):** one memory system instead of two. The code-health refactors that went with it: one loader for load, error and retry (#833), and split large files (#837, #838).
- **Refusing models:** a refused turn can replay on an NSFW fallback provider (#699), and models that refuse Explicit mode turns are flagged (#700).
- **Multiclass characters on the 5e sheet (epic #866, [ADR-021](decisions/ADR-021-multiclass-sheets.md)):** a sheet may have two or more classes. Rules data (#870), the sheet model with derived statistics and golden cases worked from the SRD tables (#871), rests with mixed hit dice and Pact Magic (#872), adding a class and choosing the class at level-up in the builder (#873), the prompt and sheet summary naming every class (#874), and compatibility tests with these docs (#875). A one-class sheet is stored as before, so old cards, campaigns, bundles and builds are unaffected.
- **A campaign's own copies of its characters** ([ADR-016](decisions/ADR-016-campaign-character-copies.md), #515): editing a character in a campaign changes that campaign's turns.
- **Read aloud beyond device voices:** a speech server you run (#815) with the next clip fetched ahead (#816), a voice for the narrator and each NPC from hidden speaker tags (#772, #895, [ADR-022](decisions/ADR-022-dialogue-speaker-attribution.md)), cloud voices with your own key (#770) and an opt-in on-device Kokoro voice (#898, [ADR-023](decisions/ADR-023-on-device-kokoro.md)). Research: #812, #814.
- **Rules as data and NPC behaviour:** conditions and check modifiers as rules data (epic #867), legal options offered by the engine for the model to pick from (epic #868), and NPC response rules, a weighted draw of NPC actions (an Advanced experiment) and NPC activity and pursuit (#834, #835, #836).
- **Easier to use (epic #934):** a simpler provider step, starter quests, what's new and first-use hints, and merged menus and pages (#935 to #938, #950 to #956).
- **Cards:** import a card from a link (#973), send a card's example messages so the main NPC keeps its voice (#1031), offer a speech style from them (#1033), edit it in the character form (#1034) and generate full V2 cards from random rolls (#1035).
- **Local usage log** with a launch notice and opt-out (#967, [ADR-024](decisions/ADR-024-local-usage-log.md)).
- **Long-campaign memory search:** stored facts and older turn text are searched by the player's action, the recap is told which facts and names to keep, and recall was measured at depth and in other words (#996, #998, #999, #1001, #1004, #1007, #1012). #1013 and #1014 were closed as not planned. An optional on-device model also finds memories by meaning, offered under Tools and on the home screen (#1083, #1085, #1088, #1092, [ADR-025](decisions/ADR-025-on-device-memory-model.md)).
- **Content and relationships:** the prompt states the NPC's current feeling and why it changed, a score moves a limited amount a turn, new campaigns send the content limits they show, a relationship pace setting, and the adults-only rule on all generating requests with character age recorded (#1045 to #1050). New campaigns default to Relationship (#1067).
- **Providers and models:** the Providers page lists only your providers, one page chooses a campaign's models, and provider costs and data rates are said up front (#1057, #1058, #1059, #1063).
- **Random encounters and fights:** the story scores each scene's danger and the engine rolls encounters (off by default), and in D&D 5e campaigns the engine rolls attacks, damage and healing (#1078, merged in #1094 with parts of #1079 and #1081, which are still open).

## Next up

The owner sets the order. These are the open issues that are not on hold, grouped by subject.

- **Random encounters and fights (epic #1077):** the SRD monster list with terrains (#1079, in progress), playtesting and tuning with real models (#1080, in progress), creature statistics (#1081; mixed groups are left) and a battle panel (#1089).
- **D&D 5e:** Bardic Inspiration that a companion can hold and use (#1086, in progress).
- **Cards and pictures:** import Perchance characters from a link (#979), and research image generation (#982).
- **Testing:** a clean Windows integration run, locally and on GitHub (#1019).
- **Maybe (performance):** fewer extra requests per turn (#988), a longer cacheable prompt prefix (#989), and measuring and trimming the engine instructions (#991).

The `flutter_secure_storage` manual upgrade checks on Windows and Android are also left ([plan](plans/issue-590-secure-storage-upgrade.md)). No open issue tracks them.

### On hold

- **The pilot and its follow-ups (#370, #252, #439, #440):** put on hold by the owner on 2026-12-17. The rollback rehearsal (#370) comes first, then the MVP release gate with a pilot user (#252), then the decision on which hidden features return to simple mode (#439, epic #440).
- **The storybook play screen epic (#339) and its open children:** on hold since 2026-12-17. The children left are chapter breaks (#751), art polish (#363) and full-resolution art sources (#367), in that order. The rest of the epic is done.
- **More rule systems (#669):** an epic to split into child issues first.
- **Google Play (#251, #656):** paused by the owner on 2026-12-10 and 2026-12-13. The code for #251 is merged; the Play Console steps wait. Reporting an AI reply in the app (#656) is a Play requirement.

Detailed work belongs in GitHub Issues and the project board.
