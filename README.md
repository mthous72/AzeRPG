# AzeRPG

AzeRPG is a roleplaying app for people who enjoy SillyTavern but want an easier interface. Import your character cards, add an API key from a provider such as OpenRouter, and play. It runs on Android phones and Windows PCs, keeps your stories on your device, and needs no server to set up and no extensions to configure.

Behind the chat, AzeRPG acts as the game master: it narrates, plays every NPC, and keeps track of what happened, who knows what, and how the characters feel, so long stories stay consistent.

AzeRPG is an independent project. It is not affiliated with, endorsed by, or based on the code of SillyTavern; it reads the same character card formats ([ADR-005](docs/decisions/ADR-005-sillytavern-reference-boundary.md)).

## Why it's easier

- **No server.** Install the app and open it. The whole campaign engine runs on your phone or PC ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)).
- **Simple mode by default.** The home screen has **New campaign** and **Continue**. Everything else waits behind one switch, **Settings › Advanced features**. AzeRPG opens in the mode you used last, Simple on a first install; change it under **Settings › Start-up mode** ([ADR-013](docs/decisions/ADR-013-simple-mode.md)). On a first install, once your key is saved, you can start a ready-made **starter quest** (a D&D adventure or a relationship story) in one tap, or **Skip**; they stay under **Tools › Starter quests**.
- **Memory without bookkeeping.** The app writes its own story summary, recaps and facts as you play, and puts the relevant ones in each prompt. You don't manage summaries or World Info by hand.
- **Keys in one place.** **Tools › Providers** lists free and paid providers, links to each one's key page, and tests your key when you save it: a rejected key is not saved (#1164).

## Install

