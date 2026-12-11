# Choose a provider and model per campaign and task (#446) Plan

Fifth child of epic #449 (play with free inference providers). Builds on #442 (ADR-014,
`InferenceClient`), #443 (bundled catalog), #444 (per-provider keys, `AppServices.clientFor` /
`clientForCatalog`) and #445 (Providers page). Records ADR-014 decision 8.

## Research

- A campaign's model choice lives in its row's `prompt_settings.model_settings`
  (`model`, `temperature`, `max_output_tokens`), a JSON payload in the `campaigns` table, not a
  column. The default campaign settings use the same shape under
  `default_campaign_prompt_settings_v2`; new campaigns copy them.
- The engine's `ModelSettings` schema forbids extra fields, but `enginePromptSettings` already
  rebuilds `model_settings` from the three known fields, so the engine never sees new ones.
- Model callers before this change: `DirectTurnProvider` (turns, checks, generated opening),
  `OutlineService` (outline, the campaign's model), `StoryMapBuilder` (story map, the campaign's
  model), `OpenRouterCharacterGenerator` and `OpenRouterCardRepairer` (the client's default
  model, `openai/gpt-4o-mini`, whatever the campaign chose). The campaign cast page reuses the
  app-wide generator and repairer. Recaps are written on the device, with no model.
