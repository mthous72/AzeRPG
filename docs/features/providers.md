# Providers and models

Provider keys, paid providers, default models and cost notices. Build targets, provider modes and data locations are in [platform support](../platform-support.md).

## Cost notices (#1059)

Opening Providers says that provider costs and usage monitoring are the player's, that AzeRPG takes no responsibility, and that every prompt sent to a provider uses data, so carrier data rates may apply. Before the Kokoro voice download, an app update download or a character card import from a link, a notice says carrier data rates may apply, with Cancel and Continue. Each notice has **Don't show this again**, which saves the choice on this device and closes it (ticking it on the data notice also starts the download). The two are hidden separately.

## The Providers page (#1057)

**Tools › Providers** lists only **My providers**, a line each: the name, where its key stands, and
a mark on the one used for stories. Tapping a line opens that provider's page: the key, **Get a
key**, **Use for stories** and, for a free provider, its limits and notes under the key. A **?**
button explains keys and free tiers.

**Add or remove providers** (**More providers** on the step before the first campaign) is a search,
the filters **No card needed**, **Always free** and **Paid**, and a tick box for every provider, in
groups: Suggested, Your own servers, Free with no card, Paid and voice, Free with a card, One-time
trials. Providers that log prompts, whose free models are not confirmed, or that use unencrypted
http are marked. **Add a custom server** is under Your own servers. The catalog's date, attribution
and licence are at the bottom.

My providers starts as the two suggested ones (Google AI Studio and OpenRouter), and each can
be unticked. Groq is not suggested since #1164, but is in the list to add, and a player with its key
keeps it. A provider with a key, one used for stories and the player's own servers are always
listed. Unticking one with a key asks first, then deletes the key. The ticks are stored on the
device as the `my_providers` setting.

## Saving a key tests it (#1164)

**Save key** asks the provider about the key before it is stored (not for a voice provider, or a
custom server, which has its own test):

- **Accepted**: the key is saved and marked "Key tested OK".
- **Rejected** (401, 403, or a 400 that says the key is not valid, as Google AI Studio answers): the
  key is not saved, any key saved before is kept, and the page says to copy the whole key again or
  get a new one.
- **Could not be tested** (no connection, an outage, a missing account ID): the key is saved, marked
  "Key not tested", and the page says why. **Test key** tries again.

On the step before the first campaign, **Continue** is on for a tested key and for one that could not
be tested, and off for a rejected one. A saved key that **Test key** finds rejected cannot tell stories
until it is tested OK or replaced; this is remembered only while the page is open. Under **Continue**
the page says when the story model is paid: OpenRouter's default model, any other OpenRouter model
without `:free`, and the paid providers. OpenRouter's own page says its default model is paid.
Setup has no free choice for OpenRouter, whose free models were too busy to rely on. Both pages say
Google AI Studio has a free tier, and setup adds that turns are charged when the player's Google
project has billing on.

