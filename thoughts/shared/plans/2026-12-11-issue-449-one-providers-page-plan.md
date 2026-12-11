# One Providers page for keys, in simple and advanced mode (#449) Plan

Follow-up on epic #449 (play with free inference providers), after #445 (Providers page), #446
(provider per campaign and task), #447 (custom providers) and #448 (rate limits, backup).
Records ADR-014 decision 11. Reverses #445 decisions 1-3 and #446 decision 10.

## Why

The user tested the build and could not find where to put keys for providers other than
OpenRouter: the Providers page was only under Tools with Advanced features on, while simple
mode, the key step before the first campaign and the play screen still showed a separate
"OpenRouter settings" page. Their decision: "That's not very effective to have two interfaces.
Just providers available to both simple and advanced. No need to have two interfaces."

## Decisions

1. **One page.** The Providers page (`/providers`) is the only place for providers and keys.
   Tools lists **Providers** in both modes; with Advanced features on the home's fourth button,
   formerly **OpenRouter settings**, is **Providers** too (the layout keeps its four buttons).
2. **The OpenRouter settings page is removed**, with `OpenRouterConnectionController` and the
   `/settings` route. Nothing outside the app linked to it; the only callers (the play screen's
   banner, tests' stand-in routes) now use `/providers`, so no alias is kept. What it offered
   moved to OpenRouter's card: save / replace (same `openrouter_api_key` storage name, so an old
   key shows "Key saved"), test with its messages ("OpenRouter accepted the key", "OpenRouter
   rejected the key", "Unable to reach OpenRouter"), remove, and **Get a key**, which opens
   `openrouter.ai/keys` (the catalog's `key_url` is the home page). The web storage note is on
   the Providers page already. The OpenRouter page had no default-model or connection info.
3. **"Use for stories".** Each card has **Use for stories**, enabled when the provider can play:
   a key saved (and setup values, such as Cloudflare's account ID), or a custom provider that
   needs no key, with at least one model. It saves the provider into the default campaign
   settings (`DefaultPromptSettingsStore`) with a null model, which is the provider's default
   (OpenRouter's `openai/gpt-4o-mini`; another provider's first catalog model, as #446 resolves
   it), and keeps tone, rules, temperature, output tokens, task choices and backup. One provider
   at a time; the chosen card shows a "Used for stories" badge and "New campaigns tell their
   story with X." New campaigns copy the defaults when created; existing campaigns keep their
   stored provider. With no choice saved it is OpenRouter (missing `provider` = OpenRouter), so
   nothing changes for an existing install.
4. **The first key chooses.** When the provider used for stories cannot play and a key is saved
   for one that can (or a custom provider is saved), that provider becomes the one used, with a
   message saying so. A player with no OpenRouter key who saves a Groq key can play at once; a
   player with an OpenRouter key keeps OpenRouter until they tap Use for stories.
5. **Simple mode stays simple:** no per-campaign picker; just the page and the one choice. In
   advanced mode the #446 pickers (Campaign settings, the play screen's Model button) still
   exist and start from the same defaults, so Use for stories and Campaign settings' Story
   turns provider are the same setting.
6. **Key step (#434).** New campaign in `direct` mode checks the provider used for stories with
   `ModelRouter.readiness` (key saved, known provider). When it is not ready, the Providers page
   opens as "Connect a provider": "AzeRPG tells your story with an AI model from a provider.
   Pick a free provider, get a key from its site, paste it here.", and **Continue**, enabled
   once the provider used for stories can play ("Your story will use X."; otherwise "Save a key
   for a provider below to continue."). Continue replaces the step with creation, so Back from
   creation goes home. Offline builds skip it and read no key. With unreadable defaults the
   check uses OpenRouter, as a new campaign would.
7. **Where keys go.** The page's top line: "Save a key for any provider below. Stories use the
   provider marked 'Used for stories'.", then one plain sentence on what a key is. The right
   page starts with "Easy to start (free, no card)": Google AI Studio, Groq and OpenRouter, in
   that order, when the catalog has them and the filters show them; they leave their tier
   lists, so no card appears twice. With Advanced features on, a note says where a campaign's
   own provider is chosen.
8. **Wording.** Every "OpenRouter settings" in the UI is gone: the play screen's OpenRouter
   banner ("This campaign plays through OpenRouter, and no OpenRouter key is saved... save one
   on the Providers page", button **Providers**), the model picker's hint, and the rejected-key
   error ("X rejected the key. Check it on the Providers page.").

## Changes

- `lib/services/providers_controller.dart`: `defaults:`, `storyProvider`, `isStoryProvider`,
  `canPlay`, `storyProviderReady`, `useForStories`, first-key choice.
- `lib/screens/providers_page.dart`: key-step mode (`onContinue`), `advanced`, top text, Easy to
  start, Use for stories, OpenRouter's keys link. New `widgets/story_provider_widgets.dart`;
  `widgets/custom_provider_widgets.dart` shows the badge and button on custom providers.
- `lib/main.dart`: Providers in Tools in both modes and on the advanced home; key step is the
  Providers page; `/settings` and `_OpenRouterSettingsRoute` removed.
- `lib/screens/conversation_page.dart`, `widgets/model_picker.dart`,
  `services/inference_client.dart`: wording and the banner's route.
- Removed: `screens/openrouter_settings_page.dart`,
  `services/openrouter_connection_controller.dart` and their tests; their coverage moved to
  `providers_page_test.dart` ("OpenRouter's card").
- Docs: ADR-014 decision 11, ADR-013, README, platform support, Android smoke, operations docs.

## Manual test

1. Fresh install, Advanced off. Tools shows Providers, Credits and licenses, Advanced features;
   no OpenRouter settings anywhere.
2. New campaign: "Connect a provider" opens. Continue is off. Open Groq under Easy to start, Get
   a key, paste it, Save key: "Groq key saved. New campaigns tell their story with Groq.", the
   card shows "Used for stories", Continue is on. Continue opens creation; build a campaign and
   play a turn on Groq.
3. Tools > Providers: open OpenRouter, save a key, tap Use for stories. Make another campaign: it
   plays on OpenRouter; the Groq campaign still plays on Groq.
4. An install upgraded with an OpenRouter key only: Providers shows OpenRouter "Key saved" and
   "Used for stories"; New campaign goes straight to creation.
5. Advanced on: the home's Providers button and Tools > Providers open the same page; Campaign
   settings' Story turns provider shows the provider chosen with Use for stories.