AzeRPG is in pre-release. Builds are on the [Releases page](https://github.com/mthous72/AzeRPG/releases); each release lists its files and what changed.

- **Windows 10/11 (x64):** download `azerpg-windows-setup-<commit>.exe` and run it. It installs for your user only, with no admin rights, and adds a Start menu shortcut. The installer is not code-signed, so Windows SmartScreen warns about an unknown publisher: choose **More info**, then **Run anyway**. The `.zip` is the same app without an installer.
- **Android:** download `azerpg-android-<commit>.apk` on your phone and open it. Allow installs from this source when Android asks. A newer APK installs over an older one and keeps your campaigns. (AzeRPG is not on Google Play yet.)
- **Linux (x64):** `azerpg-linux-<commit>.tar.gz` is built with each release but has not yet been tested on a Linux machine ([platform support](docs/platform-support.md#supported-targets)).

macOS is not built for now (#315), and there is no web version.

Before installing a build that upgrades the database, read its release notes: some upgrades can't be rolled back by reinstalling the older build, so export or back up first.

### Updates

AzeRPG can tell you when a newer build is out.

- **Check for updates:** in **Tools** and on **Credits and licenses**. It says whether you have the latest version, or shows what changed with a **Download** link for your device. Open the downloaded file to install it: on Android the new APK installs over this one and keeps your campaigns; on Windows run the setup. AzeRPG downloads and installs nothing itself.
- **Automatically, once a day:** AzeRPG checks after the home screen shows and, if there is a newer build, offers a small banner with **Download**, **See what's new**, **Skip this version** and **Later**. Turn it off with **Settings › Check for updates automatically**.
- **What it sends:** a request to GitHub's public release list, which sees your IP address and the name "AzeRPG". No key, account or campaign data is sent ([ADR-017](docs/decisions/ADR-017-update-checks.md)). With the automatic check off, and without pressing Check for updates, AzeRPG never contacts GitHub.
- **Always there:** the link to [all releases on GitHub](https://github.com/mthous72/AzeRPG/releases), including when the check fails. Development builds do not check, but still show it.

## Start playing

1. **Add a key.** Tap **New campaign**. If you have no key yet, AzeRPG shows **Connect a provider** first: pick a provider, tap **Get a key**, paste the key, save it, and **Continue**. Two are listed first: Google AI Studio, which has a free tier (turns are charged if your Google project has billing on), and OpenRouter, whose default model, DeepSeek V4.1 Flash, is paid but low-cost.
2. **Import your cards.** Choose your own character's card, then the NPC cards you want: none, one, or up to 6. The first NPC is the main one. Cards can be PNG (`chara` or `ccv3`), JSON, or Markdown.
3. **Play.** If the cards have greetings, pick the one that opens the story (alternate greetings included). The narrator retells it in the story's voice, and you take it from there.

Your campaigns are under **Continue**. Keys and providers are under **Tools › Providers** at any time.

## Coming from SillyTavern

What carries over from a card:

- Name and description: these are what the model is told about your character and every NPC.
- Personality and goals: for the main NPC on every turn (about the first 500 characters of each, #1399), and for another NPC when the scene, you or the last two turns name them. The main NPC's goals are given as what they wanted when the story began, and only until play sets new ones. Your own character's are kept but not sent, so the narrator doesn't decide for you.
- Core traits: you can add up to five to an NPC in the character editor, each with one line on how it shows, such as "Laconic: answers a long question with one word". The main NPC's go to the model on every turn, and another NPC's when the scene, you or the last two turns name them (#1400).
- Guarded topics: you can give an NPC up to five things they avoid talking about, what they do instead, and how close you must be before they may open up. Used for the main NPC. The narrator is told which are still guarded; you see that only in Director mode (#1401).
- Pronouns: you can add them in the character editor; without them, the narrator uses the ones in the description and is told not to guess (#1177).
- Example messages (`mes_example`), for the main NPC only: story turns send them so the character keeps the voice the card wrote. The model is told to match how the character talks, not to reuse the lines. About the first 400 tokens go, in whole exchanges, and they are the first thing left out when a model's context is too small. With Advanced features on, the character editor can also write a short speech style from them for you to check.
- Every other field (scenario, system prompt, creator notes and so on) is kept with the card but not sent to the model: AzeRPG writes its own prompt.
- Greetings and alternate greetings, with `{{char}}` and `{{user}}` filled in.
- The card's embedded lorebook (`character_book`). After import you mark each entry as a **Place**, **Lore** or **Skip**. Lore entries come up when the story mentions their name or keywords; `constant` entries are always known. SillyTavern's other activation settings (secondary keys, regex, order, depth, probability, budget) are ignored: AzeRPG decides what goes in the prompt (#356, #474).
- Standalone lorebook / World Info files (`.json`), with **Import lorebook** on a campaign's Places page. You mark the entries the same way; places go on that campaign's map and lore into its facts. Importing the same file again adds nothing twice. Files up to 5 MB and 500 entries (#357).

What doesn't carry over:

- Chats, presets, extensions and group chats are not imported. A campaign with several NPC cards plays them all in one story.
- There are no swipes. You can **Undo** or **Regenerate** the latest turn.

## Features

**Story and memory**

- Streamed replies, with **Stop**, and **Retry** or **Dismiss** when a turn fails. A retried turn is never saved or billed twice.
- **Undo** and **Regenerate** for the latest turn, in both modes (#546).
- Long-campaign memory: a model-written story summary of older turns, facts that stay in the prompt while they matter, pinned facts that are always there, and a **Recap** of the story so far.
- Hidden facts and the main NPC's private notes reach the model but aren't shown to you (unless you turn on Director mode), so NPCs can keep secrets (#522).
- **Varied narration** (on by default): a new story's opening is drawn from five the model suggests, with one extra request, and later replies are asked to leave out phrases and gestures they overused. Turn it off under **Play settings › Narration variety** (Advanced).
- Campaign outlines of acts, scenes and beats (Advanced): generated from a brief, editable, and followed turn by turn.
- Places the story visits, in a list and on a map that builds itself from play (Advanced).
- A journal of turns, checks and milestones (Advanced). **Director mode** shows the spoilers: outline notes, NPC state and hidden facts.
- **New places** (Advanced, per campaign): **Ask me** holds a place the story names until you **Add to map** or **Skip** it, or places are added by themselves. New campaigns ask; Simple mode adds them itself (#804, #805, #806).
- **Memory enhancement** (optional, Windows and Android with at least 4 GB of memory): a model of about 105 MB, run on your device, finds a memory when you use other words for it. Get it under **Settings › Memory enhancement** or **Tools › Memory enhancement** ([ADR-025](docs/decisions/ADR-025-on-device-memory-model.md)).
- **Read aloud:** narration in your device's voices (Android and Windows), or optionally a Gemini or ElevenLabs voice with your own key, your own speech server, or the Kokoro voice that runs on the device ([read aloud](docs/features/read-aloud.md)).

**Characters**

- Up to 6 NPCs in a campaign, counting the main NPC (Advanced allows a main NPC plus 6 more). Add, edit or remove NPC cards during play from **Campaign NPCs**.
- **Characters** on the play screen shows each character's sheet, or the card text when there's no sheet.
- Editing a character from a campaign changes only that campaign's copy, not your saved card ([ADR-016](docs/decisions/ADR-016-campaign-character-copies.md)).
- **Tools › Characters:** tap a saved character to edit the whole card, including greetings and alternates, scenario, example messages, instructions and lorebook entries. Campaigns already using it keep it as it was (#1311).
- Card checks with suggested repairs, a full card editor and a random character generator (Advanced).
- Fifteen ready-made characters ship with the app: six D&D adventurers with full sheets and nine for relationship stories. Add them from **Tools › Characters › Starter characters**.
- Star a saved character to list it first under **Favorites** when you pick one (#787). On the Characters page and in the **Continue** list you can select several and delete them with one confirmation (#809, #810); the Places page does the same for places (#811).

**Starting a campaign**

- A campaign can start from one character. **Fill in the rest** on the new campaign page asks the campaign's story model to write the empty fields (title, premise, story and tone, world rules, type, relationship start, play style) from the cards. You review them before they apply, and it never overwrites text you typed (#715, #718).
- **Expand** on a field builds on your text; **Clear** empties it and **Undo** brings it back (one step) (#716, #717). On campaign settings, **Regenerate from cards** writes new story and tone, world rules and custom instructions from the cards you pick; Save keeps them (#719).
- It runs only when you tap, uses the campaign's provider and model, never changes content limits, Explicit mode, heat level, engine rules or character cards, and is off in offline mode (#714).
- If it fails (no key, the model declines, a timeout, an unreadable reply, or a reasoning model that used its whole output limit before writing) a message says what to do and your text is kept (#720, #735).
- Each card is sent as one line per field (cut at 1,500 characters), plus the rest of its description and its lorebook entries, up to 6,000 characters a card and 12,000 in all. A card not sent in full is marked so the model knows. Alternate greetings are not sent: they are other openings, not facts. Fill requests allow 8,192 output tokens, room for a reasoning model's reasoning (#735). In the real-model playtest ([paid](thoughts/shared/playtests/2026-12-15-campaign-fill-anthropic-claude-haiku-5.5.md), [free reasoning](thoughts/shared/playtests/2026-12-15-campaign-fill-meta-muse-ember-1.1-free.md)), both models used all five planted details from past the cut and from the lorebook.

**Play styles and campaign types**

- **Story (no dice)** (the default in Simple mode and for relationship campaigns): no dice, hit points or conditions. Cards need no statistics.
- **D&D 5e** (Advanced, the default there for an adventure): D&D-style checks, hit points and conditions, with fifth-edition sheets built from the SRD 5.2.1 rules: class, species, background, equipment and spells ([ADR-012](docs/decisions/ADR-012-srd-character-sheets.md)).
  - Checks use the sheet's skill and save bonuses, and the prompt carries a short sheet summary (#565, #566).
  - A player character at 0 hit points is dying: the engine rolls a death save each turn, three successes make them stable and three failures kill them. Healing, or an ally stabilizing them, ends the saves (#567, #568).
  - Casting a levelled spell spends a slot and class resources are spent as the story uses them. A short rest spends hit dice to heal; a long rest restores hit points, hit dice, slots and resources (#569).
  - A bard can give a companion Bardic Inspiration: the engine spends the use, keeps the die with the companion and rolls it when a check, attack or save of theirs fails (#1086).
  - Items and gold change as the story picks them up, uses them and loses them (#570).
  - The engine spends an arrow, bolt, bullet or needle for each shot of a character with a sheet, gives half back after the fight, and adds the bonus of +1 to +3 armor and shields (#1135).
  - Say you spend a short rest attuning and the engine keeps it, three items at most. A Cloak or Ring of Protection and Bracers of Defense add to armor class, and a Wand of Magic Missiles and a Staff of Healing spend charges that come back at a long rest (#1135).
  - Turn on **Encumbrance** in the Engine rules and carrying too much, or armor too heavy for your Strength, slows you (#1135).
  - Levels come from milestones (a note offers one when the story finishes an act) or, if you choose it in the Engine rules, experience points (#572, #801). The XP of a fight is split evenly between you and the companions who fought (#1130).
  - The story is told the names of each character's class, subclass and species features, and an unarmoured monk rolls the Martial Arts die (#1132).
  - In a fight, say it or pick it from the use menu and the engine rolls Rage, Action Surge and Divine Smite: it spends the use, adds the damage, doubles the attacks and halves what a raging character takes (#1132). A Rage lasts until the fight ends or you go down, and nobody uses one unless the action says so.
  - A Charisma check to sway a friendly NPC has advantage, and a hostile one disadvantage, read from how they feel about your character (#1131).
- **Relationship** campaigns, the default for a new campaign with a main NPC: the story follows a relationship arc, and the play screen says how the main NPC feels about you and how the last turn moved it.
- **Fights and dice** (D&D 5e campaigns, with or without random encounters): the engine keeps each foe's hit points and armor class and makes every roll: checks, attacks, damage, healing, hit dice and death saves, for the characters and their foes. The story says who attacks whom, how dangerous a fall or a trap is and what heals someone, and never a roll or an amount. During a fight a battle panel shows everyone's hit points, the characters' spell slots and held bonuses, and each foe's hit points: beside the story on a wide window, behind a **Battle** button on a phone (#1089).
- **Game master stories:** **New campaign** asks **Play a character** or **Direct a story**. When you direct, you play no one: you say what happens and the NPCs act and talk. It plays Story (no dice) or D&D 5e, where the NPCs make the checks ([ADR-018](docs/decisions/ADR-018-game-master-stories.md)).
- **Random encounters** (Advanced, **Play settings › Encounters**, off by default): the story scores how dangerous each scene is, from -1 (safe or intimate) to 1 (deadly), and the engine rolls for something unexpected before each turn. The chance is zero in safe scenes and grows with the danger and with quiet turns. Creatures come from the SRD 5.2.1, chosen by terrain, danger and level, alone or in a group of up to six of the same kind. Companions who have fought beside you, or who have a sheet and are named in your action or the last reply, make it bigger: each adds the SRD 5.2.1 XP budget for their level (#1130). **More › Trigger encounter** brings a creature on the next turn, whatever the chance. Encounters work in both play styles. While they are on, a small extra request before each reply asks the model where the scene is and how close danger is (#1080).

**Content limits**

Every campaign has a protected rule that romantic or sexual content is only ever between adult characters. With Advanced features on, a campaign can also set:

- Romance on or off.
- How far romantic scenes may go: **Fade to black** or **Suggestive**. Explicit scenes need Explicit mode, below. The Google Play build always fades to black.
- Themes to avoid, and whether the NPC steers away in character or the narrator steps out when a limit is reached.

These go in the protected part of the prompt, which campaign instructions can't override ([ADR-006](docs/decisions/ADR-006-layered-system-prompt.md)).

**Explicit mode (18+)**

Explicit mode is for adults who want intimate scenes written in full. It is off by default for every campaign. With Advanced features on, turn it on under **Content limits**, when you create a campaign or from the play screen. The first time on a device, AzeRPG asks you to confirm that you are 18 or older.

- **Heat:** **Sensual** (desire and touch, not graphic), **Explicit** (graphic, plain words; the default) or **Intense** (explicit, with coarse language, dirty talk and longer scenes).
- While it is on, the romance, **Fade to black** or **Suggestive**, and limit-handling choices don't apply. Your themes to avoid and the adults-only rule still do.
- Your model provider's own policies and filters still apply: some providers and models refuse explicit content.

**No sexual content involving anyone under 18, in any mode.**

- Explicit mode needs an age for every character. Until then the campaign plays as fade to black, and **Content limits** has an **Add age** button for each one missing.
- A player character under 18 turns romance and Explicit mode off.
- While a child is in the scene, Explicit mode is off, and sexual words are refused in what you type and in the reply. This check matches plain words and does not catch euphemism. **Who's here** in **Content limits** corrects who is present.

**Providers and models**

- OpenRouter, a bundled catalog of free providers, and paid providers (Anthropic, OpenAI, xAI) with your own account ([ADR-014](docs/decisions/ADR-014-multiple-inference-providers.md), [ADR-015](docs/decisions/ADR-015-built-in-paid-providers.md)).
- Your own OpenAI-compatible server, such as Ollama or LM Studio, as a custom provider.
- On OpenRouter, new campaigns play DeepSeek V4.1 Flash 1214 (`deepseek/deepseek-v4.1-flash-1214`), with reasoning off, unless you pick another model. It is marked as recommended in the model list ([measurements](docs/research/issue-1478-deepseek-flash-default.md)). It costs more than Qwen4 35B A3B, the default before it, and OpenRouter charges more for it at some hours. A campaign made before it became the default keeps the model it was played on if none was picked: Qwen4 35B A3B, or Claude Haiku 5.5 in an older one (#1478).
- Default models for new campaigns, and a different model per campaign if you want one.
- A turn that fails before any text arrives is tried once more, then played with the campaign's backup provider if it has one (#530).
- Prompt caching for Anthropic models (directly or through OpenRouter): the part of the prompt that is the same every turn is marked for the provider to cache (#532).
- Prompts are trimmed to fit the model's context window when the app knows its size.
- Session cost from OpenRouter, or token counts from providers that don't report a price (Advanced).

**Your data**

- Everything stays on your device. There is no AzeRPG account or server.
- **Tools › Back up everything** saves every campaign, character and setting worth keeping in one file, and **Restore from backup** brings it back, on any platform. Keys are never in it (#560).
- Deleting a campaign, restoring a snapshot or replacing one by an import keeps a safety copy on this device for 7 days; **Safety copies** in the campaign list brings it back (#562).
- Export the story as Markdown, rename campaigns, and (Advanced) export or import single campaigns and restore earlier snapshots.

**Look and accessibility**

- A storybook look with two themes, Storybook and Candlelight, or follow the system.
- Adjustable story text size.
- Screen-reader support: each message says who is speaking, and a finished turn is announced once (#538).

## Developers

### Architecture

- `client/`: the Flutter app. `client/lib/engine` is the campaign engine in pure Dart, held to the cases in `fixtures/engine`; `client/lib/screens` has the screens; `client/lib/services` has storage, providers, streaming and diagnostics.
- The model proposes state changes as structured output; the engine checks them before applying them ([ADR-003](docs/decisions/ADR-003-llm-authority.md)). Protected engine, rules and safety text goes in the system message, and campaign context in the user message ([ADR-006](docs/decisions/ADR-006-layered-system-prompt.md)).
- A versioned local database upgrades existing campaigns on startup, tested against data saved by earlier builds (`fixtures/upgrade`). A database from a newer build is refused, not downgraded.
- `tools/check.ps1`: the quality gate and release builds. `tools/windows_installer.iss`: the Windows installer (Inno Setup 6). `tools/build_linux.sh`: the Linux build in WSL. `tools/fake_openrouter.py`: a failing fake OpenRouter for the [release recovery smoke](docs/operations/release-recovery-smoke.md).
- `docs/`: [decisions](docs/decisions/), [operations](docs/operations/), [product](docs/product/), [features](docs/features/) and [platform support](docs/platform-support.md).

The Python backend the engine was ported from was removed in #304; it is in the git history before that.

### Building and testing

```bash
cd client
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter run -d windows --dart-define=AZERPG_PROVIDER_MODE=direct   # or -d linux, or an Android device
```

Run `flutter pub get` before `dart format`: the format check depends on the SDK version in `pubspec.yaml`. The Windows and Linux folders are generated, not committed; see [Desktop builds](docs/platform-support.md#desktop-builds).

The provider mode is set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Turns come from | Default for |
|---|---|---|
| `offline` | Placeholder text from deterministic local generation; no network | Debug builds: `flutter run`, `flutter test` and the integration tests |
| `direct` | The campaign's provider, with the key saved on the **Providers** page, through the engine on the device | Release and profile builds |

Any other mode name is read as `offline`. An offline build says on the play screen that its turns are placeholder text. Other defines:

- `AZERPG_SX5_SOURCE_URL` and `AZERPG_SX5_SHA256`: download the SX-5 roleplay framework once, check its hash and cache it. Without them the short built-in framework is used.
- `AZERPG_OPENROUTER_BASE_URL`: point a build at another OpenRouter-compatible endpoint, such as the fake in `tools/`.
- `AZERPG_EXPLICIT_MODE` (default `true`): `false` leaves Explicit mode out, for a store build that cannot allow explicit content. `tools/check.ps1 -Play` sets it and makes the rest of the Google Play build.
- `AZERPG_REPORT_URL`: where reports of AI replies are sent ([tools/report_worker](tools/report_worker/README.md)). The default is the project's own worker; empty keeps them on the device.
- `AZERPG_UPDATE_CHANNEL`: the release tag prefix the update check follows. Empty, the default for `flutter build` and `flutter run`, turns the check off. `tools/check.ps1 -Release` passes `main-pre` unless `-UpdateChannel` says otherwise.

### Local checks

GitHub Actions checks the format, analysis and tests (as the normal and the Google Play build) of every pull request and every push to `main` (`.github/workflows/quality.yml`). The full gate and release builds run on a developer's computer with `tools/check.ps1` (PowerShell 7).

```powershell
pwsh tools/check.ps1            # quality gate: pub get, format, analyze, test
pwsh tools/check.ps1 -Release   # the gate, then the Windows, Android and Linux release builds
pwsh tools/check.ps1 -NoWait    # the gate, but fail at once if another gate is running
```

- **Quality gate.** Stops at the first failure and ends with a table of the steps. Run it before merging and say in the pull request what ran.
- **One gate at a time (#645).** Only one gate runs on a computer, across all clones and worktrees, because parallel runs slow the SQLite tests until they time out. A second gate prints "Waiting for another quality gate to finish" with the running gate's folder and start time, repeats it every minute, and starts when that one ends. `-NoWait` fails at once instead. `-Release` takes the same lock.
- **Release builds.** Built from a commit (`-Ref`, default `HEAD`) in a separate worktree, `C:\azerpg-build` (`-BuildRoot`), so your checkout and uncommitted changes are not touched. It builds Windows (zip and installer, with Inno Setup 6 if installed) and runs its integration tests; then the Android app bundle and APK, signed with the release key ([Android release](docs/operations/android-release.md)); then Linux in WSL (skipped with a warning if WSL can't start; `-RequireLinux` makes that a failure). Files go to `C:\azerpg-build\artifacts`, named with the commit's short hash. `-ProviderMode offline` builds an offline test build named with `-offline`.
- **Pre-push hook.** Run `git config core.hooksPath tools/git-hooks` once per clone, and `git push` runs the gate first. It is skipped when every pushed commit's tree already passed (the gate remembers its last 10). A pushed commit that is checked out runs the gate; any other pushed commit that hasn't passed fails the push, so check it out and run the gate. A pass is recorded only when the checkout has no uncommitted changes or untracked files (#592).

Release builds need the Windows prerequisites in [Desktop builds](docs/platform-support.md#desktop-builds), the Android SDK (Android Studio), and for Linux a WSL distro with its own Linux Flutter install (the Windows one, through `/mnt/c`, can't build Linux) and the packages in `tools/build_linux.sh`. For Ubuntu:

```bash
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev git curl unzip xz-utils
git clone --depth 1 --branch 3.50.2 https://github.com/flutter/flutter.git ~/flutter
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.profile
```

`tools/build_linux.sh` stops with a message naming anything missing.

### Diagnostics

- Logs are JSON lines with a level, a logger and, for a turn, its request ID. Keys, `Authorization` values, prompts, player input, generated text and game state are never logged.
- Each turn logs one `turn_stream` event with a failure category and attempt number. The device keeps the latest 100: **Tools › Turn events** (Advanced) lists and copies them. **Tools › Crash reports** does the same for crashes.
- The flag under a reply reports it to the developer (#656); **Tools › Reports** lists the reports. Nothing else is sent to the developer.
- A failed turn's message ends with `(Request <id>)`. Include it in a problem report: it finds the turn's log line.

More: [observability](docs/operations/observability.md) (events, fields, error codes), [release recovery smoke](docs/operations/release-recovery-smoke.md) (provider failures and recovery), [release and rollback](docs/operations/release-and-rollback.md) (problem reports and rolling back).

## Security

Players bring their own keys ([ADR-007](docs/decisions/ADR-007-user-owned-openrouter-keys.md), [ADR-014](docs/decisions/ADR-014-multiple-inference-providers.md)). Each key is kept in the platform's encrypted secure storage and sent only to its own provider. Keys never go into the database, logs, crash reports, exports or backups, and tests check that boundary. Never commit keys, private campaign data or unlicensed content, and never put a player's key in build configuration. See [SECURITY.md](SECURITY.md) for reporting a vulnerability.

## License

AzeRPG is free software under the GNU Affero General Public License v3.0 (AGPL-3.0); see [LICENSE](LICENSE). Copyright (C) 2026 the AzeRPG authors. Bundled fonts, rules data and the free-provider list keep their own licenses; see [CREDITS.md](CREDITS.md).

## Credits

[CREDITS.md](CREDITS.md) lists the bundled fonts, the SRD 5.2.1 rules content and the free-provider catalog with their licenses, and links to the art credits.

## Support

AzeRPG is free. If you enjoy it and want to give something, there is a [Ko-fi page](https://ko-fi.com/mhou7272), also linked from **Credits and licenses** in the app. A gift unlocks nothing.

## Roadmap

[docs/roadmap.md](docs/roadmap.md) has the milestones and the order of the remaining work. The pilot and MVP release gate (#252) and the rest of the storybook play screen (#339) are on hold. Work towards Google Play distribution (#251) has started.