OpenRouter's default model is DeepSeek V4.1 Flash 1214 (`deepseek/deepseek-v4.1-flash-1214`) since
2026-12-31 (#1478), with reasoning off unless the campaign turns it on. New campaigns saved with
"Default" play it. Campaigns made before keep the default of then, Qwen4 35B A3B or Claude Haiku 5.5:
see [below](#default-models).

## Paid providers (#508)

The **paid providers** are Anthropic, OpenAI and xAI (Grok). Each one's page says "Paid · needs a
card", shows **Used for stories** and the key status, the default story model, whether a
temperature is sent, and has **Get a key** (the provider's key page), **Website**, the key field,
**Save key** / **Replace key**, **Test key**, **Remove key** (it asks first) and **Use for
stories**, as the other providers' pages do. Keys are kept as
`provider_api_key_anthropic`, `provider_api_key_openai` and `provider_api_key_xai` in secure
storage and are never exported ([ADR-015](../decisions/ADR-015-built-in-paid-providers.md)).

| | Anthropic | OpenAI | xAI (Grok) |
| --- | --- | --- | --- |
| API | Anthropic Messages API (`/v1/messages`, `x-api-key`, `anthropic-version: 2023-06-01`) | Chat Completions | Chat Completions |
| Default story model | `claude-haiku-5-5` | `gpt-5.4-mini` | `grok-4.3` |
| Suggested models | Haiku 5.5, Sonnet 5.6, Opus 5.6, Sonnet 5.5, Opus 5.5 | gpt-5.4-mini, gpt-5.6-luna, gpt-5.6-terra, gpt-4.1-mini | grok-4.3, grok-4.7, grok-4.20-0309-non-reasoning |
| Model list | suggested, then `GET /v1/models` (`claude-` ids, up to 5 pages) | suggested, then `GET /v1/models` (chat models only) | suggested, then `GET /v1/models` (no image or video models) |
| Key test | `GET /v1/models?limit=1` | `GET /v1/models` | `GET /v1/models` |
| Light reasoning (story turns, checks, summaries) | `thinking: disabled`; Sonnet 5.5 `between_tools` with `output_config.effort: low`; Opus 5.5 and 5.6, Sonnet 5.6 and Fable effort `low` | `reasoning_effort`: `none` (GPT-5.1 and later), `minimal` (GPT-5), `low` (o-series), none for other models | `reasoning_effort`: `none` (grok-4.3), `low` (4.5-4.7, grok-3-mini), none for non-reasoning models |
| Output limit field | `max_tokens` | `max_completion_tokens` | `max_tokens` |
| Temperature sent | no | no | yes |
| Usage | tokens, reported once per request | tokens | tokens (its running total, reported once) |
| Cost | tokens only, no price | tokens only, no price | tokens only, no price |
| Refusal | `stop_reason: refusal` | `finish_reason: content_filter` or a `refusal` delta | `finish_reason: content_filter` or a `refusal` delta |
| Web build | not supported | not supported | not supported |

A model that rejects the light-reasoning field (HTTP 400) is asked once more without it, and is
sent none from then on in that session. With the campaign's reasoning switch on, nothing is sent
and each provider's default applies. A refusal ends the reply with "`<Provider>` declined to
write this reply. Try rewording your action, or choose another model." (`provider_refused`),
after any text already shown; it is not a limit, so no backup is used. A limit on a paid account
says "`<Provider>`'s rate limit was reached" or "Your `<Provider>` quota or spending limit is used
up. Add credit or raise the limit on `<Provider>`'s site, or choose another provider."; a paid
provider can be a campaign's backup (#448) like any other.

A turn that fails before any narration was shown, on an error that may clear (#530), is sent
again once with the same turn ID, so nothing is saved twice: a 5xx (`provider_unavailable`,
Anthropic's `overloaded_error` included), a 408 or a timeout (`provider_timeout`), a network
failure (`provider_network`) or a stream that drops (`provider_disconnected`). The turn waits
about 2 seconds first (`DirectTurnProvider.transientRetryWait`), or the provider's `Retry-After`
when it is 10 seconds or less (`transientRetryAfterLimit`); a longer `Retry-After` fails the turn
as before. The wait counts as activity, so the 45-second silence limit does not end the turn,
and **Stop** ends it at once (`turn_aborted`, never sent again). If the second try fails the same
way and the campaign has a backup that can play, the turn switches to it with "`<Provider>` is
unavailable right now, so this turn is played with `<Backup>`."; otherwise it fails with the
usual message. Once narration has been shown the turn fails as before: sending again would show
it twice.
A campaign can also name a **fallback when a model refuses** (#699, under Advanced in the model
settings, none by default). When Explicit mode is on and the story model declines the turn, the
refused text is removed and the turn is played with that fallback: "`<Provider>` declined this
turn, so it is played with `<Fallback>`." It is separate from the backup, which stays for limits
and outages. If the fallback declines too, or none is set, the turn fails and says so. A rejected key (401/403), missing credit (402), another 4xx, a refusal, a cut-off and a
free limit (which keeps its own switch, #448) are never sent again. It is one retry a turn, for
the check request and the story request together; story summaries back off on their own (#500),
and outline and map requests are not retried.

## A model for rules and dice

Before most turns' stories, a small request reads the action and decides what is rolled, who
attacks, and what the last narration changed. A campaign may name its own provider and model for it,
as **Rules and dice** under Advanced in the model settings; by default it is "Same as story turns".
Every turn waits for its answer, so a fast model suits it. The scene, the last narration and the
player's action are sent to that provider too, with its own key.

It never costs a turn. When it cannot be used (no key, a limit, an outage, a refusal, or a provider
that is not on this device), it is not asked again: the story's model decides that turn, and the
player is told "The model for rules and dice could not be used" and why. The story's own retry and
backup are then still to be had. The next turn asks it again. Encounter chances, story summaries and
the follow-up requests after a story stay with the story's model.

In tests over three saved stories, Claude Haiku 5.5 asked for far more of the rolls that were needed than
Qwen4 35B A3B or DeepSeek V4.1 Flash, at about $0.02 for 30 turns
([step 6 of the plan](../plans/dice-and-story-lookup.md#what-step-6-found-so-far)).

## Default models (#510)

In `direct` mode, the **Story model** line on **Tools › Providers** (not on the step before the first
campaign) opens a page with **Default models**: "New campaigns
start with these. A campaign that uses other models says so when it opens." It has the **Story
turns** provider and model picker and, with **Advanced features** on, the **Rules and dice** and
**Outline** ("Same as story turns") and **Character cards** ("Story turns' provider, default model") pickers.
**Save default models** saves them ("Default models saved. New campaigns start with them.");
the provider marked **Used for stories** follows the story turns' provider. **Use for stories** on a
card sets the story turns' default to that provider and its default model, and the section shows
it. The section is not shown in the key step (**Connect a provider**) or in an offline build.

Outside this section, on the Model panel, the Campaign settings page and the New campaign screens,
each model choice is one row naming the model and provider, with any warning, and a tap opens one
full-screen model page (#1058). The page offers the providers that can be used, then every model
the chosen one offers, free or paid. A saved provider or model that is no longer offered stays
named on its row, with a warning.

In OpenRouter's list one model comes first and is tagged "Recommended: low cost, and reliable in
long stories" (#1187): DeepSeek V4.1 Flash 1214, `recommendedOpenRouterModel` in
`client/lib/services/openrouter_models.dart`. The tag also shows in a search. A list without the
model recommends nothing. It is also OpenRouter's default model since 2026-12-31 (#1478): a choice
left blank plays it. A campaign made before then with a blank choice keeps the default of then, which
the database upgrade wrote into it (story turns, outline, backup and refusal fallback): Qwen4 35B
A3B, or Claude Haiku 5.5 before 2026-12-25 (#1192). So does one imported from an older file. A model
whose price OpenRouter changes by the hour says "costs more at some hours" beside its price and its
cost estimate, which use the price listed first. Generated characters and the card tools use the default model unless
**Character cards** names another, in older campaigns too.

The default models are the model choices of the default campaign settings
(`default_campaign_prompt_settings_v2`). They are a setting of this device: an export leaves them
out and an import ignores them ([portable-bundle.md](../architecture/portable-bundle.md)). Only a
full backup carries them, and a restore saves them on a device with no defaults of its own
(#560). In
`direct` mode the home **Campaign settings** page no longer has its own story turns, outline and
character cards pickers: it says "Models for story turns, rules and dice, the outline and character
cards are set on the Providers page, under Default models." and keeps the backup, temperature, maximum output
tokens and reasoning switch, and its **Save settings** never changes the default models. An
offline build keeps its typed OpenRouter model field there.

When a campaign opens in `direct` mode and its models differ from the default models, the play
screen says so above the story, for example "This campaign uses Claude Haiku 5.5 on OpenRouter.
Your default is Grok 4.3 on xAI (Grok)." With **Advanced features** on, rules and dice, the outline and character
cards are compared too ("Outline: ...; your default is ..."), when either side names its own
choice for them; in simple mode only the story turns are. A null model is its provider's default
model, so a campaign on the default provider's default model matches. Models are named from the
kept OpenRouter list, the paid providers' suggestions and the catalog, never the network;
otherwise by ID. The notice shows only when default models were saved and the default story
provider has its key (or needs none), and never in an offline build. Its buttons:

- **Use my defaults**: the campaign's story turns, rules and dice, outline and character cards take the default
  models from its next turn ("This campaign now uses your default models from its next turn.",
  logged as `campaign_model_changed`); its backup, temperature, maximum output tokens and
  reasoning switch are kept.
- **Keep**: hidden until the campaign is opened again.
- **Don't ask for this campaign**: hidden until the default models change (kept on the device
  as `model_defaults_dismissed:<campaign>`, removed with the campaign, never exported). A change
  to the temperature or backup alone does not bring it back.

The **Model** section of the play screen's **Play settings** has **Make these my defaults**: its story
turns, rules and dice, outline and character cards become the default models ("These models are now your
defaults. New campaigns start with them."), keeping the defaults' other settings; the sheet
stays open.