- Exports carry campaign rows and the default settings as stored JSON.
- Simple mode (#440) hides the Model button and the Providers page; it plays whatever the
  campaign stores.

## Decisions

1. **Stored shape.** `CampaignModelSettings` gains `provider` (the story turns' provider) and
   `tasks` (`outline`, `characters`: each `{provider, model}`). `ModelTask` is `turns`, `outline`,
   `characters`; `ModelChoice` is a provider and a model (null model = the provider's default:
   OpenRouter's `openai/gpt-4o-mini`, another provider's first free catalog model).
2. **Old data.** A missing `provider` means OpenRouter, permanently. OpenRouter choices are
   still written **without** `provider`, and `tasks` is left out when empty, so an OpenRouter
   campaign's JSON is byte-for-byte what it was. A provider ID that is not a valid ID reads as
   OpenRouter; a damaged task entry is dropped; a task model over 200 characters reads as the
   default (the engine's limit).
3. **No schema migration.** The choice is inside a JSON payload, as `play_style` and
   `content_limits` are, and those were added without a migration. Reading a missing provider as
   OpenRouter is the migration; rewriting every row would only add risk. The upgrade fixture
   tests (schema v2-v5 databases, format 1-4 exports) now check that each campaign's choice
   reads as OpenRouter and every task resolves to the OpenRouter client without loading the
   catalog.
4. **Export format unchanged (still 5).** The fields are optional and older apps ignore them
   (they would play such a campaign on OpenRouter, where another provider's model ID may not
   exist). Bumping the version would make older apps refuse every newer export, OpenRouter-only
   ones included.
5. **Routing.** New `ModelRouter` (`lib/services/model_router.dart`) implements `TaskModels`:
   `forCampaign(id, task)` / `forDefaults(task)` give a `TaskModel` (client, task model, provider
   default model). OpenRouter uses `AppServices.clientFor(InferenceProvider.openRouter)` (the
   shared `openRouterClient`); every other provider `AppServices.clientForCatalog`. Services take
   an optional `models:`; without it `SingleClientModels(openRouter)` reproduces the old
   behaviour, so the ~40 test files that pass one client are unchanged. The `openRouter:`
   parameters were kept for that reason (renaming them would touch every one of those files);
   `models:` is the parameter the app uses.
6. **Which choice each task uses.**
   - Story turns, checks, generated opening and story map: the campaign's own choice, model read
     by the engine as before.
   - Outline: `tasks.outline`, else the campaign's choice (as before).
   - Character cards (generation and card repair): `tasks.characters`, else the campaign's
     provider with **that provider's default model**, which is exactly what they did before
     (OpenRouter's default, not the campaign's model). Before a campaign exists (creation,
     character setup) the default campaign settings' choice is used; in a campaign's NPC page,
     the campaign's (`CampaignCastService.generatorFor` / `repairerFor`).
7. **Picker.** `ProviderModelField` (`screens/widgets/provider_model_picker.dart`): a provider
   dropdown listing providers with a key (OpenRouter first, then by name, via
   `providersWithKeys`, no key read), plus the chosen one marked "(no key saved)" with a warning.
   OpenRouter keeps its priced list (`ModelPickerField`); another provider shows the catalog's
   free models plus its live `/models` list when it has one and a key, with "Free / Not in the
   free list", context length and "Reads images". A live list that fails still offers the
   catalog's models. Changing the provider clears the model. Campaign settings and the play
   screen's Model dialog show three pickers: Story turns, Outline ("Same as story turns") and
   Character cards ("Story turns' provider, default model"). Without a router (offline builds,
   older tests) the fields are exactly as before.
8. **No key.** The play screen checks the campaign's provider before any turn: OpenRouter keeps
   its banner and wording; another provider gets "This campaign plays through X, and no X key is
   saved..." with **Providers** and **Choose another provider** (the Model dialog), and Send is
   disabled. A failed turn rechecks. In the services, an unknown provider or a missing setup
   value (Cloudflare's account ID) throws before anything is sent; a missing key fails at the
   client's key read, also before anything is sent, so nothing is saved and no turn is half done.
9. **Cost.** A non-OpenRouter campaign's usage line reads "Session usage: no requests yet" and then
   tokens only (#442's `SessionCost`), never `$0.00`.
10. **Superseded by #449** (ADR-014 decision 11): simple mode has the Providers page and its
    "Use for stories" choice, and the key step is the Providers page whenever the provider used
    for stories cannot play. Originally: **Simple mode stays OpenRouter-only in its UI.** No provider picker, no Providers page in its
    Tools menu: simple mode stays simple. It plays whatever the campaign stores; a fresh install,
    and anything created in simple mode with default settings, is OpenRouter, so nothing changes
    there. If advanced mode set another provider and its key is missing, the same banner appears
    (its buttons work in simple mode too). The #434 key step before the first campaign runs only
    when the default settings use OpenRouter; with another default provider the play screen's
    banner covers a missing key.
11. **Providers page note** (#445) now says where to choose a provider per campaign and task,
    and that older campaigns keep using OpenRouter.
12. **Backup provider (#448).** Not built. `CampaignModelSettings.tasks` and `ModelRouter.resolve`
    are where a `backup` choice and its fallback would go.
13. **Logs.** `campaign_model_changed` adds `provider` and `previous_provider` (IDs only).

## Changes

- New: `lib/services/model_router.dart`, `lib/screens/widgets/provider_model_picker.dart`,
  `test/provider_model_choice_test.dart`, `test/provider_model_picker_test.dart`,
  `test/support/model_router.dart`.
- `campaign_prompt_settings.dart` (shape), `campaign_model_settings_service.dart` (keeps
  provider/tasks), `inference_client.dart` (`generate(model:)`, `unknownProvider`,
  `setupMissing` codes), `direct_turn_provider.dart`, `turn_stream_client.dart`,
  `outline_service.dart`, `story_map_builder.dart`, `character_generator.dart`,
  `card_repair.dart`, `campaign_cast_service.dart`, `app_services.dart` (`modelRouter`,
  `directModels`, wiring).
- UI: `campaign_settings_form.dart`, `campaign_model_fields.dart`, `campaign_model_dialog.dart`,
  `campaign_settings_page.dart`, `conversation_page.dart`, `resume_campaign_page.dart`,
  `campaign_cast_page.dart`, `providers_page.dart`, `main.dart`.
- Tests: `upgrade_fixtures_test.dart` (old databases and exports read as OpenRouter),
  `support/fakes.dart` (`generate(model:)`).
- Docs: ADR-014 decision 8, `llm-orchestration.md`, `portable-bundle.md`.

## Tests

- Stored shape: pre-#446 JSON reads as OpenRouter and writes back unchanged; provider and tasks
  round-trip; damaged values; the engine never sees them; the settings service keeps them.
- Router: each task's fallback, campaign and default settings, unknown provider and missing
  Cloudflare account ID fail with nothing sent, provider list (keys only, OpenRouter first),
  catalog + live models, live-list failure.
- App wiring (real `AppServices`, bundled catalog, fake HTTP): a campaign plays a turn on Groq
  (Groq key, Groq URL, no OpenRouter fields) and writes its outline with OpenRouter (OpenRouter
  key and model); a pre-#446 campaign plays on OpenRouter unchanged; a provider with no key fails
  turn and outline before any request and saves nothing; an unknown provider likewise; character
  generation uses the default settings' character choice, NPC cards the campaign's.
- Export/import carries provider and tasks; an export without a provider imports as OpenRouter.
- Upgrade fixtures: every database and export fixture reads as OpenRouter.
- Widgets: Campaign settings choose Groq for turns (models, context, vision) and OpenRouter for
  the outline, and save; switching back clears the model and stores the old shape. Play screen:
  no-key banner before play, Choose another provider fixes it, Providers page fixes it,
  tokens-only usage line; simple mode keeps the OpenRouter banner and plays with a key.
- Missed taps are fatal (every tap is made visible first). Stores are in memory; no real secure
  storage or `%APPDATA%`.

## Deferred

- #447 custom providers; #448 rate-limit messages and a backup provider (see decision 12).
- Vision for OpenRouter's priced list (its `/models` item is not parsed for image input yet).
- A per-turn record of the provider (turns record the model only, as before).
- Replacing the OpenRouter settings page with OpenRouter's entry on the Providers page.

## Manual test

1. Advanced features on. Tools > Providers: save a Groq key. Campaign settings: Story turns:
   provider = Groq, choose a model (context length shown); Outline: OpenRouter. Save.
2. New campaign; open the outline and generate it (OpenRouter); play a turn (Groq). The usage
   line shows tokens, not dollars.
3. Remove the Groq key on the Providers page; reopen the campaign: the banner names Groq and Send
   is disabled. Choose another provider > OpenRouter > Save: the banner goes, play works.
4. Open a campaign made before this build: it plays on OpenRouter as before. Export it and an
   upgraded one; import both: their choices are kept.
5. Advanced features off (simple mode): no provider picker; an OpenRouter campaign plays as
   before.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root.
