# UX simplification: audit and decisions (#934)

Date: 2026-12-17. This is a research note. It records what the interface is today, and what the
owner decided to change. The four step issues (#935 to #938) each need their own plan.

**Goal:** AzeRPG should be clearly easier to use than SillyTavern, not the same difficulty.

**How the audit was made:** by reading the UI code in `client/lib` on `main` at `9b1d1e4`. The app
was not run for it, so layout claims at specific widths are inferred. File and line references are
to that commit and will drift.

## Result

Simple mode is already easier than SillyTavern during play: three top-level controls (Recap,
Characters, More). The app loses that lead in three places:

1. **Before the first turn.** Four screens and about seven actions come before the creation form,
   and the player must get an API key from an outside website.
2. **No starter content.** Simple mode cannot start without a character card file from somewhere
   else. There are no sample characters, and Simple mode cannot create one.
3. **Advanced mode.** The play toolbar has 17 icon-only actions, and each row of the resume list
   has up to 9 unlabelled icons.

There is no tutorial, first-run flag, coach mark or "what's new" after an update.

## Decisions (owner, 2026-12-17)

The work is four steps, in this order.

### Step 1: provider gate (#935)

The API key stays. Inference is expensive, so the app offers pre-wired free options first.

The gate, top to bottom:

1. **Three free picks**, each an open card with numbered steps ("1. Get a key", "2. Paste it",
   "3. Save") and the key field visible:
   - **OpenRouter**, marked "Recommended" and listed first. Its card states the limit plainly: 50
     requests a day on free models, 1,000 a day after $10 of credit.
   - **Google AI Studio.**
   - **Z.AI (GLM).**
2. **Frontier**: Anthropic, OpenAI and xAI, as their own group. Proposed: collapsed, above the
   own-key form (not yet confirmed by the owner).
3. **I have my own key**: an OpenAI-compatible address and key. This is today's custom provider
   dialog with a simpler form.
4. **More providers**: a flyout with the rest of the catalog, the filter chips and a search box.

Also decided:

- **No model picker on the gate.** Each of the three free picks gets a default model that we have
  tested with a story turn. OpenRouter's free list rotates, so its default needs a fallback rule.
- **Groq leaves the top three.** Its free tier allows 8K tokens a minute on most chat models, and a
  story turn sends the campaign context each time. It stays in the flyout.
- **Voice gets its own collapsed category** on the full providers screen (not on the first-run
  gate). It holds the voice keys and the global read-aloud settings. The device voice is the
  default on first start. The play screen keeps a shortcut that opens the same settings.

Open for the plan:

- **Explicit mode test.** Gemini and GLM may refuse or soften explicit content. Test all three free
  picks with Explicit mode before the app recommends them.
- **Allowance used up mid-story.** This will be the most common failure for free players. The
  message should say the day's free allowance is used up and offer a switch to another saved
  provider. What the app shows today was not checked.
- **Local servers.** `127.0.0.1` works on Windows but not from a phone. The own-key form should
  say so in plain words.
- **Wording.** One line on the gate ("A key is a password a provider gives you for its AI") with
  the rest behind "Learn more". Suggested: test the key automatically when it is saved.
- **Screen name.** With voice settings on it, "Providers" may no longer fit.

Catalog figures are from `client/assets/providers/free-providers.json`, verified 2026-12-10:

| Provider | Free allowance | Notes |
|---|---|---|
| OpenRouter | 20 requests/minute, 50/day on `:free` models (1,000/day after a $10 top-up) | Free model list rotates |
| Google AI Studio | Flash-family Gemini models; limits vary by model | Google shows limits only inside AI Studio; up to 1M context |
| Z.AI (GLM) | About 1,000 requests/day on the free Flash models | 128K context; figures approximate |
| Groq | 30 requests/minute, 8K tokens/minute, 200K tokens/day | Too tight for long story prompts |

### Step 2: starter quests and first install (#936)

- On first install, after the key is saved, the player sees a starter-quest screen: **a D&D
  adventure**, **a relationship story**, or **Skip**.
- Each quest ships with a fixed hero and one NPC, written by us. There is no renaming.
- The relationship story starts at "Strangers".
- A starter quest carries on as a normal campaign.
- **Skip** goes to the home screen, where the player creates their own campaign in Simple or
  Advanced. Simple and Advanced stay as two modes.

Proposed, not yet confirmed:

- The starter-quest screen replaces the launch-time "How do you want to play?" mode page, and the
  app defaults to Simple.
- The relationship story uses "Story (no dice)", with romance allowed and Explicit mode off.
- The screen shows once. A "Starter quests" entry stays on the home screen or in Settings.
- The bundled quests and characters get a line in `CREDITS.md`, like the other assets.

### Step 3: what's new and first-use guidance (#937)

- **What's new** is hand-written for each release.
- Proposed form: a card on the home screen after an update, three to five lines, from a bundled
  file. It is not shown on first install. Settings keeps the last few releases.
- **"New" dots** on a moved or added menu item, cleared when the item is opened once.
- **Coach marks**: four on the play screen (composer, Recap, Characters, More), shown once, with
  Skip. They must work on touch, where hover tooltips do not exist.
- Ship this with, or before, the first menu merge, so it can explain what moved.

### Step 4: menu merges (#938)

In this order:

1. **Map and Places** become one entry. Each page already has a Map/Places switch.
2. **A Settings screen** replaces the settings items in the Tools menu.
3. **Resume rows**: tapping the row plays; the other actions go into an overflow menu.
4. **Per-campaign settings sheet**: Play style, House rules, Content limits, Model, NPC actions
   and New places.
5. **Characters hub**: Characters, Campaign NPCs and NPC state.
6. **Story page**: Recap, Journal and Campaign outline.
7. **Diagnostics**: Last prompt, Turn events, the status line and the cost bar, Advanced only.

Merges 5 and 6 are the largest. Widget tests find controls by key and label, so each merge will
break tests; size each piece of work with that in mind.

### How to measure "easier"

Count taps and typed inputs from install to the first story reply, before and after. Today it is
about 12 taps and one pasted key. A first-time tester on a phone is worth more than this audit.

## Audit: first run and app settings

**Launch to the creation form**

1. Mode page, "How do you want to play?" with Simple / Advanced
   (`screens/startup_mode_page.dart:64`). Simple is preselected. "Use this mode by default" is
   unticked, so the page returns at every launch.
2. Home: "New campaign" (`main.dart:693-711`).
3. "Connect a provider", a forced gate when no story key is saved (`main.dart:404-421`,
   `screens/providers_page.dart:135`). The first saved key becomes "Used for stories"
   (`services/providers_controller.dart:250-256`). No model choice is required.
4. Kind page, also headed "How do you want to play?", with "Play a character" / "Direct a story"
   (`screens/game_master_creation_page.dart:75`).

**The gate today**

- 75 catalog providers, plus paid, voice and custom sections. Paid, voice and custom come before
  the free tiers (`providers_page.dart:282-295`).
- The three recommended providers are a constant: `recommendedProviderIds =
  ['google-ai-studio', 'groq', 'openrouter']` (`providers_page.dart:31`).
- The key field is inside a collapsed card (`providers_page.dart:425`), after four or five
  paragraphs of text (`providers_page.dart:186-224`).

**Home and Tools**

- Home buttons: "New campaign", "Continue" ("Resume campaign" in Advanced), and "Campaign settings"
  in Advanced.
- The "Tools" dropdown (`main.dart:830-937`) has up to 12 items that mix destinations, one-shot
  actions and settings: Providers, Characters, Back up everything, Restore from backup, Check for
  updates, Crash reports, Turn events, Credits and licenses, Theme, Start-up mode, "Check for
  updates automatically", "Advanced features". There is no Settings screen.

**Overlaps**

- Mode is set in three places: the start-up page, the "Advanced features" checkbox and the
  "Start-up mode" submenu.
- Model settings are in three places: Providers > Default models, the Campaign settings page
  (backup, fallback, temperature, tokens), and the play screen's Model dialog. A play banner asks
  when they differ (`screens/widgets/play/play_banners.dart:356`).
- The story provider is set two ways on one page: "Use for stories" on a card, and the "Story
  turns: provider" dropdown.
- Voice keys are on Providers, and voice settings are in the play screen's read-aloud dialog.
- Safety copies, Restore snapshot and Restore from backup are three recovery ideas with similar
  names.

**Guidance today**

- No tutorial, first-run flag or per-version "seen" flag anywhere in `client/lib`.
- The update banner and dialog show release notes before an update
  (`screens/widgets/update_banner.dart:48-82`, `screens/widgets/update_dialog.dart:262-312`).
  Nothing is shown after one installs.
- Tooltips are on icon buttons only.

## Audit: new campaign to first turn

- **Simple, play a character** (`screens/campaign_creation_page.dart:1410-1514`): import a
  character card (required), optional NPC cards, a relationship choice once an NPC exists, an
  opening-greeting choice when the cards offer two or more. Minimum: 5 taps and one file pick,
  with no typing. A card file or a saved character is mandatory
  (`screens/character_setup_page.dart:159`).
- **Advanced, play a character** (`campaign_creation_page.dart:1517-1686`): about 10 inputs always
  visible, and 22 to 25 controls with the expanders open. Only the title is required. Play style
  defaults to D&D 5e (`:286`), which brings 13 numeric fields into the character editor.
- **Direct a story** (`screens/game_master_creation_page.dart:428-614`): needs at least 2 NPCs.
- **Quick start:** no templates, presets or sample content. "Fill in the rest" is Advanced only and
  is disabled, with no stated reason, until a character is chosen
  (`campaign_creation_page.dart:561-565`).
- **Interruptions:** importing a card with a lorebook opens a lorebook review, in both modes,
  sometimes followed by a characters review (`character_setup_page.dart:399,489-496,616`). It
  closes in one tap, but uses Place / Lore / keywords vocabulary.
- **Character library** (Tools > Characters): search, favorites, export, delete. It cannot create
  or import a character (`screens/character_library_page.dart:223-392`).
- **Resume list** (`screens/resume_campaign_page.dart:530-790`): each row has 6 icon-only buttons,
  9 in Advanced. The app bar adds Select, Import, Export all, Safety copies and Refresh.

## Audit: the play screen

- **Advanced toolbar, 17 actions** (`screens/conversation_page.dart:1331-1350`): Campaign outline,
  NPC state, Campaign NPCs, Play style, House rules, Content limits, Model, NPC actions, Last
  prompt, Recap, Characters, Journal, Places, Map, Reload campaign, Export story, Read-aloud
  settings. All are icons with tooltips.
- **Simple mode** (`conversation_page.dart:1318-1329`): Recap, Characters, and More with Campaign
  NPCs, Reload campaign, Export story and Read-aloud settings.
- **Per message:** a read-aloud icon under every narration; "Regenerate" and "Undo" under the
  latest (`screens/widgets/play/message_list.dart:543-579`).
- **People are on four surfaces:** Characters (read-only sheets), Campaign NPCs (roster of the
  other NPCs), NPC state (the primary NPC's goals, memories and relationship scores), and the
  character editor.
- **Places:** Map and Places are separate toolbar entries, and each page has a Map/Places switch
  (`screens/widgets/places_view_switch.dart:66`).
- **Story history:** Recap (one summary), Journal (per-turn timeline), Campaign outline (the
  planned plot).
- **Per-campaign settings** are spread over five toolbar dialogs (Play style, Content limits,
  House rules, Model, NPC actions) and two pages (New places on Places, relationship on NPC
  state). The Director mode switch repeats on four pages and is never introduced.
- **Read aloud** (`screens/widgets/play/read_aloud.dart:653`): one dialog with a "Voice provider"
  dropdown (Device, Kokoro, cloud providers, Speech server), voice, speed and "Read new replies
  aloud". It is app-wide but opens only from the play screen.
- **Look-alike icons:** Recap and Send use the same quill glyph. Reload campaign and Regenerate
  both use the refresh icon.

## Wording to fix along the way

"Generate with LLM", "tokens", "Base URL", "Model IDs, one per line", "Attach character",
"Diagnostics", "Preserved data", "Director mode" (unexplained), and "Primary NPC" in one place
against "Main NPC" in another.
