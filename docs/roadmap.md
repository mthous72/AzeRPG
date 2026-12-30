# Roadmap

Last updated 2026-12-30 (main 3aaee81e). The latest release is 0.9.0 (`main-pre.19`, 2026-12-30), built from that commit. Milestones and issues live on GitHub; this page says where each milestone stands and what comes next. The milestone numbers are not the order of work.

AzeRPG installs directly: an Android APK and a Windows installer from the GitHub Releases page ([ADR-010](decisions/ADR-010-standalone-distributions.md)). Work towards Google Play distribution has started (#251, #656); nothing is published there yet.

## Milestones

| Milestone | Status | What it covers | Open issues |
|-----------|--------|----------------|-------------|
| M0 — Foundation | Done | Repository conventions, application shells, configuration, test harness, architecture decisions, and the local check script (`pwsh tools/check.ps1`). GitHub Actions runs the format, analysis and tests of each pull request, and the tests again as the Google Play build (#1419). | — |
| M1 — First Playable Session | Done | Campaign storage, character creation, a primary NPC, OpenRouter streaming, and the first playable turn. | — |
| M2 — Character System | Done | Markdown, JSON and PNG card import; validation; repair; provenance; NPC management. | — |
| M3 — Living Campaign | Done | Campaign briefs, Acts, scenes, beats, outline review, adaptive progression and pacing, run by the on-device engine ([ADR-009](decisions/ADR-009-engine-on-device.md)). | — |
| M4 — Narrative Rules and Continuity | Done | Narrative checks, NPC state, memories, relationships, journal, timeline, recaps and continuity warnings. | — |
| M5 — Android Beta | Done, except Google Play | Crash reporting, performance checks before and after M7 (#362), and local-first storage. Every build is standalone, so there is no staging deployment. | #251 Play app ID, signing and testing track, and #656 report an AI reply in the app, a Play requirement *(both partly done, [lower priority](#lower-priority-google-play))* |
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
- **Rules as data and NPC behaviour:** conditions and check modifiers as rules data (epic #867), legal options offered by the engine for the model to pick from (epic #868), and NPC response rules, a weighted draw of NPC actions (since [removed](research/narration-variety.md), as it made stories no better) and NPC activity and pursuit (#834, #835, #836).
- **Easier to use (epic #934):** a simpler provider step, starter quests, what's new and first-use hints, and merged menus and pages (#935 to #938, #950 to #956).
- **Cards:** import a card from a link (#973), send a card's example messages so the main NPC keeps its voice (#1031), offer a speech style from them (#1033), edit it in the character form (#1034) and generate full V2 cards from random rolls (#1035).
- **Local usage log** with a launch notice and opt-out (#967, [ADR-024](decisions/ADR-024-local-usage-log.md)).
- **Long-campaign memory search:** stored facts and older turn text are searched by the player's action, the recap is told which facts and names to keep, and recall was measured at depth and in other words (#996, #998, #999, #1001, #1004, #1007, #1012). #1013 and #1014 were closed as not planned. An optional on-device model also finds memories by meaning, offered under Tools and on the home screen (#1083, #1085, #1088, #1092, [ADR-025](decisions/ADR-025-on-device-memory-model.md)).
- **Content and relationships:** the prompt states the NPC's current feeling and why it changed, a score moves a limited amount a turn, new campaigns send the content limits they show, a relationship pace setting, and the adults-only rule on all generating requests with character age recorded (#1045 to #1050). New campaigns default to Relationship (#1067).
- **Providers and models:** the Providers page lists only your providers, one page chooses a campaign's models, and provider costs and data rates are said up front (#1057, #1058, #1059, #1063). Qwen4 35B has a profile that stopped its turns failing in a 300-turn playtest ([#1162](research/issue-1162-qwen4-profile.md)). It is the recommended model (#1187) and OpenRouter's default for new campaigns, and campaign fill and generated characters work reliably on it ([#1192](research/issue-1192-qwen4-default.md)). Older campaigns with no model chosen keep Claude Haiku 5.5.
- **Random encounters and fights:** a small request before each reply places the scene on a danger grid (#1080) and the engine rolls encounters (off by default), and in D&D 5e campaigns the engine rolls attacks, damage and healing (epic #1077: #1078, #1079, #1081). A bard can give a companion Bardic Inspiration (#1086), and a battle panel shows what everyone in a fight has left (#1089). The danger score is asked for before the reply instead of with it (#1129), trap or fall damage is kept on a turn with a rolled attack (#1113), and the player is told when a fight proposal is refused (#1114).
- **Replies the app could not read or showed wrongly (2026-12-25, from the relationship playtest #1141):** state updates shown as story text (#1174), a story that opens with a speaker tag (#1181), a line with no closing quote mark (#1175), broken tags (#1176) and stray braces after speech (#1184). Characters have an optional pronouns field (#1177).
- **A first turn that works (#1164):** a key is tested when it is saved, setup says when a model is paid, Groq is no longer suggested, and Google AI Studio's models no longer think until a reply is cut off ([note](../thoughts/shared/playtests/2026-12-25-1164-free-openrouter-models.md)).
- **Repeated phrasing (#1241):** short refrains, full names said aloud and the player's words said back are named to the model, with a standing rule against saying the player's words back.
- **The outline follows the story (#1185):** each turn is judged, so beats and the relationship score follow what happened (#1202).
- **Relationship pace and arcs:** 33, 66 and 85 turns to "close" at quick, steady and slow, with fights and crises faced together climbing faster and hard to lose (#1142, #1214); a new chapter or an ending when the arc is finished (#1156, #1217); NPCs keep their own goals in play (#1150, #1219). A move for a stalled scene (#1157, #1220) and a line holding a cold or difficult card's manner (#1201, #1222) showed no clear difference in playtests and were not merged.
- **Get started (epic #1163):** the page (#1165), voices (#1166), memory enhancement (#1167), and backup and reading comfort (#1168).
- **In-world time (#1110):** a day and time of day that the reply moves, with a least time for plainly stated journeys, sleeps and waits (#1232). In playtests most unusual phrasing of a meal or a long journey still moved nothing, and nothing reads the clock for rests or durations yet.
- **D&D 5e faults from what #1109 supports (#1206):** a dead character no longer rolls checks or acts (#1208), a trap turn answered in prose still rolls its save (#1212), a short rest is no longer refused for a wrong hit die (#1213), a save written as a skill is rolled as a saving throw (#1236), and a trap is no foe and a fight the player leaves ends (#1237). An attack with the player's own weapon is rolled for the player (#1209), a failed check gets nothing it was trying for while a purchase at the asking price still goes through (#1210), a whole reply that ends on a speech tag keeps its updates (#1211), and an item or gold change that names no character is the player's (#1274).
- **Traps and hazards the engine keeps (#1128, all six steps of the [plan](plans/issue-1128-hazards.md)):** the story sets traps and the engine rolls them, and rolls a hazard that Encounters draws. A trap the story sets is remembered with its save and severity, with no added request. In a playtest with 20 stored traps, Qwen4 35B rolled 19 and DeepSeek V4.1 Flash 20. The engine refuses a copy of a trap just met. Of its own accord Qwen set 4 in the last 120 turns, one of which may have gone off unfairly, and DeepSeek none. A trap that only the player's text says they set off is described by the check decision and rolled once (#1264). Over 100 turns with 20 such triggers, Qwen4 35B rolled 15, short of the bar of 18, which the owner waived; DeepSeek rolled 18, then 17, and has not been played on the last version of the script. Locks and secrets are kept and rolled too (#1270): in the last playtest both models matched 19 of 20 tries, DeepSeek accepted one of three keys the story never gave, and each model gave away one of ten secrets.
- **A Credits link to support the project** (#1258).
- **D&D 5e for a full adventure (most of epic #1108, merged 2026-12-27 to 2026-12-30):**
  - Fights: initiative (#1116), foes that spread their attacks, flee or surrender (#1117, #1118), Multiattack, breath weapons and resistances (#1115), weapon proficiency, cover and opportunity attacks (#1121), and XP and coin for a won fight (#1119).
  - Conditions, healing, death and rests by the rules (#1123 to #1126, #1327, #1331, #1332), and passive Perception, tool, group and contested checks (#1127).
  - Companions that act and level up (#1136, #1137), encounters sized for the party (#1130), class features, Fighting Styles, Weapon Mastery and feats (#1132, #1133, #1348, #1364, #1376).
  - Ammunition, attunement and encumbrance (#1135), limits on what the story awards (#1122), NPC attitude in checks (#1131), a shop (#1344) and pay for a finished quest beat (#1345).
  - Spells (part of #1134): concentration, saves against spells, higher slots, prepared spells, and effects such as Bless, Mage Armor and Sleep.
  - A menu to use a potion, spell or feature with a turn (#1317), and a check of the story against the dice (#1111, off by default).
  - One action can hold a check and an attack, in either order (#1112). Two checks in one action are not done, as the owner agreed.
  - With Encounters on, a creature, foes or a hazard can break off a rest (#1326).
  - After the player character dies, carry on as someone already in the campaign or bring in a new character (#1330). Dead characters are marked in the list of other NPCs sent to the narrator (#1412).
- **Prices and trap damage:** a price in silver or copper is charged in its own coin (#1275), and the story is told a trap's harm is already counted (#1251).
- **Character cards:** fifteen starter characters, editing and adding cards in the library (#1311, #1320), filling in a card and its whole sheet (#1325, #1336, #1350), and age checks on a card's other text and lorebook entries (#1316, #1333). The Characters screen says whether a character is for a relationship or an adventure, and whether it has D&D statistics (#1367).
- **Portraits:** kept and shown (#1365, [ADR-028](decisions/ADR-028-character-portraits.md)), or made by an image model with the player's own key (#1395, [ADR-030](decisions/ADR-030-created-portraits.md)).
- **Relationship play (merged 2026-12-29 and 2026-12-30):**
  - A relationship has a kind (friendship, romance, rivalry, family or open) and a status such as friends or partners, which the story can change and the engine checks (#1146). Romance needs both characters to be known adults. Existing campaigns are open and play as before.
  - The status line uses words that fit the kind (#1147), and the journal marks setbacks, recoveries and each change of status (#1148).
  - The judge request after each turn also notices when a romance, friendship or family tie is broken off for good (#1422).
  - Promises and plans are kept until they are met or broken (#1152), how other characters feel is followed too (#1158), and a relationship between two NPCs keeps both directions (#1159).
- **How a character is played (merged 2026-12-29 and 2026-12-30):** the story model gets the main NPC's personality and goals (#1399), up to five core traits with how each shows (#1400), and topics the NPC guards until the relationship is close enough (#1401). A supporting NPC the player names is played from their card with or without an outline (#1405), and the model gets up to 240 characters of each of their traits, instead of 120. A name that Qwen4 35B wrote a speaker tag in place of is put back (#1406).
- **The Google Play build's content rules:** no sexual text in cards, lorebooks and campaigns, whether imported, typed or filled in (#1379), and an on-device check of portraits (#1372, [ADR-029](decisions/ADR-029-portrait-check.md)).

## Next up

The owner sets the order. This order was set on 2026-12-26: Google Play work waits until the owner is at their PC. Relationship play still comes before new D&D 5e features, because Relationship is the default for new campaigns (#1067); most of the D&D 5e epic was merged from 2026-12-27 to 2026-12-30, and much of the relationship epic on 2026-12-29 and 2026-12-30. Three epics are open: relationship play with depth (#1140), D&D 5e mechanics for a full adventure (#1108) and a Get started page (#1163).

Story (no dice) is about the adventure and telling an interactive story: its rolls guide the story and are not rules (owner, 2026-12-26). So engine logic there covers when something happens and where the outline stands, and the model decides what happens. Strict rules and SRD tables are for D&D 5e campaigns. A question of a D&D 5e rule or mechanic is decided from the SRD 5.2.1 text in [mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown) (owner, 2026-12-26): see [srd-data-sources.md](architecture/srd-data-sources.md#rules-reference-for-decisions). The open D&D 5e issues name the files to read.

Claude Haiku is not used in tests or playtests (owner, 2026-12-25). Paid runs on Qwen4 35B and DeepSeek V4.1 Flash are allowed; any other paid run needs the owner's go-ahead.

### Now

1. **After release 0.9.0 (`main-pre.19`):** published on 2026-12-30 from `main` at 3aaee81, as a pre-release on GitHub: three Android APKs, the Windows installer and zip, and the Linux bundle ([release notes](operations/release-notes-0.9.0.md)). The release before it is 0.5.4 (2026-12-24); no 0.5.5 was published. Nothing is on Google Play. What's New is no longer held to five lines: this release has fifteen. In 0.9.0 the card scrolls in a box of its own, which on a phone fills the menu and keeps every swipe: **Got it** and the menu are reached only by dragging the card's title. Fixed on `main` after the release, so the next build has it.
   - The built apps were not installed or started before publishing. Install 0.9.0 over 0.5.4 on a phone and on Windows, and look at the What's New card with its fifteen lines.
   - Check by hand: the database upgrade on a phone with real campaigns, saved keys after the `flutter_secure_storage` upgrade (#1171, [plan](plans/issue-590-secure-storage-upgrade.md)), and the Memory enhancement download (#1228). The owner reports that the download worked, on a platform not recorded.
   - The Windows integration tests did not run for this release: the security software on the release computer still blocks them (#1019). The build script stops there, so the Android and Linux steps were run by hand with the script's settings.
   - Much of the D&D 5e work since 0.5.4 is tested in code and has not been tried in the running app. The same holds for the relationship and character work merged on 2026-12-29 and 2026-12-30.
   - Count taps, screens and minutes to a first reply on 0.5.4, which has no Get started page, and then on 0.9.0. These are the "before" and "after" figures for #1169. The 0.5.4 files are still on its release page.

### Next: finish what has merged

- **The outline follows the story (#1185):** 1 finish in 8 runs contradicted its turn, and a reconciliation can finish early. Still to decide: whether the judge replaces the beat proposal in the story reply or only fills in. Adventure outlines have not been tested.
- **Relationship pace (#1142):** turns to "close" are not measured in play, and slow and quick have not been played.
- **Arcs and NPC goals:** what happens when the arc is finished (#1156) has not been tried with a live model. Asked about an NPC's goal, Qwen4 35B came back to it in 3 of 5 runs and DeepSeek V4.1 Flash in 5 of 5 (#1150).
- **A relationship's kind and status (#1146, #1422):** played only on two free Gemma 4 models. The smaller one marked 1 of 6 break-ups before the judge was asked, and 8 of 8 with it. Not played on Qwen4 35B or DeepSeek V4.1 Flash.
- **Promises and plans (#1152):** the playtest used one promise, made by the player's character. 5 of 144 campaigns settled it a turn or two early, and 6 small things were recorded that nobody would call a promise.
- **Guarded topics (#1401):** a guarded secret was told in 5 of 640 replies, each when the player pressed a second time. Pressing for longer was not tested. In an adventure, which usually keeps no score, a topic set to open at warming or close stays guarded.
- **Core traits and card goals (#1399, #1400):** on DeepSeek a trait shows more often when nothing asks for it (14 of 48 replies, from 5). A card goal still unfinished is no longer sent once play sets any goal.
- **A rest broken by an encounter (#1326):** Qwen4 35B took 3 of 20 other actions for a rest, such as lying down to listen to the rain. Told that a long rest was broken, each model still wrote on to morning in 1 of 8 replies.
- **After the player character dies (#1330, #1412):** the dead character was still treated as alive in about 2 of 24 replies, and marking them dead in the list of other NPCs made no measurable difference (0 of 96 against 1 of 96).
- **Get started (#1163):** the page has not been tried by hand on a phone or with a screen reader, and voice has not been tried on a device. The new-player test (#1169) needs people who have not used the app.

### Later

- **Relationship play, what is left (epic #1140):** measure Explicit mode over a long relationship (#1143), more than one measure of a relationship (#1144), time that passes between scenes (#1153), an arc for each kind of relationship (#1154), and changing a campaign's type and pace during play (#1160). DeepSeek can stay on one beat for more than 8 turns (#1306).
- **D&D 5e, what is left (epic #1108):** the rest of the spell effects (#1428), and asking the player to confirm a payment the story sets (#1284). Left in #1428: Haste, Slow, Warding Bond, spells with several saves such as Flesh to Stone, rituals, and foes who concentrate.
- **Traps and hazards, left open when #1128 closed:** a claimed key can still be accepted when the story only mentions one, and a secret is now and then given away.
- **Encounters and Story (no dice), from a review on 2026-12-26:** in a Story campaign a drawn encounter is an idea and not a count (#1277); no encounter is rolled on a turn whose danger score did not arrive (#1278); and notice game terms and the engine in a Story campaign's narration, after counting them in the transcripts (#1279). #1277 and #1278 change prompt wording. The owner has not placed these in the order yet.
- **Cards and pictures:** import Perchance characters from a link (#979), portraits for the starter characters (#1366), and pictures for the story (#982), of which character portraits are done (#1395).

### Lower priority: Google Play

Waits until the owner is at their PC (2026-12-26). The hold on this work was lifted the same day, and nothing is published on Google Play yet.

- **Privacy policy (#1267):** drafted on the branch `docs/issue-251-privacy-policy`; the developer name, contact email and effective date are blank. It is then published and linked in the app.
- **App ID, signing and testing track (#251):** `tools/check.ps1 -Play` builds the bundle, which has no Explicit mode, always fades to black, and refuses sexual text and portraits. Each pull request's tests also run as that build (#1419). The Play Console steps wait. The portrait check has not been measured on explicit pictures or on a phone with little memory, and the bundle is about 94 MB larger for its model.
- **Reporting an AI reply (#656):** built, and the report Worker is deployed ([tools/report_worker](../tools/report_worker/README.md)), so builds from current `main` send the reports players choose to send. Left: check a report from a phone, and close the Worker setup issue (#1262).

### Maybe

- **The NPC may not answer or act first (#1149), and the engine decides whether the NPC agrees (#1151):** in the playtest the NPC acted first on 33 of 36 openings and refused 34 of 45 requests without them. Wait for a model that does worse.
- **Fewer extra requests per turn (#988):** Qwen4 35B is at 1.03 story requests a turn (#1162). What was left was Claude Haiku, which is out of tests. #1185 adds a request on purpose.
- **Performance:** a longer cacheable prompt prefix (#989), and measuring and trimming the engine instructions (#991).

### Blocked

- **A clean Windows integration run (#1019):** the GitHub half is done. The local half waits for the security software on the release computer to allow the build folder.

### On hold

- **The pilot and its follow-ups (#370, #252, #439, #440):** put on hold by the owner on 2026-12-17. The rollback rehearsal (#370) comes first, then the MVP release gate with a pilot user (#252), then the decision on which hidden features return to simple mode (#439, epic #440).
- **The storybook play screen epic (#339) and its open children:** on hold since 2026-12-17. The children left are chapter breaks (#751), art polish (#363) and full-resolution art sources (#367), in that order. The rest of the epic is done.
- **More rule systems (#669):** an epic to split into child issues first.

Detailed work belongs in GitHub Issues and the project board.
