# Issue #935: a simpler provider gate

A new player reaches a saved, working story key in three clear steps, without reading a list of
75 providers. The gate offers three free picks, a Frontier group, an own-key form and a flyout
for everything else. Voice settings get their own category on the full screen.

Step 1 of 4 in #934. Research and the owner's decisions:
`docs/research/issue-934-ux-simplification.md`.

This plan was written from the code on `main` at `b35aab3`. Nothing was run for it.

## What the code does today

- **One page, two modes.** `ProvidersPage` (`client/lib/screens/providers_page.dart:40`) is the
  gate when `onContinue` is set (`:134`) and the full screen otherwise. The gate is pushed from
  `_openNewCampaign` when the story provider is not ready (`client/lib/main.dart:396-425`).
  Continue is enabled by `controller.storyProviderReady` (`providers_page.dart:569`).
- **Order on the right page** (`providers_page.dart:258-314`): Default models (full mode only),
  "Easy to start" (`recommendedProviderIds`, `:32`), paid, voice, custom, then the three tiers.
  The voice section shows on the gate too.
- **Every provider is a collapsed `ExpansionTile`** (`:425`). The key field is inside it, in
  `ProviderKeyControls` (`client/lib/screens/widgets/provider_key_controls.dart`).
- **The first playable key saved becomes the story provider** (`_chooseIfNoneReady`,
  `client/lib/services/providers_controller.dart:253`). `useForStories` saves the provider with
  **no model** (`:210`), which means "the provider's default".
- **Default model per provider** (`ModelRouter.defaultModelOf`,
  `client/lib/services/model_router.dart:514`):
  - OpenRouter: the constant `defaultModel = 'anthropic/claude-haiku-5.5'`
    (`client/lib/services/campaign_prompt_settings.dart:44`). **This is a paid model.**
  - Other catalog providers: the catalog's first model, sorted by ID. Today that is
    `gemini-3-flash-preview` for Google AI Studio and `glm-4.5-flash` for Z.AI.
- **Testing a key is a separate button.** The result is kept in memory only (`_test`,
  `providers_controller.dart:433`). OpenRouter's check calls its key endpoint
  (`KeyCheck.keyEndpoint`, `client/lib/services/inference_client.dart:347`).
- **Custom providers** need a name, a base URL and at least one model ID
  (`saveCustom`, `providers_controller.dart:494-564`). `fetchCustomModels` (`:595-650`) can list a
  server's models before the provider is saved.
- **Read-aloud settings** are an `AlertDialog` (`ReadAloudDialog`,
  `client/lib/screens/widgets/play/read_aloud.dart:108`). It needs only a `SpeechService` and a
  `ReadAloudSettingsStore`, and nothing from the play screen. It opens only from the play screen
  (`client/lib/screens/conversation_page.dart:1265-1279`). The default is already the device
  voice (`client/lib/services/settings/read_aloud_settings_store.dart:156-165`).
- **Limits.** A 429 is classed as "rate" or "quota" (`client/lib/services/rate_limits.dart:31`),
  and the message says which (`client/lib/services/user_messages.dart:45-72`). A campaign's
  backup provider is tried when one is set and ready
  (`client/lib/services/turns/direct_turn_provider.dart:1085-1182`). The error banner has only
  Retry and Dismiss (`client/lib/screens/widgets/play/play_banners.dart:263-295`).

## The problem this plan must fix first

**A free OpenRouter key cannot play today.** OpenRouter is the recommended pick, but its default
model is paid. A player who signs up, pastes a key and starts a story with no credit gets a
failed first turn. Decision 2 fixes this.

## Decisions (made without asking; change them in review)

1. **The three picks are data in code, not in the catalog.** A new file
   `client/lib/services/free_picks.dart` holds an ordered list: OpenRouter, Google AI Studio,
   Z.AI. Each entry has the provider ID, a one-line limit note, the three step texts, and an
   ordered list of story models to try. `recommendedProviderIds` is removed.
   `tools/providers/refresh_catalog.py` is unchanged: it sorts by ID and has no notion of
   "recommended".
2. **A free pick stores an explicit model when it becomes the story provider.**
   - Google AI Studio and Z.AI: the first model in the pick's list that the bundled catalog still
     has. If none is there, the catalog's first model (today's behavior).
   - OpenRouter: the app asks OpenRouter's key endpoint whether the key is on the free tier.
     - Free tier: the first `:free` model in the pick's list that OpenRouter's live model list
       still offers. If none is offered, the free model with the largest context in the live
       list. If the live list cannot be read, the first model in the pick's list.
     - Has credit: no model is stored, so the player gets Claude Haiku 5.5 as today.
     - Tier unknown (the request failed): treated as free tier. A free model works for everyone.
   - This applies only when the app chooses the story provider itself after a key is saved, or
     when the player taps **Use for stories** on a free pick. It never changes a model the player
     chose, and it never touches existing campaigns.
   - **To verify in Phase 1:** the key endpoint's free-tier field. I believe it is
     `data.is_free_tier`, but no code reads it today.
3. **The model lists come from real story turns (Phase 1).** Each candidate is played for a story
   turn, a D&D 5e turn with a check, and an Explicit mode turn. The results go in this plan and
   in `docs/platform-support.md`. Phase 1 needs a Google AI Studio key and a Z.AI key from the
   owner; the OpenRouter playtest key already exists. If a pick fails Explicit mode, its card says
   so in one line ("May decline explicit scenes"). It is not removed.
4. **A key is tested when it is saved.** Saving runs the existing test. A rejected key stays
   saved, shows "X rejected the key", and does not enable Continue. The **Test key** button stays
   for a later re-test. `storyProviderReady` gains the condition "not rejected".
5. **Layout, gate and full screen alike**, top to bottom on the right page:
   1. **Free to start**: three open cards. OpenRouter has a "Recommended" badge.
   2. **Frontier**: Anthropic, OpenAI, xAI. One collapsed group.
   3. **I have my own key**: the saved custom providers and the short form (Decision 7).
   4. **More providers**: one button that opens the flyout (Decision 6).

   The full screen adds **Default models** above these, and **Voice** below them (Decision 8).
   The gate shows neither.
6. **The flyout is the catalog list that exists today**, moved behind a button: the search box
   (new), the three filter chips, the tier headings and the collapsed tiles. Groq is in it. On a
   wide window it opens as a side sheet, and on a phone as a full-height sheet. A provider with a
   saved key is also listed on the main page under **Free to start**, below the three picks, so a
   key the player already has is never hidden.
7. **The own-key form asks for an address and a key.** On **Connect**, the app lists the
   server's models with `fetchCustomModels`, uses the first as the default, names the provider
   after the host, and saves it with `saveCustom`.
   - "Needs a key" is no longer a switch: an empty key means none is needed.
   - If the server lists no models, the form shows the model field and asks for one ID.
   - **More options** opens today's full dialog (name, model list, model picker). Edit on a saved
     provider opens it too.
   - On Android, when the address is this device, the existing note stays ("On a phone, localhost
     is the phone itself"). The `http` warning stays.
8. **Voice is a collapsed section on the full screen.** The body of `ReadAloudDialog` moves into
   a new `ReadAloudPanel` widget. The dialog becomes a thin wrapper around the panel, so the play
   screen's **Read-aloud settings** shortcut keeps working. The Voice section shows the panel and,
   under it, the ElevenLabs key card. The section is hidden where read aloud is not supported
   (`speechPlatformSupported`). Inside the section, "Add your X key on the Providers page" becomes
   "Add your X key below".
9. **One line of text on the gate.** "A key is a password a provider gives you for its AI. Keys
   stay on this device, and each key is sent only to its own provider." The other paragraphs, the
   catalog date and the attribution move into the flyout and behind a **Learn more** link. The
   attribution must stay reachable: the catalog's licence is CC BY 4.0.
10. **The error banner gets a third button on a limit.** When the latest turn failed with a
    rate or quota limit, the banner shows **Choose another provider** beside Retry and Dismiss.
    It opens the campaign's Model dialog. The message text is unchanged: it already tells "wait a
    minute" from "used up for now".
11. **The screen keeps the name "Providers"** in this issue. Step 4 (#938) adds a Settings screen
    and can rename it then.
12. **Widget keys are kept where the widget survives**, so tests change as little as they can:
    `provider-<id>`, `provider-key-<id>`, `provider-save-<id>`, `provider-test-<id>`,
    `provider-status-<id>`, `provider-use-<id>`, `providers-continue`, the filter chips, and the
    `custom-*` keys in the full dialog. `providers-easy` becomes `providers-free-picks`.

## What we are not doing

- Starter quests and the launch-time mode page (#936), what's new (#937), menu merges (#938).
- A keyless trial. The key stays.
- A model picker on the gate. Default models on the full screen is unchanged.
- Changing the catalog format or the refresh script.
- Changing Kokoro, the speech server form or the cloud voice confirmations, beyond moving them
  into the panel.
- An automatic retry after a limit, or an automatic switch to another provider when no backup
  is set.

## Phase 1: choose and record the default models (no UI)

1. Verify the OpenRouter key endpoint's free-tier field with the playtest key. Record the
   response shape (never the key) in this plan.
2. For each pick, play each candidate model for three turns through `DirectTurnProvider`: a
   story turn, a D&D 5e turn that needs a check, and an Explicit mode turn. Use a short fixed
   campaign so the runs compare. Keys come from environment variables and are never printed.
3. Record, for each model: did the turn parse, was the narration in the third person, did
   Explicit mode get a refusal, and the time to the first word.
4. Write the ordered model list for each pick into this plan.

**Done when:** each pick has at least one model that passed the story turn and the D&D turn, and
the Explicit mode result is recorded for all three.

**Blocked without:** a Google AI Studio key and a Z.AI key.

## Phase 2: the picks, the free default and test-on-save (logic)

1. `client/lib/services/free_picks.dart`: `FreePick` (id, limit note, steps, models) and
   `freePicks`.
2. `ProvidersController`:
   - `saveKeyFor` runs the test after a successful save (Decision 4).
   - `storyProviderReady` is false when the story provider's key was rejected.
   - `useForStories` takes an optional model. `_chooseIfNoneReady` and the free picks' **Use for
     stories** pass the model from Decision 2.
   - A new `Future<bool?> openRouterFreeTier()` reads the key endpoint. Null means unknown.
3. `ModelRouter.defaultModelOf` is unchanged.

**Errors:** the tier request failing is "unknown", never an error the player sees. A live model
list that cannot be read falls back to the pick's first model.

**Tests** (`client/test/providers_page_test.dart`, `provider_keys_test.dart`, and a new
`free_picks_test.dart`):
- A free-tier OpenRouter key stores a `:free` model; a key with credit stores none.
- A listed model that OpenRouter no longer offers is skipped.
- An unreadable tier or model list still stores a free model.
- Google AI Studio and Z.AI store the pick's first model that the catalog has.
- A rejected key does not enable Continue, and stays saved.
- A player-chosen model is never replaced.

## Phase 3: the gate layout

1. `client/lib/screens/widgets/free_pick_card.dart`: an open card with the name, the limit note,
   the "Recommended" badge, three numbered steps (Get a key, Paste it, Save), the key field and
   the status. It reuses `ProviderKeyControls`.
2. `providers_page.dart`: the order in Decision 5, the one line of text and **Learn more**
   (Decision 9). Voice is removed from the gate.
3. `client/lib/screens/widgets/frontier_section.dart`: wraps `PaidProvidersSection` in one
   collapsed group headed "Frontier".
4. `client/lib/screens/widgets/more_providers_flyout.dart`: the search box, the chips, the tiers
   and `_CatalogSource` (Decision 6). `_ProviderTile` moves here unchanged.

**States to cover:** the catalog failed to load (the three picks still need it: show the error
and the own-key form); a pick missing from the catalog (skip it); a narrow phone (cards stack, no
sideways scroll); a screen reader (the steps read in order, the badge is announced).

**Tests:** update `providers_page_test.dart`, `key_before_campaign_test.dart` and
`main_menu_test.dart` for the new order and the open cards (the `_expand` helper is no longer
needed for the picks). New tests: the three picks in order with OpenRouter first and badged;
Frontier collapsed; the flyout's search and chips; a provider with a saved key shown on the main
page; the attribution reachable.

## Phase 4: the own-key form

1. `client/lib/screens/widgets/own_key_form.dart` (Decision 7), using `fetchCustomModels`,
   `CustomProvider.newId` and `saveCustom`.
2. `CustomProvidersSection` shows the form above the saved providers. **More options** and Edit
   open `CustomProviderDialog`.

**Errors:** a bad address (the existing `CustomProviderUrl.check` text); the server not reached;
no models listed (ask for one ID); a rejected key.

**Tests** (`client/test/custom_providers_page_test.dart`): address and key only saves a working
provider; an empty key saves a provider that needs none; no models asks for an ID; the Android
note for this device; the `http` warning; **More options** opens the full dialog.

## Phase 5: the Voice section

1. `read_aloud.dart`: extract `ReadAloudPanel` from `ReadAloudDialog`. The dialog keeps its
   title, its Close button and the unsaved-edits prompt.
2. `ProvidersPage` takes optional `speech` and `readAloud`. `_ProvidersRoute`
   (`main.dart:941-981`) passes `services.speech` and `services.readAloud`.
3. `client/lib/screens/widgets/voice_section.dart`: a collapsed "Voice" group with the panel and
   the ElevenLabs key card. `VoiceProvidersSection` is removed from the page's main list.

**Errors:** no speech service (hide the section); leaving the page with unsaved speech-server
edits (the same prompt the dialog gives).

**Tests:** the section is hidden on the gate and where speech is unsupported; a change in the
section is read back by the play screen's dialog; the existing read-aloud dialog tests still pass
against the wrapper.

## Phase 6: the limit banner, and the docs

1. `TurnErrorBanner` shows **Choose another provider** when the controller's latest error is a
   limit (Decision 10). `ConversationController` exposes that as a getter.
2. Docs: `docs/product/user-journeys.md` (the first-run steps), `docs/platform-support.md` (the
   picks, their models and the Phase 1 results), and a new ADR for Decisions 1 and 2.

**Tests** (`client/test` play banner tests): the button shows for rate and quota errors, not for
others; it opens the Model dialog.

## Order and pull requests

One pull request per phase, in order. Phase 1 changes only docs. Phases 4, 5 and 6 do not depend
on each other and can go in any order after Phase 3.

## Checks for every phase

- `pwsh tools/check.ps1` passes (format, analyze, tests). GitHub Actions is off.

## Checks by hand, before #935 closes

- [ ] Fresh install on a phone, free OpenRouter key with no credit: three steps, Continue, and
      the first turn plays.
- [ ] The same with a Google AI Studio key, and with a Z.AI key.
- [ ] An OpenRouter key with credit still plays on Claude Haiku 5.5.
- [ ] A wrong key shows "rejected" at once and Continue stays off.
- [ ] Own key: an Ollama address on Windows with no key; a hosted address with a key.
- [ ] Voice: change the voice on the Providers screen, open a campaign, and hear it.
- [ ] Use up a free allowance (or fake a 429): the banner offers **Choose another provider**.
- [ ] Count taps and typed inputs from install to the first reply, and record it in #934.

## Risks

- **OpenRouter's free list rotates.** Decision 2 picks from the live list when a key is saved,
  but a model can end later. The player then sees a provider error and the Model dialog. A later
  issue could re-pick at that point.
- **50 requests a day** on OpenRouter's free tier is about one session. The card says so, and
  Decision 10 gives a way out.
- **Test-on-save needs the network.** Saving offline leaves the key "not tested", which still
  enables Continue, as today.
- **Test churn.** Four test files find tiles by tapping to expand them. Phase 3 is the large one.
