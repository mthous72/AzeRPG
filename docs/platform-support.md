# Standalone platform support

## Supported targets

| Target | Status | Release validation |
| --- | --- | --- |
| Android (arm64, armv7, x86_64) | Supported | `tools/check.ps1 -Release` builds the release app bundle (Google Play) and APK, signed with the release key |
| Linux desktop | Supported validation target | `tools/check.ps1 -Release` builds a Linux release in WSL. Not yet run there |
| Windows desktop | Supported | Validated on Windows 11 (#102). `tools/check.ps1 -Release` builds a Windows release and runs the desktop smoke; see [Desktop builds](#desktop-builds) |
| macOS desktop | Deprecated for now (#315) | Not built or validated. The macOS build job and entitlements script are in the git history before #315 |

## Update checks (#773)

The app checks GitHub for a newer release: Tools › Check for updates, the Credits page, and once a day with a home-screen banner (Settings › Check for updates automatically, on by default). It runs on Android, Windows and Linux builds that have an update channel (`tools/check.ps1 -Release` sets `main-pre`); a development build, or a build with an empty channel such as a future Google Play build, makes no request but still shows the link to the releases page. The app gives a download link and installs nothing. See [ADR-017](decisions/ADR-017-update-checks.md) and [release-and-rollback.md](operations/release-and-rollback.md#publishing-a-release-the-update-check-can-read).

## Cost notices (#1059)

Opening Providers says that provider costs and usage monitoring are the player's, that AzeRPG takes no responsibility, and that every prompt sent to a provider uses data, so carrier data rates may apply. Before the Kokoro voice download, an app update download or a character card import from a link, a notice says carrier data rates may apply, with Cancel and Continue. Each notice has **Don't show this again**, which saves the choice on this device and closes it (ticking it on the data notice also starts the download). The two are hidden separately.

## Provider modes

Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Campaigns and characters | Turns | Platforms |
| --- | --- | --- | --- |
| `offline` | Local database | Deterministic placeholder narration, run through the device engine. Default for debug builds: `flutter run`, `flutter test` and the integration tests | Android, desktop |
| `direct` | Local database | Streamed from the provider each campaign uses (OpenRouter unless another is chosen: OpenRouter, a paid provider (Anthropic, OpenAI, xAI), a free catalog provider or a custom provider) with the key saved on the **Providers** page, run through the device engine. Default for release and profile builds | Android, desktop |

With no define, the build type decides (#438). Pass `--dart-define=AZERPG_PROVIDER_MODE=offline`
for an offline release build (what `-ProviderMode offline` does) or `=direct` to play from a
debug run.

Release builds from `tools/check.ps1 -Release` are `direct`: the script still passes `direct`
explicitly (#323, #438), so older refs build in direct mode too. `-ProviderMode offline` builds
an offline test build instead, named with `-offline`. Offline turns never change the story, so
the play screen says they are placeholder text. In `direct` mode, while the provider used for
stories has no key, **New campaign** shows the Providers page first (**Connect a provider**),
then goes straight on to creation (#434, #449). If the key is missing later, the play screen
says the campaign's provider has no key, links to **Providers** and disables sending; a turn that fails because the key was deleted shows
the same message. The desktop integration tests run in `offline` mode.

Every distribution is standalone ([ADR-010](decisions/ADR-010-standalone-distributions.md)): the
app runs the campaign engine itself and keeps everything in its local database, and there is no
web build. Any other mode name, including the old `backend`, is read as `offline`. The Python backend was
removed in #304.

### The Providers page (#1057)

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

My providers starts as the three suggested ones (Google AI Studio, Groq, OpenRouter), and each can
be unticked. A provider with a key, one used for stories and the player's own servers are always
listed. Unticking one with a key asks first, then deletes the key. The ticks are stored on the
device as the `my_providers` setting.

### Paid providers (#508)

The **paid providers** are Anthropic, OpenAI and xAI (Grok). Each one's page says "Paid · needs a
card", shows **Used for stories** and the key status, the default story model, whether a
temperature is sent, and has **Get a key** (the provider's key page), **Website**, the key field,
**Save key** / **Replace key**, **Test key**, **Remove key** (it asks first) and **Use for
stories**, as the other providers' pages do. Keys are kept as
`provider_api_key_anthropic`, `provider_api_key_openai` and `provider_api_key_xai` in secure
storage and are never exported ([ADR-015](decisions/ADR-015-built-in-paid-providers.md)).

| | Anthropic | OpenAI | xAI (Grok) |
| --- | --- | --- | --- |
| API | Anthropic Messages API (`/v1/messages`, `x-api-key`, `anthropic-version: 2023-06-01`) | Chat Completions | Chat Completions |
| Default story model | `claude-haiku-5-5` | `gpt-5.4-mini` | `grok-4.3` |
| Suggested models | Haiku 5.5, Sonnet 5.5, Opus 5.5 | gpt-5.4-mini, gpt-5.6-luna, gpt-5.6-terra, gpt-4.1-mini | grok-4.3, grok-4.7, grok-4.20-0309-non-reasoning |
| Model list | suggested, then `GET /v1/models` (`claude-` ids, up to 5 pages) | suggested, then `GET /v1/models` (chat models only) | suggested, then `GET /v1/models` (no image or video models) |
| Key test | `GET /v1/models?limit=1` | `GET /v1/models` | `GET /v1/models` |
| Light reasoning (story turns, checks, summaries) | `thinking: disabled`; Sonnet 5.5 `between_tools` with `output_config.effort: low`; Opus 5.5 and Fable effort `low` | `reasoning_effort`: `none` (GPT-5.1 and later), `minimal` (GPT-5), `low` (o-series), none for other models | `reasoning_effort`: `none` (grok-4.3), `low` (4.5-4.7, grok-3-mini), none for non-reasoning models |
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

### Default models (#510)

In `direct` mode, the **Story model** line on **Tools › Providers** (not on the step before the first
campaign) opens a page with **Default models**: "New campaigns
start with these. A campaign that uses other models says so when it opens." It has the **Story
turns** provider and model picker and, with **Advanced features** on, the **Outline** ("Same as
story turns") and **Character cards** ("Story turns' provider, default model") pickers.
**Save default models** saves them ("Default models saved. New campaigns start with them.");
the provider marked **Used for stories** follows the story turns' provider. **Use for stories** on a
card sets the story turns' default to that provider and its default model, and the section shows
it. The section is not shown in the key step (**Connect a provider**) or in an offline build.

Outside this section, on the Model panel, the Campaign settings page and the New campaign screens,
each model choice is one row naming the model and provider, with any warning, and a tap opens one
full-screen model page (#1058). The page offers the providers that can be used, then every model
the chosen one offers, free or paid. A saved provider or model that is no longer offered stays
named on its row, with a warning.

The default models are the model choices of the default campaign settings
(`default_campaign_prompt_settings_v2`). They are a setting of this device: an export leaves them
out and an import ignores them ([portable-bundle.md](architecture/portable-bundle.md)). Only a
full backup carries them, and a restore saves them on a device with no defaults of its own
(#560). In
`direct` mode the home **Campaign settings** page no longer has its own story turns, outline and
character cards pickers: it says "Models for story turns, the outline and character cards are set
on the Providers page, under Default models." and keeps the backup, temperature, maximum output
tokens and reasoning switch, and its **Save settings** never changes the default models. An
offline build keeps its typed OpenRouter model field there.

When a campaign opens in `direct` mode and its models differ from the default models, the play
screen says so above the story, for example "This campaign uses Claude Haiku 5.5 on OpenRouter.
Your default is Grok 4.3 on xAI (Grok)." With **Advanced features** on, the outline and character
cards are compared too ("Outline: ...; your default is ..."), when either side names its own
choice for them; in simple mode only the story turns are. A null model is its provider's default
model, so a campaign on the default provider's default model matches. Models are named from the
kept OpenRouter list, the paid providers' suggestions and the catalog, never the network;
otherwise by ID. The notice shows only when default models were saved and the default story
provider has its key (or needs none), and never in an offline build. Its buttons:

- **Use my defaults**: the campaign's story turns, outline and character cards take the default
  models from its next turn ("This campaign now uses your default models from its next turn.",
  logged as `campaign_model_changed`); its backup, temperature, maximum output tokens and
  reasoning switch are kept.
- **Keep**: hidden until the campaign is opened again.
- **Don't ask for this campaign**: hidden until the default models change (kept on the device
  as `model_defaults_dismissed:<campaign>`, removed with the campaign, never exported). A change
  to the temperature or backup alone does not bring it back.

The play screen's **Model** dialog (advanced) has **Make these my defaults**: the dialog's story
turns, outline and character cards become the default models ("These models are now your
defaults. New campaigns start with them."), keeping the defaults' other settings; the dialog
stays open.

### Turns on the device

Direct and offline turns run through the campaign engine on the device
(`client/lib/services/turns/device_turn_engine.dart`), a port of the retired backend's turn flow.

A direct turn sends the engine's prompt. The protected layers (engine instructions with the
output contract, SX-5, rules, and the campaign's content boundaries) are the system message. The
campaign, the two characters with what the player may know of the NPC's state, and the active
scene and beat are user content, followed by the earlier turns and the player's action, all in
one user message (#527). The
scene and beat are where the campaign is in its approved outline (see
[Outlines on the device](#outlines-on-the-device)); a campaign with no approved outline has no
scene layer.

Older turns reach the prompt through a story summary (#475) in direct mode: after a turn is
saved, once 10 or more turns older than the latest 8 are not covered by one, the story model is
asked in the background for a summary of them, extending the one before. It never delays the
turn, its cost is counted in the session cost, and a failure is not shown: it is asked for again
after the next turn, then, while it keeps failing, after 2, 4 and at most 8 turns (#500); a saved
summary resets the wait, which is kept with the summary across restarts and restores. It uses the campaign's reasoning setting as story turns do (#481, #499): on
OpenRouter a model that reasons first is asked to reason as little as it can, unless the campaign
lets it reason as it likes. A summary cut off at the output limit is not saved.
The next prompt's story so far starts with it. The summary is kept on the
device, travels in campaign exports, and is dropped by a restore to before the last turn it
covers. Offline turns make no summary and are otherwise unchanged.

Pinned facts (#487) are sent in every direct prompt. The model pins a memory, relationship or
world fact by proposing it with `"pinned": true`, and a memory proposed with an importance of 0.9
or more is pinned too; the player pins and unpins facts on the
[NPC state screen](#npc-state-on-the-device). The prompt sends the 6 most recently pinned, ahead
of the other facts and outside their limit of 8 a kind. Visible ones are listed under
`Pinned facts:` in the scene context; hidden ones only in the engine's protected instructions.
Pins are kept on the device, in snapshots and in campaign exports. A memory saved with an
importance of 0.9 or more before pins existed is pinned when the database is upgraded; a campaign
imported from an older export has nothing pinned.

The model replies with narration and NPC state proposals. Only the narration is streamed to the
player. When the reply ends, the engine validates the proposals and applies them to the primary
NPC's state, and the turn, its snapshot, the recap and the new state are saved in one
transaction. The player sees `Applied state updates: N` when N proposals changed the state (in a
relationship campaign, nothing; see
[How the relationship is going](#how-the-relationship-is-going)). A
reply that cannot be read (`model_invalid_output`) fails the turn and saves nothing. A
proposal the engine refuses is left out and the turn is still saved (#519): an NPC state
proposal with an unknown field or a score outside -1 to 1 is dropped whole while the others
are applied, and a proposal whose envelope is malformed or holds a number that cannot be
stored, such as `1e999`, is dropped. The player is not told; the `turn_stream` event counts
the drops. A reply in plain text is still accepted as narration with no proposals.

The primary NPC's memories are campaign facts (#600), the same as any character's: one memory
system, not two. The turn contract no longer offers `memory` among an `npc_state` proposal's
fields; the model records what the NPC remembers with a `memory` proposal. A reply that still
sends `memory` in an `npc_state` proposal (an older model, or a reply saved by an older build) is
read as that proposal: the engine records a memory fact owned by the primary NPC, with the visibility
and importance the proposal gives (`isNpcMemoryAlias` in `client/lib/engine/src/campaign_facts.dart`).
The NPC's own state keeps nothing of it, neither in its memories nor in its update history, so the
memory is stored once; the proposal's other fields apply as before, and its ID is listed once in the
turn's applied updates. The character layer has no `NPC memories:` section (`npcMemoryLines` is
gone): the memories reach the prompt as known facts, pinned facts, the primary NPC's hidden-facts
tier and the director-only rules, under the caps of #476. The player can pin them on the NPC state
screen like any other fact, and the screen and the relationship milestones read only the facts.

When the campaign's approved outline has an active beat, the engine instructions also ask the
model to say when the turn's narration finishes that beat: a `beat_transition` proposal with the
status `completed`, `skipped` or `invalidated` and a reason. The engine checks the proposal and
finishes the beat, with the proposal's source and reason recorded on the beat and in the
outline's change history. The next planned beat in story order then becomes active, in the next
scene when the scene's beats are finished, and the outline is saved in the turn's own
transaction. The player sees, for example, `Beat completed: <beat>. Next: <next beat>`, or
`The outline is finished.` after the last beat, and the scene shown above the history moves on.

A beat proposal the engine refuses is left out and the turn is still saved, because the story
the player read stands either way. The engine refuses a status a turn may not set (`replaced`
needs a new beat, which a turn cannot supply), a second beat proposal in one turn, a proposal on
a turn that was not asked for one, and a proposal for a beat that is no longer the active one
(the player approved another outline while the model wrote). The turn's `applied_update_ids`
names the proposals that were applied, so a refused one is in `proposed_updates` only.

A direct turn can also record memories, relationships and world facts for the whole campaign
(`client/lib/engine/src/campaign_facts.dart`). The engine instructions ask for them as
proposals of the types `memory` (a character, what they remember, and optionally an importance),
`relationship` (one character's feeling about another: a value from -1.0 to 1.0 and a short
label) and `world_fact` (a statement and a status of `known`, `unknown` or `private`). Each has
a visibility: `player` for what the player character saw or was told, `director` for anything
else; a proposal that gives none is `director`. A proposal names a character by name or ID, and
only the campaign's player character and primary NPC may be named. A memory belongs to the
character who remembers it, a relationship to its subject, and a world fact to no one. A
relationship replaces the one between the same two characters, in that direction.

The engine checks each fact proposal and keeps the good ones in the turn's own transaction. It
refuses, leaves out and counts a proposal with fields a fact does not have, one that names a
character who is not in the campaign, a relationship of a character with itself, one the fact's
model refuses (empty text, a value out of range, an unknown visibility or status), a memory or
world fact already recorded, and any beyond five in one turn. As with a beat proposal, the turn
is saved either way, because the story the player read stands.

The player sees each fact they may know, in plain words, with the turn's outcome:
`Edrin remembers: <memory>`, `Edrin toward Ari: friendly (<label>)` (hostile, wary, neutral,
friendly or close, from the value) and `New fact: <statement>`. A fact whose visibility is
`director`, and a world fact whose status is `private`, is never mentioned. Later prompts list
the facts the player may know at the end of the scene context: up to eight memories, eight
relationships and eight world facts. First come those that refer to another NPC or a known place
named in the player's action or the last two turns (by name or alias, as whole words, ignoring
case and punctuation; not the player character or the primary NPC), then those that referred to
one named in the action or the two turns before it on any of the last three turns, so a name
keeps its facts in the list for about five turns after it was last said; then the most recently
changed. They are listed oldest first, each on one line (#521) and cut to 300 characters.
Nothing is stored for this: it is worked out again from the saved turns each time. The
retired backend's prompt, which the engine fixtures hold, has neither the request for facts nor
the list.

A direct turn can also propose places (`client/lib/engine/src/location_proposals.dart`). The
engine instructions ask for a `location` proposal when the narration names a new place or tells
something new about a known one. Only `name` is required. A proposal may also give `aliases`,
`kind`, `building_type`, `description`, `parent` (the place it is inside), `links` (each to
another place, with a direction and a distance), `visibility` and `discovery`. Other places are
named by their names. At most 3 apply in a turn.

A proposal whose name or alias matches a known place updates it; otherwise it creates a place
from play, hidden and heard of unless it says otherwise. An update may add aliases and links,
reveal the place and mark it visited. When the place came from play, an update may also change
its kind, building type and description, and give it a parent when it has none. A place from a
card, a lorebook or the player keeps its own details. No proposal renames a place, hides a place
the player knows, or sets a visited place back to heard of. An alias another place has, and a
parent or link that names no known place, are left out, and the rest of the proposal is kept.
The engine refuses a proposal with other fields, one the place's model refuses, one that changes
nothing, and any beyond 3. The turn is saved either way, and the log counts each of these
without quoting the model.

The player sees `New place: <name>` for each new place they may know, and
`Place revealed: <name>` for each hidden place the turn revealed. A hidden place is never
mentioned. Later prompts list up to 12 places the player knows at the end of the scene context,
and up to 8 hidden places only in the protected engine instructions. Each name is cut to 100
characters, and each alias and description to 200. Offline turns propose no places.

A direct turn can also say where the scene is now with a `move` proposal
(`client/lib/engine/src/move_proposals.dart`). It names one known place, or one the same turn
proposed, and has no other field. The place becomes the current place, and is revealed and marked
visited. When the place changes, the player sees `Now at: <name>`. The turn row keeps the place it
ended at, and a turn with no move keeps the last one. Offline turns make no move, but they keep
the place too. The play screen shows `Place: <name>`, and later prompts start the scene context's
place list with `Current place: <name>`. A hidden current place is never shown.

The Places page lists the places the player knows, each under the nearest place it is inside
that the player also knows. It marks the current place and places only heard of. A place's page
shows its kind, description, what it is inside and contains, its routes to known places, its
first and last visit as turn numbers, and the turns that ended there. Director mode also shows
hidden places and their director notes. When the stored places do not fit together, the list is
flat and has no routes.

The map shows the same places at their laid-out positions, each with its marker and name, and the
routes between them. It opens fitted to the page and centred on the current place. Drag to move
it, and pinch, scroll or use the zoom buttons to zoom. The current place has a ring and
`You are here`. Places only heard of are faded. Director mode also shows hidden places. Tap a
place to open its page. Open the map from the play screen's `Map` button or the `Map | Places`
switch.

Before the narration, a direct turn asks the model whether the action needs a narrative check
(`client/lib/engine/src/check_decision.dart`). This is a second, small request: the instructions,
the scene and beat, the end of the last narration and the action, with no SX-5 text, character
sheets or history, at most 200 output tokens, and light reasoning whatever the campaign's
reasoning switch (#517): a check decision never needs reasoning. The model answers that no check
is needed, or
names a kind of check (ability, skill or saving throw), an ability and a difficulty. It cannot
set a number: the engine gives each difficulty its target (easy 10, moderate 15, hard 20, very
hard 25), takes the player character's ability score from their stored mechanical state (10 when
none is recorded) and rolls. The dice depend on the turn's ID, so a turn that failed and is
tried again gets the same roll.

The player sees the roll before the narration, for example
`Dexterity (stealth) check: d20 12, ability +2 = 14 against 15. Failure.` The narration prompt
ends its system message with the result, after the protected layers, saying it is final, so
the narration follows it (#527).
The check is saved on the turn (`rules_results` and `outcomes`), and the conversation shows it
between the action and the narration whenever the campaign is opened. An answer that cannot be
read asks for no check and the turn goes on; if the request itself fails, the turn fails as it
would for the narration request (a refusal or a missing key; a free limit switches to the backup
as for the narration). A 5xx, a timeout, a network failure or a dropped stream is sent again
once first, then switches to the backup or fails, as for the narration (#530). A reply cut off at the output limit is an answer,
not a failed request (#517): when what arrived can be read, it is used; when it cannot, the
question is asked once more on the same provider and model with up to 1,500 output tokens
(`checkDecisionRetryOutputTokens`), and if that cannot be read either the turn goes on with no
check. The roll's seed is the same either way, and every request's usage counts toward the
session cost. The bonus comes from the player character's current mechanical state
(`CheckStats` in `client/lib/engine/src/check_stats.dart`, #565): the current card's ability
scores, proficiency bonus and skill and saving throw totals, so a level-up or an override on the
card counts at the next check, while hit points and conditions stay as the story left them. A
skill check uses the skill's own ability (Stealth is Dexterity, whatever ability the model
named) and adds the skill's total; a saving throw adds its save's total; an ability check adds the
named ability's modifier. When the player character has a fifth edition character sheet
(#406, [ADR-012](decisions/ADR-012-srd-character-sheets.md)), a skill or saving throw the sheet
marks proficient shows the proficiency bonus (`proficiency +3`), and the rest of a total above
the modifier and proficiency, such as Expertise, shows as `other`. A check is rolled with
advantage or disadvantage (#571, `client/lib/engine/src/check_advantage.dart`) from the player
character's conditions and worn armor, as the SRD says: poisoned or frightened gives disadvantage
on ability checks (frightened applies while the condition is recorded, since the engine cannot
know whether the source is in sight), and armor whose rules give stealth disadvantage on Stealth
checks; prone hinders only attack rolls, which the engine does not roll. Exhaustion follows SRD
5.2.1: every check and saving throw takes 2 per level (at most 6), added to the other modifier and
shown on its own (`exhaustion 2: -4`). The check decision may also add `"advantage":
"advantage"` or `"disadvantage"` for the situation; any other value is ignored. Any advantage and
any disadvantage cancel. The roll shown to the player says why (`Dexterity (Stealth) check with
disadvantage (Chain Mail): ...`), and the turn's `rule_check` outcome keeps the sources and penalties.
A D&D 5e campaign's engine rules (#670, see House rules below) can turn each of these off and move
every target number.

Each direct turn also keeps the two characters' hit points and conditions
(`client/lib/engine/src/turn_mechanics.dart`). The engine instructions give both characters' current
hit points and conditions and ask for a `mechanical_change` proposal for each change the narration
makes: damage or healing by a whole number of hit points, or a condition added or removed, for
`player` or `npc`. The engine checks each proposal and applies it with `MechanicalStateEngine`, which
records it in the character's audit history with its source and reason. Hit points stay between 0
and the maximum. Damage that takes a character from above 0 to 0 hit points adds the
`unconscious` condition, and healing from 0 removes it, whoever added it (#567); the engine
records both in the audit history with the source `engine`. Conditions are free text,
matched without regard to case. At most 8 changes apply in a turn.

- A character's state starts as the `mechanical` section of the card the campaign plays them
  with (its own copy, or the saved character, #515), read when it is first needed. The campaign
  keeps a row in `mechanical_states` from the first change on, saved in the turn's own
  transaction, so the card is never changed and the same character can start fresh in another
  campaign.
- **Campaign state (#515, ADR-016).** Each turn reads a character's state as the campaign card's
  sheet values (maximum hit points, armor class, ability scores, level, proficiency and the rest)
  with the values the story keeps from that row: current hit points, conditions, the audit
  history, inventory and resources (`campaignMechanicalState` in
  `client/lib/engine/src/mechanics.dart`). So an edit of the campaign's card reaches the next
  turn, and what the story did to the character is kept. Current hit points above a lowered
  maximum are lowered to it.
- Narrative checks use the ability scores of that state, so a card's scores count from the first
  turn.
- A proposal the engine refuses is left out and the turn is saved, as for beat proposals: an
  unknown character or change, an amount that is not a whole number from 1 to 1000, a condition
  that is empty or longer than 100 characters, other fields, or damage or healing for a character
  with no hit points recorded. A proposal that would change nothing, such as healing at full
  health, is ignored.
- The player sees each change, for example `Ari takes 5 damage (7/12 hit points).` or
  `Edrin is now frightened.`, and the play screen shows a line for each character who is below
  their maximum hit points or has a condition, such as `Ari: 7/12 hit points · poisoned`.
- A snapshot keeps the states, so a restore puts hit points and conditions back.

Offline turns make no mechanical changes, but the play screen still shows the state the campaign
has.

A direct turn may also be saved with continuity warnings, where it contradicts what the campaign
has established (`client/lib/engine/src/continuity_warnings.dart`). They never block play: the
turn is saved as it would be without them, and the play screen shows each one after the turn's
narration. The engine notes three contradictions itself, from the state it keeps:

- The turn took the player character to 0 hit points: they are unconscious until healed. This is
  said once for each fall (#567), not on every turn they stay at 0.
- The story removed a condition from a character who did not have it.
- The story put a place more than one compass point away from where the map has it, and the
  player knows both places. The map is kept.

The engine instructions also ask the model to report others, such as an action that needs an item
the character does not have or contradicts a known world fact, with a proposal
`{"type": "continuity_warning", "updates": {"problem": "<one sentence>"}}`. The player reads it, so
the model is told to keep director-only information out of it. The engine keeps at most 3 a turn
and refuses one that is empty, longer than 300 characters, has other fields, or repeats another.
Warnings are saved in the turn's `outcomes` as outcomes that are not authoritative: they change no
state and are not counted as applied updates. Offline turns have none.

An offline turn runs the same steps with a templated narration in place of a model's reply. It
has no model to ask, so it rolls no checks. It
carries no proposals, so it leaves the engine state as it is, and the outline where it was.

A turn needs its campaign to be stored on the device (`campaign_not_found` otherwise), and a
direct turn needs both of its characters (`context_character_missing`).

### Play styles

Each campaign on the device is played in one of two styles (`client/lib/engine/src/play_style.dart`),
kept in its row's `play_style` as `rules` or `narrative`. The app names them **D&D 5e** and
**Story (no dice)** (#668); the stored values are unchanged.

- **D&D 5e** (`rules`), the default and the style of every campaign made before play styles: narrative
  checks, ability scores, hit points and conditions, as described above.
- **Story (no dice)** (`narrative`): no game mechanics. A direct turn asks for no check, so it makes one model request
  instead of two. The prompt's rules layer holds instructions to resolve every action through the
  story alone, never through dice, checks, hit points, conditions or statistics, in place of the
  rules text. It lists no hit points or conditions and asks for no `mechanical_change` proposals;
  any the model sends are ignored. Continuity warnings name no hit points. The play screen shows no
  status lines and no check results, and the journal marks no checks.

The style is chosen on the new campaign page, shown in each campaign's details on the resume page
with Advanced features on, and changed from the play screen's **Play style** button; a change applies from the next turn. Switching keeps everything stored: hit points,
conditions and checks already rolled are hidden and unused while a campaign is Story (no dice), and
shown again when it goes back to D&D 5e. The style travels in the portable bundle. Offline turns,
which use no mechanics, are the same in both styles.

### Campaign types

Each campaign on the device is one of two types (`client/lib/engine/src/campaign_type.dart`), kept
in its row's `campaign_type`:

- **Adventure**, the type of a campaign with no main NPC and of every campaign made before campaign types: acts,
  scenes and beats with objectives to reach, as described below.
- **Relationship**: relationship roleplay, such as a friendship, a romance, a rivalry or family
  drama. The story follows the arc of the relationship between the player character and the
  primary NPC rather than a quest.

A new campaign with both a player character and a main NPC is a relationship that starts at
Strangers unless the player chooses otherwise (#1067). With Advanced features on, that also makes
its default play style Story (no dice); an adventure's is D&D 5e. Choosing a play style, or changing
the engine rules, before adding the second character keeps that choice. In Simple mode, **Off
(adventure)** makes an adventure, and so does a card suggested as one (#667). A row with no stored
type is still read as an adventure.

A relationship campaign differs in four places:

- **Outline.** In direct mode the outline's system message also asks for a relationship arc, such
  as meeting, growing trust, a test or conflict, a turning point and a resolution, with acts as
  its stages and beats as emotional milestones (a first confidence, an argument, a
  reconciliation) whose objectives say how the relationship should change. Offline, a template arc
  (`RelationshipOutlineProvider`) is spread across the acts, scenes and beats asked for; it always
  starts with meeting and, with more than one beat, ends with the resolution.
- **Prompt.** Every turn's engine instructions also tell the model to play the NPC as a person with
  their own feelings, boundaries and life, never a quest giver, to favour conversation, small
  moments and time passing, and to let the NPC's feelings change slowly and believably.
- **Beats.** While a beat is active, the model is also told that a beat is finished when the
  relationship changes the way its objective describes, not when a task is done.
- **Pacing.** A stalled scene's suggestion is worded for the relationship ("give the relationship a
  chance to move: ask a question, share something or let time pass") rather than "keep the scene
  moving".

The type is chosen on the new campaign page, and is not changed afterwards. Choosing
**Relationship** also picks the Narrative [play style](#play-styles), which the player can change
back. The type travels in the portable bundle.

#### How the relationship is going

In a relationship campaign the player can follow the relationship while playing
(`client/lib/engine/src/relationship_status.dart`):

- **Where it is kept.** Every turn tells the model to keep how the primary NPC feels about the
  player character in its `npc_state` proposals' `relationships`, under the player character's
  name, from -1.0 to 1.0, changed in small steps. A score under `player`, `the player`, `you` or
  `user` is read too.
- **How fast it moves.** A turn moves the score at most 0.15 from where it began (#1046). A larger
  change the model proposes is cut to that, and the rest of the turn's updates stand. A game master
  pair is limited in both directions. The starting score and a status the player sets are not.
- **Pace.** A relationship campaign can be a *slow burn* (0.07 a turn), *steady* (0.15, the
  default) or *quick* (0.3), chosen when it is made and changed in Play settings (with Advanced
  features on). Slow burn and quick also add a line to the engine's instructions. It is kept in the
  campaign's row as `relationship_pace` (#1050).
- **What the model is told.** Every turn states how the NPC feels now, with the score, in the
  per-turn instructions, so the fixed text stays cacheable (#1045). A game master pair states both
  directions. A relationship that did not start between strangers also has a fixed line saying how
  it stood when the story began.
  The latest three changes to the score go with it, each with its recorded reason, in the protected
  instructions only (#1047). In a game master pair this covers the primary NPC's feeling; the
  other direction is a fact and keeps no history.
- **On the play screen.** The first status line says how the NPC feels, in one of five bands, and
  how the last turn moved it, with no numbers: for example "Mara is warming to you (closer this
  turn)". The bands are *hostile* (-1.0 to -0.5), *wary* (to -0.15), *unsure* (between -0.15 and
  0.15, and before any score), *warming* (from 0.15) and *close* (from 0.5). The move is worked out
  from the NPC's update history, so it follows a restore.
- **After a turn.** Nothing is listed below the story about the NPC, not even
  `Applied state updates: N` ([#479](https://github.com/mthous72/AzeRPG/issues/479)): the story
  shows how the NPC feels, and the status line above tracks the relationship. Before #479 each
  change was listed ("Mara trusts you more", "Mara feels more hope"), which told the player what
  the narration should show. The NPC state page still shows the NPC's emotions and memories.
- **In the journal.** A turn that first brings the relationship to *warming* or *close* (a band it
  never reached before) has the `event_type` `relationship_milestone`, shown as "A milestone in
  the relationship". A turn that finishes a beat of the arc stays `beat_finished`.

Only the primary NPC is followed; the campaign's other NPCs are not. An adventure is as before.

### Content limits

Besides the free text content boundaries in its settings, each campaign on the device can have
structured content limits (`client/lib/engine/src/content_limits.dart`), kept in its row's
`content_limits`:

- **Romance**: on or off. Off keeps every relationship non-romantic.
- **How explicit**: *fade to black*, which cuts away before anything sexual, or *suggestive*,
  which allows affection, romantic tension and kissing but nothing explicit. Explicit content is
  only in Explicit mode, below.
- **Themes to avoid**: up to 12 short themes the story leaves out.
- **If a limit is reached**: the NPC *steers away* in character, or the narrator *steps out* of
  the story, says so plainly and offers to continue another way.

The limits are written as text in the protected safety layer of every direct turn and outline,
after the content boundaries. Campaign instructions are player text in a separate user message,
so they cannot override them (ADR-006). The safety layer always ends with an adults-only rule:
romantic or sexual content only between adult characters, never with a child or a character who
is or seems under 18, whatever the settings, the campaign or the player say. The requests that
write character or story text (campaign fill, character generation and card reading, the story
summary and the NPC action draw) carry the same rule (#1049).

A card can also record a character's **age** (`extensions.story.age`), and an age the card's text
states (an `Age: 17` line, "she is 17 years old", "a high school student") is read too
(`character_age.dart`). No sexual content with a minor, ever, so this fails closed:

- Explicit mode needs **every** character recorded or stated to be 18 or over, or under 18. With
  an age unknown the campaign plays fade to black, and Content limits names each character with no
  age, with a button that opens their card.
- A child may be in an Explicit campaign, but never in the scene (`scene_presence.dart`). A child is
  there until a reply's `scene_cast` report leaves them out without the turn naming them, or the
  player says so under **Who's here** in Content limits. It is worked out from the saved turns, so
  Undo takes it back. While a child is there, the turn is sent with Explicit mode off and told to
  write nothing sexual.
- A player character under 18 is in every scene, so turns romance and Explicit mode off.
- Outlines and story maps have no scene: any child in the campaign keeps them from being Explicit.
- Each turn is also checked in code (`age_gate.dart`): sexual words are refused, in the player's
  input and in the reply before it is shown or saved, when a child is in the scene, is named in that
  text, is reported there by the reply, or the text speaks of a child. The check matches plain words
  and does not catch euphemism. A child with no card is known only from the model's report.
- A card's sexual greeting or example lines are used only where every character is a known adult.

A campaign with no limits stored gets that rule alone. A new campaign stores the defaults its
settings show (romance on, fade to black, steer away) when none are chosen (#1048); campaigns saved
without limits stay as they are.

The limits are set, optionally, on the new campaign page, and changed from the play screen's
**Content limits** button; a change applies from the next turn. They travel in the portable
bundle. Offline turns, which ask no model, are unaffected.

**Explicit mode** (#676) is a sub-menu of Content limits, on the new campaign page and in the
play screen's dialog, with one switch, off by default for every campaign. It is stored as
`explicit_mode: true` in the row's `content_limits` (left out while off, so older limits read and
export unchanged). The first time it is turned on on a device, the app asks "Explicit mode is for
adults only. Are you 18 or older?"; the answer is a device setting (`explicit_mode_adult_confirmed`),
never exported or backed up, and Cancel leaves the switch off. While it is on, Content limits shows
"Explicit mode is on" in place of the romance, explicitness and limit-handling choices, and the
safety layer holds only the themes to avoid and the adults-only rule: no romance, explicitness or
limit-handling text. The adults-only rule is always sent; nothing removes it. While it is on, the sub-menu also has a **Heat** selector (#698): *sensual*
(desire and touch, direct but not graphic), *explicit* (graphic, plain words; the default) or
*intense* (as explicit, with coarse language and dirty talk in dialogue and longer scenes). It is
stored as `heat` in `content_limits`, only while Explicit mode is on and not the default, so older
limits and builds read unchanged. Its text, which asks for intimate scenes to be written in full
with no cutting away, no disclaimers and each character in their own voice, goes in the safety
layer of story turns only, after the themes and before the adults-only rule, which still ends it;
outlines and story maps do not get it. The sub-menu says in
one line that the model provider's own policies and filters still apply; a refused reply is shown
as any provider error. A change applies from the next turn, and restoring a restore point leaves
it as it is (the setting is in the campaign row, not the engine state a restore point keeps).

A build made with `--dart-define=AZERPG_EXPLICIT_MODE=false` (default on), such as a store build
that cannot allow explicit content (#251), has no sub-menu and plays a campaign that has Explicit
mode on with the default limits (fade to black, steer away) and its themes to avoid. An imported
campaign keeps Explicit mode on only on a device that has had the 18+ confirmation; otherwise it
is imported with it off, and the import message says so.

### House rules

Each campaign on the device can have house rules (#670, `client/lib/engine/src/house_rules.dart`):
the player's own rules as free text, such as "Never ask for a roll in social scenes", kept in its
row's `house_rules`, at most 2,000 characters. They work with every play style: D&D 5e and Story
(no dice).

- **In the prompt**: a "House rules" section right after the play style's rules, in the protected
  rules layer of every direct turn, and after the instructions of the request that decides whether
  an action needs a check. It says the house rules replace the standard rules wherever they
  conflict, and cannot change the content and safety rules, which follow in the safety layer. The
  text is the player's, so each line is sent as a list item with its whitespace run together: it
  cannot start a heading of its own. They are in the fixed text a provider caches (#532), since they
  rarely change.
- **Empty** house rules send nothing, so the prompt is exactly as before.
- **Where**: the new campaign page, under the play style, with Advanced features on, and the play
  screen's **House rules** button; a change applies from the next turn. The box shows about how many
  tokens they add, counted as the engine counts (#589). Simple mode shows neither (ADR-013).
- **Default**: the Campaign settings page (the defaults for new campaigns) has the same box, with
  Advanced features on. Its text, kept in the `default_house_rules` setting rather than the default
  prompt settings, fills the new campaign page's box; the player may edit or clear it there, and the
  campaign keeps its own copy. Changing the default never changes a campaign already made. An empty
  default is not saved, so nothing changes until one is set.
- **Carried**: exports, imports and backups carry them. Each restore point keeps the house rules its
  turn was played under, so Undo and a restore put them back. A change made after the last turn and
  not yet played is kept, so Regenerate plays the turn again under it.

They are not the campaign's **Instructions** (`custom_instructions`), which stay general guidance in
the campaign layer.

#### Engine rules (D&D 5e)

Text cannot change what the engine computes itself, so a D&D 5e campaign also has **Engine rules**
(#670, `client/lib/engine/src/engine_rules.dart`), each defaulting to the 5e rule. They are the rules
the engine applies to a check today (#565, #571):

| Rule | Default | Off or changed |
|---|---|---|
| Conditions give disadvantage | on: poisoned or frightened gives disadvantage on ability checks | no disadvantage from conditions |
| Conditions fail saves | on: paralyzed, petrified, stunned or unconscious fails Strength and Dexterity saving throws without a roll; the check shows what the conditions imply (incapacitated, prone, Speed 0) | no automatic save failures |
| Armor hinders Stealth | on: armor with stealth disadvantage gives it on Dexterity (Stealth) | no armor disadvantage |
| Exhaustion penalty | on: -2 per level on every check and saving throw | no exhaustion penalty |
| Long rest lowers exhaustion | on: finishing a long rest removes one level of exhaustion (the highest, if there are several) and the rest says so | a long rest leaves exhaustion alone |
| Advantage from the situation | on: the check decision may ask for advantage or disadvantage | the request leaves that line out, and any call is ignored |
| Check difficulty | as written: easy 10, moderate 15, hard 20, very hard 25 | -5 to +5 added to every target number |

- **Stored** in the campaign row's `engine_rules`, holding only the rules that differ from the
  default (`{"armor_stealth_disadvantage": false}`); a campaign on the 5e rules has no key. Unknown
  keys and values of the wrong type are ignored and the difficulty is kept within -5 to +5, so any
  stored value reads.
- **Shown**: a check made under a changed rule says so after its outcome, naming only the rules that
  changed that check: `Dexterity (Stealth) check: d20 9, ability +2 = 11 against 17. Failure. House
  rules: no armor disadvantage; DC +2.` The narrator's `[rules result]` carries the same line, and
  the turn's `rule_check` outcome keeps them in `house_rules`, so a loaded turn shows them again.
- **Where**: under the House rules box on the new campaign page (Advanced features on) and in the
  play screen's **House rules** dialog, for the D&D 5e play style only: Story (no dice) rolls
  nothing. A change applies from the next turn.
- **Carried**: exports, imports and backups carry them; restore points keep them with the house
  rules text, so Undo and a restore put them back, each on its own, and a change not yet played is
  kept.
- **Default** engine rules change nothing: the check-decision request, the check and its line are
  exactly as before.

Not settings yet: the 0 hit point rule (#567; death saves, #568, will bring the 0 hit point
options), the target numbers per difficulty (the difficulty change covers them), and rules the
engine does not compute, such as natural 20s and 1s, which are no part of a check in 5e. Later 5e
features add their own options here, such as rests (#569) and levelling (#572).

### Outlines on the device

`OutlineService` (`client/lib/services/outlines/outline_service.dart`) generates a campaign's
outline from a brief, a mode (guided, freeform or surprise me) and the numbers of acts, scenes
per act and beats per scene. An outline has 1 to 3 acts (#410); outlines saved earlier with more
acts still load and play. It saves the result in the local database as the campaign's next
outline version, a draft for the player to review.

In direct mode a model writes the outline. The system message holds the outline instructions,
the reply format, the campaign's places, its characters' cards (#411) and the campaign's content
boundaries and [content limits](#content-limits); the campaign, the brief and the constraints are
user content. The cards are the player character's, the primary NPC's and the other NPCs', up to
8, each as pruned JSON (`client/lib/engine/src/outline_cast.dart`): no images, bookkeeping,
greetings, dialogue examples, lorebooks or very long fields, and at most 3,000 characters per
card. When no character card can be read, the system message is as it was before. The model writes only text: the engine builds the acts, scenes and
beats, their IDs and links, and starts every beat as planned. A reply is refused
(`outline_invalid_reply`) and nothing is saved when it is not in the format, has the wrong number
of acts, scenes or beats, or repeats director notes in a player summary. Asking again can
succeed. The request is given the output tokens an outline of its size needs, even when the
campaign's limit for a turn is lower.

In offline mode the engine's template outline is saved. It needs no network, and its text does
not reflect the brief or the characters.

`OutlineService.review` records the player's decision on a draft. The latest version the player
accepted is the approved outline, the one the campaign is played by; a draft or a rejected
outline does not steer play. Accepting an outline starts it: its first planned beat becomes the
active beat.

The outline itself records where the campaign is. The active beat is the beat whose status is
`active`, and its scene names it in `active_beat_id`; the act and scene are the ones that hold
it. When no beat is active, the position is the first planned beat in story order (acts, then
their scenes, then their beats). There is no second record of the position, so it is saved,
exported and imported with the outline. Each direct turn's prompt carries the active scene and
beat, and the conversation screen shows the scene's title and the beat's objective above the
history.

A scene has stalled when four turns or more were played on its active beat without the beat
finishing (`client/lib/engine/src/stall.dart`). The turns counted are the saved turns whose time
is later than the beat's latest move to active, so the count follows a restore, and a turn saved
with no time is not counted. The conversation screen then shows a pacing suggestion under the
scene: the engine's own wording, which names the scene, the beat and the beat's objective and
never the director's notes. The suggestion is advice only. It sends nothing and changes nothing
in the outline, and the player can dismiss it; a dismissed suggestion stays away until play
reaches another beat or the screen is opened again. Offline turns never finish a beat, so in
offline mode every beat is offered the suggestion after four turns.

A snapshot keeps a campaign's latest outline version, and the approved outline as well when a
newer draft comes after it. So a restore puts the outline back where the kept turn left it:
beats that later turns finished are active or planned again. A snapshot taken before turns could
move an outline holds the latest version only, which was enough then: the approved outline did
not change between turns.

The player can also change an outline's shape (`client/lib/engine/src/outline_edits.dart`):

- **Split** adds a new planned beat after a beat. The beat itself stays as it is, and the new
  beat names it as its parent.
- **Replace** puts a new beat in a beat's place. The old beat is kept with the status
  `replaced`, and its last transition names the new beat. When the old beat was the active one,
  the new beat is active and play continues with it.
- **Move** swaps a planned beat with a planned neighbour in its scene.

A beat that is planned or active can be split or replaced. Only planned beats move, and only
past other planned beats, so the story already told stays in order; beats do not move between
scenes. A finished beat is history and cannot be changed. Each of these changes is saved as the
campaign's next outline version, with its source and reason in the change history, and the
version it was made from is kept. The new version has the review status of the one it was made
from: made from the outline in play, it is the outline in play, and play goes on from the same
beat (or from the new beat that replaced it). An edit to a beat's title and summary still
changes the version in place.

The outline review screen (`client/lib/screens/outline_review_page.dart`) is where the player
does this. It opens from a campaign's row in **Resume campaign** and from the play screen's
**Campaign outline** button.

- A campaign with no outline shows a form: the brief, the mode, and the numbers of acts, scenes
  in each act and beats in each scene.
- A campaign with an outline shows its newest version: its status, which version the campaign is
  played by, and each act, scene and beat with its objective and player summary. Director notes
  are shown only in [director mode](#director-mode).
- The player can edit a beat's title and summary, approve the outline, or regenerate. Each edit
  and approval is recorded in the outline's change history.
- Each beat that may be changed has a menu to split it, replace it, or move it earlier or later.
  The menu offers only what the engine allows for that beat. The result is shown as the new
  version, with a note that the earlier version is kept.
- Regenerating saves a new version and keeps the old ones. Approving a version while another is
  in play asks first, because play then continues from the first beat of the new outline.
- If the outline is gone when the player acts on it (a snapshot was restored, for example), the
  screen says so and shows what the campaign has now.

### Director mode

A campaign's outline and its NPC's state hold a director-only layer: the director notes of
scenes, beats and their possible outcomes, the NPC's private notes, and the memories,
relationship records and world facts hidden from the player. Director mode shows that layer.

- It is a setting of each campaign on this device, off by default
  (`client/lib/services/settings/director_mode_store.dart`). It is kept in the local database's
  settings under `director_mode:<campaign id>`, so it survives a restart.
- The outline review screen, the NPC state screen, the journal screen and the play screen's
  [Last prompt](#last-prompt) view each have a **Director mode** switch, which says what it
  reveals and that these are spoilers. The switch on any of them sets the same setting.
- With it on, the outline screen also shows the director notes of each scene and beat and of
  their possible outcomes, and the NPC state screen also shows the private notes and the hidden
  relationships, memories and world facts, and the journal also shows the director notes of
  each entry's scene and beat. Every such text is marked `Director only:`. The Last prompt view
  shows the prompt the latest story turn sent, under one `Director only:` note.
- With it off, both screens show what they did before, and the NPC state view holds no
  director-only text at all. The Last prompt view shows only the switch.
- It changes only what these screens, the play screen's Last prompt view included, show. A
  turn's prompt is the same either way: what the model is given as public never includes the
  director-only layer.
- It is not part of the campaign. An exported bundle does not carry it, so an imported
  campaign starts with director mode off.

### Last prompt

With Advanced features on, a campaign played in direct mode has a **Last prompt** action on the
play screen (#471): an icon on a wide window, under More on a narrow one. It stays enabled while
a turn plays. It opens a page with the prompt the latest story turn of this play session sent to
the model.

- With the campaign's [director mode](#director-mode) off, the page shows only the director mode
  switch. The prompt can name hidden places and holds the engine's own layer, so it is a spoiler.
- With it on, the page shows the total ("About N tokens in M messages") and each message, by
  number and role, with its layers (`[engine]`, `[scene]`, `[Story so far]`, `[Recent turns]` and
  so on). Each message and layer has an approximate token count: characters / 4.
- **Copy prompt** puts the exact prompt text on the clipboard, as `<system>` and `<user>`
  blocks.
- The prompt is held only in the play screen's memory. It is never saved, cached, exported,
  logged or put in a crash report, and it is gone when the play screen closes. A failed or
  cancelled turn keeps the prompt it sent; only the next story prompt replaces it.
- It is the narration prompt only: the request that asks whether an action needs a check is
  not shown. An opening is a story prompt too: a generated one, and a card greeting the model
  rewrites (#477). A turn replayed from storage and an offline turn send no prompt, so they leave
  the view as it was. Offline mode has no Last prompt action.

### Story text size

The play screen's **Text size** button, at the start of the input row, opens a small panel to
make the story text larger or smaller (#418).

- It scales the story text only: the transcript (narration, player turns, the narration being
  streamed, check results, continuity warnings and the empty-state lines) and the input line.
  The app bar, the header rows (recap, place, scene, character status, pacing suggestion), the
  check summaries and `Status:` line under the transcript, the banners and the panel itself
  keep their size.
- The sizes are 80, 90, 100, 110, 125, 150, 175 and 200 percent. The panel has **Smaller
  text**, the size now, **Larger text** and **Reset** (back to 100%). It stays open while the
  size changes, so the text can be watched as it changes.
- It stacks with the system text size: at system 200% and story 150%, story text is shown at
  300%. A non-linear system scale (Android 14 and later) keeps its shape.
- It is one setting of this device, used by every campaign. It is kept in the local database's
  settings under `story_text_size`, so it survives a restart
  (`client/lib/services/settings/story_text_size_store.dart`). It is not part of any campaign:
  a campaign export does not carry it (a full backup does, #560), and deleting a campaign keeps
  it.
- On desktop, Ctrl + (or Ctrl =, or Ctrl and numpad +) makes the text larger, Ctrl − (or numpad
  −) smaller, and Ctrl 0 (or numpad 0) resets it. The shortcuts also work while the input line
  has focus, and type nothing into it. They do nothing while a dialog or another screen is on
  top of the play screen.
- Each change is announced to screen readers ("Text size 125%"), also at the smallest or
  largest size. On Android the panel's size readout is a live region instead, because Android
  has deprecated announcement events; a hardware-keyboard shortcut with the panel closed is not
  spoken there.

### Read aloud

Narration can be read aloud in one of the device's own voices (#769), through `flutter_tts`.
It needs no key and costs nothing. It works offline, and the story text never leaves the device.

- **Play button.** Each finished narration has a speaker button, labelled **Read aloud**. It turns
  into a stop button, **Stop reading**, while the passage is read. Under the latest narration
  it sits beside Regenerate and Undo. The reply being streamed has none. Only one passage is
  read at a time: starting another stops the first. The button is not part of the selectable
  story text.
- **What is read.** The narration without its markup: the roleplay asterisks (#745), heading
  marks, list bullets, quote marks, links (their text is kept) and backticks
  (`client/lib/services/speech/speech_text.dart`). Dialogue quotes and parentheses are kept. The
  text is read in pieces of at most 3,500 characters, cut between sentences, because Android
  rejects a request over 4,000.
- **Stops.** Reading stops on sending a turn, Retry, Regenerate, Undo and leaving the play screen.
- **Read-aloud settings** (in More, or an icon in the app bar when there is room) has:
  - the voice: **Device default**, or one of the device's voices in the app's language;
  - the speed: 0.75×, 1.0×, 1.25× or 1.5×;
  - **Read new replies aloud** (off by default), which reads each reply once it has finished.
    It never reads a failed, timed-out or cancelled turn, and reads nothing while a screen
    reader is on, which announces the reply itself. Turning it off stops reading;
  - **Try it**.
- **Story voices (#772).** Opened from a play screen whose story has NPCs, the settings add a
  **Story voices** section: a row for the narrator and one for each NPC, each **Automatic** or a
  voice of the provider in use, with **Try it** per row and **All automatic**. A reply is read in
  more than one voice: narration by the narrator, each NPC's quoted lines by that NPC, using the
  hidden speaker tags the story model writes (ADR-022). A line that cannot be attributed, and the
  player's own lines, are read by the narrator, and a model that does not write the tags (some
  smaller ones) gives a reply read mostly by the narrator. Voices are picked automatically, spread
  apart, and repeat when there are fewer voices than speakers; then a warning says so and points
  to the cloud voices. The player's choices (not the automatic picks) are kept per story and per
  provider in the campaign (`read_aloud_voices`), so they travel with an export or a copy
  (bundle format 13). With one voice everything is read in it. The existing **Voice** control stays
  the narrator's voice unless the Narrator row chooses another.
- **Where the settings are kept.** They are settings of this device, used by every campaign, in
  the local database's settings: `read_aloud_voice`, `read_aloud_speed` (a percent) and
  `read_aloud_auto`. A full backup (#560) carries the speed and the toggle, not the voice, since
  voices differ from one device to another.
- **Platforms:**
  - **Android:** the installed speech engine (Google's, Samsung's, ...). The manifest declares the
    `TTS_SERVICE` query, so Android 11 and later let the app find it.
  - **Windows:** the Windows speech voices. On a Windows 11 PC these are Microsoft David, Zira and
    Mark; the Narrator "Natural" voices are not offered to apps. Choosing **Device default** after
    another voice takes effect at the next start, as `flutter_tts` cannot reset the voice on
    Windows.
  - **Linux:** `flutter_tts` has no Linux support, so read-aloud is hidden.
  - On any device with no engine or no voice it is hidden too.
- **When the engine doesn't report the end.** The play screen does not wait on the engine
  alone: on Windows the end of speech is sometimes reported late or not at all. Each piece also
  ends at a safety timeout (twice its expected length at 150 words a minute, plus 5 seconds),
  and an engine error ends the passage. So the button never stays on Stop.

#### Cloud voices (#770)

Narration can be read in a cloud voice from Gemini or ElevenLabs, with a key the player brings
([ADR-021](decisions/ADR-021-cloud-text-to-speech.md)). Device voices stay the default.

- **Keys.** The Gemini voice uses the Google AI Studio key from the Providers page. ElevenLabs has
  its own line and page there (key stored as `elevenlabs`; no Test key, since **Try it** is
  the test, and no Use for stories). Keys are in secure storage, are never in exports or backups,
  and are sent only to their own provider.
- **Read-aloud settings** gain **Voice provider** (Device, Gemini, ElevenLabs) and a voice list:
  Gemini's 30 voices (default Kore) or the account's ElevenLabs voices. Choosing a provider
  without a key shows a link to the Providers page and changes nothing. The first choice shows what
  is sent and to whom (the passage text; the player's account is billed) and needs a confirmation,
  asked again if the destination changes. A saved choice that has lost its key or confirmation
  shows "Not ready" and reads with the device voice, so **Read new replies aloud** sends nothing
  until confirmed.
- **Play button.** The same button; a small spinner and "Loading voice, tap to stop" show until
  the audio begins. A failed request ends the passage, shows a message with **Use device voice**
  (in a snackbar, or under **Try it**), and reads that passage once in the device voice.
- **Cache.** Cloud clips use the cache described below (unchanged location). A replay makes no new
  request. The speed is applied by the player, so a speed change makes none either. Deleting a
  campaign deletes its clips.
- **Not in exports or backups:** the clips, the keys and the three new settings
  (`read_aloud_provider`, `read_aloud_cloud_voices`, `read_aloud_cloud_confirmed`).
- **Cost.** One request per piece (at most 3,500 characters), no retry, a 60 second limit. Gemini
  Flash TTS prices double on 2027-01-01.

#### Your own speech server (#815)

Narration can be read by a speech server you run, such as Kokoro-FastAPI or Orpheus-FastAPI, or
any server that answers the OpenAI-style `POST <address>/audio/speech`. The profile is kept apart
from the story provider: its own address, key, model and voice. Plan:
[issue-815](plans/issue-815-speech-server.md).

- **Set up.** In Read-aloud settings, choose **Speech server** and fill in:
  - **Server address**, the base address, usually ending in `/v1`. The app adds `/audio/speech`
    once. The form shows the exact address the text is sent to.
  - **Key (optional)**, saved in secure storage as its own entry (`speech-server`), sent only as
    `Authorization: Bearer` to that address. Leave it empty if the server needs none. The story
    provider's key is never sent here.
  - **Model** and **Voice**, typed by hand. **Find voices** and **Find models** can fill them in,
    but only after you save and confirm the address. They never mark the profile as working; if
    they fail, typing still works.
- **Consent.** Saving asks once which address gets the text. It asks again for another host, port,
  scheme or path. **Try it** counts as sending. The app cannot know who runs an address or whether
  it keeps the text, so it says so, also for `localhost`. Until you confirm, **Read new replies
  aloud** and **Try it** send nothing and read with the device voice (or not at all if there is
  none).
- **What is sent.** One request per sentence, in order, with `model`, `input`, `voice` and
  `response_format: "wav"`. The reply must be WAV; the bytes are checked before they are kept or
  played. Speed is applied by the player. Clips are cached like cloud clips, so a replay makes no
  request. The first request is short (a long first sentence is cut at a comma or space within 160
  characters), so audio starts sooner.
- **Buffering (#816).** While a sentence plays, the next one is requested, one clip ahead and no
  more. A sentence is never requested twice: if its clip is late, the play button shows
  **Buffering** and waits for the request already made. **Stop** cancels the request on the server
  where the server allows it (the connection is closed; a server may finish a request it already
  accepted) and drops any clip that arrives afterwards. If the next clip fails, the current one
  finishes first and nothing is retried automatically.
- **Failures.** Each of these shows a message, leaves nothing in the cache and ends the passage at
  that sentence: a bad address, HTTP 401 or 403, 404 or 405, 400, 429 or 5xx, HTTP 200 with a JSON
  error, empty or invalid audio, no connection, no answer in time. Nothing logs the key, the
  response or the story text. The message offers **Retry** (reads on from that sentence; earlier
  sentences are not read again), **Use device voice** (reads only what was left, with a device
  voice) and, by dismissing it, **Stop**.
- **Benchmark.** `flutter test test/read_aloud_benchmark_test.dart` checks a numbered fixture of
  8,000 to 10,000 tokens (estimated as characters / 4) through the service. With
  `AZERPG_BENCH_URL`, `AZERPG_BENCH_MODEL` and `AZERPG_BENCH_VOICE` set it also runs the fixture
  against a real server and prints the startup delay, longest audible gap, real-time factor,
  memory and cache growth. If the real-time factor is above 1, one clip ahead is not enough.
- **No device voice.** The settings show anyway, and the speech server can read by itself. An
  unreachable server never hides an installed device voice.
- **Not in exports or backups:** the profile (`read_aloud_speech_server`), the choice
  (`read_aloud_provider = server`), its confirmation and the key.

Addresses, by platform:

- **Windows.** The server on the same PC is `http://127.0.0.1:<port>/v1`, for example Kokoro-FastAPI
  `http://127.0.0.1:8880/v1` and Orpheus-FastAPI `http://127.0.0.1:5005/v1` (the ports and voices
  of the #812 trial: Kokoro voice `af_heart`, Orpheus voice `tara`). Bind the server to
  `127.0.0.1`, not `0.0.0.0`: neither server has a key by default. Orpheus can take over three
  minutes for its first clip and ignores `model`, `speed` and a bad voice name.
- **Android.** **Not supported yet.** `localhost` and `127.0.0.1` on a phone are the phone, not
  your PC. A server on your computer needs its LAN address, for example `http://192.168.1.20:8880/v1`,
  and the server has to listen on it. Android may refuse plain `http`; the app does not change the
  manifest, and ADR-014 found that Dart's HTTP client does not follow Android's cleartext rule, but
  that is untested with a speech server on a phone. Use `https`, and a key, for anything beyond your
  own machine. Android support is claimed only after a phone has played from a reachable,
  authenticated private address.
- **Which servers work.** Only servers that have been tried are named in the release notes, with
  their version. Others may work; none is claimed.

#### On-device voice (#898)

Narration can be read by **Kokoro**, a voice that runs on the device itself, on Android and
Windows ([ADR-023](decisions/ADR-023-on-device-kokoro.md), plan:
[issue-898](plans/issue-898-on-device-kokoro.md)). It needs no server, key or account, and the
story text never leaves the device. Device voices stay the default.

- **Set up.** In Read-aloud settings, choose **Kokoro (on this device)** in the **Voice provider**
  list. The panel shows the size (about 148 MB to download and to keep), says that nothing else
  has to be installed, and on Android on mobile data warns that the download uses data. **Download**
  fetches the files. The choice is saved only once they are installed. **Cancel** stops a download
  and removes what it wrote. **Remove voice** (after a confirm) deletes the files and goes back to
  the device voices.
- **Voices.** 28 English voices, American then British, default `af_heart`. The voice list shows
  once the voice is installed.
- **Who can use it.** A device with at least 4 GB of memory and free space for the download plus 50
  MB. Otherwise the panel says why, and nothing is downloaded.
- **Where the files are.** `voices/kokoro-v1_0-int8/` under the app's support folder
  (`%APPDATA%\io.github.mthous72\AzeRPG` on Windows, which the uninstaller keeps; the app's files
  folder on Android). `installed.json` is written last, so a folder without it is never used, and
  every file is checked against a fixed size and SHA-256 at install. At start-up only the marker
  and the sizes are checked; a damaged install says **Install again**.
- **What is downloaded.** Six files from the sherpa-onnx maintainer's Hugging Face repository at a
  pinned commit. Only those addresses are asked for, nothing else is sent, and a file that does not
  match is deleted.
- **How it reads.** Kokoro makes the audio on this device first, then plays it, so a passage
  starts after a wait that can be about as long as the passage itself, or longer on a slower
  device. The read-aloud button shows a progress ring and "Preparing voice (2 of 5 sentences), tap
  to stop"; a tap stops at once. A reply longer than 1,000 characters is read piece by piece, each
  with its own wait. Each piece is cached, so a replay is instant. Numbers, dice (`2d6+3`), times
  and game abbreviations are spoken as words, and names the dictionary lacks get a generated
  pronunciation.
- **Leaving.** Leaving the play screen stops reading and frees the model's memory. Putting the app
  in the background pauses the work, and the 90 second stall limit does not count that time.
- **Failure.** A failed or stalled passage ends, skips nothing, caches nothing, and offers **Use
  device voice**. If the last model load never finished (the system may have ended the app for
  memory), the app says so once and goes back to the device voices; the voice stays installed.
- **Not in exports or backups:** the files, the provider choice (`kokoro`) and the voice
  (`read_aloud_kokoro_voice`).
- **Cost to everyone.** The engine's native libraries are in every build, opted in or not:
  `sherpa-onnx-c-api.dll` and `onnxruntime.dll` on Windows, and one set per ABI on Android
  (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
- **Check before release.** `pwsh tools/check_kokoro_voice.ps1` downloads each file and compares its
  size and SHA-256 with the manifest.

#### Returned audio clips (groundwork)

A clip player and a disk cache are in place for voices that return audio rather than speaking
on the device (#813, [ADR-020](decisions/ADR-020-audio-clip-player.md)). Cloud voices (#770,
above) and the speech server (#815, above) make clips. Device voices are unchanged.

- **Player:** `just_audio`, using ExoPlayer on Android and the Windows media player through
  `just_audio_windows` (`client/lib/services/speech/clip_player.dart`). Clips are always played
  from a file. Linux has no clip player.
- **Checks:** a returned WAV is checked before it is kept or played. Empty data, data cut short,
  data that is not audio, and encodings other than PCM or float are rejected. A WAV with
  placeholder lengths in its header, as Kokoro-FastAPI streams it, is accepted. Its header is
  rewritten with the true lengths, and its duration comes from the byte count. A clip that fails
  ends the passage; no text is skipped.
- **Cache:** `speech_clips` in the app's cache folder. That is `%LOCALAPPDATA%\<company>\<app>`
  on Windows and the app's cache directory on Android, which Android may clear.
  - Each clip is kept by an opaque key built from the campaign, the spoken text, the speech
    profile and its revision, the model, the voice, the synthesis settings and the format. The
    key holds no API key and no volume.
  - The cache holds at most 200 MB. The least recently used clips go first.
  - A clip is written to a temporary file and moved into place only if nothing removed it
    meanwhile.
  - Deleting a campaign deletes its clips.
- **Not in exports or backups:** the cache is not in the database, so campaign exports, full
  backups and Android auto backup never include it.
- **Timing:** while a clip is being prepared it has its own limit (2 minutes), and running out
  fails the passage. The safety timeout starts only when the audio does: one and a half times the
  clip's length, plus 5 seconds.

### Finding memories by meaning (#1088)

**Settings > Memory**, or **Tools > Memory model** on the home screen, offers an optional model that lets the story find a memory when the player
uses other words for it ([ADR-025](decisions/ADR-025-on-device-memory-model.md)). On Windows and
Android, on a device with at least 4 GB of memory. The download is 105 MB, can be cancelled,
turned off and removed, and is kept in `models/` under the app's support folder. Story text never
leaves the device. Without it, or if it fails, memory works by matching words, as before. Where it
can be used and is not downloaded, a banner at the bottom of the home screen says so until the
player answers it.

### Advanced features

**Settings › Advanced features**, a checkbox on the home screen, turns the app's advanced features
on or off (#430, [ADR-013](decisions/ADR-013-simple-mode.md)). Off, the app is simple mode:
import your cards and play. On, it is the full app.

- It is off by default, on a new install and also after an upgrade from a build without it.
  The item is in the Tools menu either way, ticked when it is on.
- It is one setting of this device, used by every campaign. It is kept in the local database's
  settings under `advanced_features`, so it survives a restart
  (`client/lib/services/settings/advanced_features_store.dart`). It is not part of any
  campaign: an exported bundle does not carry it, and deleting a campaign keeps it.
- If it cannot be saved, the change still applies until the app closes, and the home says so.
- **Start-up (#789, #936).** The app opens in the mode used last, Simple on a first install; the
  Simple / Advanced screen is gone (#936). **Settings › Start-up mode** (**Same as last time**,
  **Always Simple**, **Always Advanced**) changes it; the setting is `startup_mode` in the same
  settings, with the same rules (`client/lib/services/settings/startup_mode_store.dart`).
  Unreadable, it is the mode used last.
- **Starter quests (#936).** On a first install (no campaign, and the chooser never shown), after
  the key step, a screen offers **A D&D adventure** (*The Lantern Road*: a level 1 fighter with a
  full SRD sheet, and one NPC), **A relationship story** (*Harbour Lights*: Story (no dice), starts
  at Strangers, romance allowed, Explicit mode off for the campaign) or **Skip**. One tap makes
  an ordinary campaign. The chooser is remembered under the device setting `starter_quests_shown`
  and stays under **Tools › Starter quests**. The content is
  `client/assets/starter_quests/starter_quests.json`.
- It changes only what the screens show. Every turn saves the same memory either way, and
  turning it on shows everything saved while it was off. The play screen (#431), creation
  (#432, #433), the key step (#434), the home and the campaign list (#435) and the Campaign NPCs
  screen (#436) are simple.
- **The home.** Off, it shows **New campaign** and **Continue** on the closed books. **Tools**
  holds **Providers**, **Back up everything**, **Restore from backup** (#560, in both modes; see
  [Backup and restore](#backup-and-restore)), **Credits and licenses** and **Advanced features**. **Campaign
  settings**, **Crash reports** and **Turn events** are hidden. Credits and licenses shows in both
  modes, because the SRD 5.2.1 CC-BY and the font licenses require attribution. On, the home is
  **New campaign**, **Resume campaign**, **Campaign settings** and **Providers**, with
  **Providers**, **Crash reports**, **Turn events** and **Credits and licenses** under **Tools**
  (#435, #449).
- **Continue.** Off, the campaign list is titled **Continue**: tap a campaign to play it, open
  its **Edit characters** (#515), or **Delete** it (it asks first, without suggesting export). **Refresh campaigns** stays. Import,
  **Export all campaigns**, and each campaign's Export, Outline, Journal and **Restore snapshot**
  are hidden (#435).
- **The play screen.** Off, it shows the story, the input row with **Text size** and **Send**,
  **Recap** and **Characters** (icons at every window width, #514, with **Edit** on each
  character, #515), **Cancel**, the pacing
  suggestion, check results in the story, and the banners that
  say play needs OpenRouter or a turn failed (with **Retry** and **Dismiss**). **Dismiss** on a
  failed turn checks whether it was saved; if not, it drops it and puts the action back in the
  input row (#509). **Campaign NPCs** and **Reload campaign** are under **More actions** at every window width. A thin progress bar
  shows while a turn plays, in place of the `Status:` line. The session cost, place, scene and
  objective, character status, turn outcomes, continuity warnings and the Outline, NPC state,
  Play style, Content limits, Model, Journal, Places and Map buttons are hidden; they are still
  worked out and saved each turn.
- **The character step.** Off, setting up a new character only imports a card (#433). The file
  picker opens as the page appears; cancelling it goes back. A card that can be used shows a short
  review: its portrait when the file is a PNG, its name and the first four lines of its
  description, with **Use this character** and **Choose another**. A card that cannot be used
  shows one sentence and **Choose another**:
  - `This file is too large to be a character card (limit 20 MB).`
  - `This file cannot be read as a character card.`
  - `This card has no name, so it cannot be used.`
  - `This card has errors that stop it from being used.`

  A card with a lorebook or a `# Locations` section is followed by a short lorebook screen: one
  dense row per entry, its name and **Place** / **Lore** / **Skip**, places listed first, then
  lore, then skipped entries, **Show places from the start**, **Skip** and **Keep** (#356, #474).
  The review then says what was kept, such as `2 places and 4 lore entries from the lorebook.
  Places are hidden until the story reveals them.`

  **Randomize**, **Generate with LLM**, **Suggest fixes**, the sheet builder, the card form and
  the diagnostics, provenance and preserved-data panels are hidden. **Use this character** saves
  the card exactly as the full app does, with its provenance and preserved data; the portrait is
  shown for the review only and is not saved. Editing a saved character keeps the full editor.
- **Campaign NPCs.** Off, the screen lists the campaign's other NPCs, each with its name, status
  line, **Edit** (#515) and **Remove** (#551, which asks `Remove <name>?` first), and one **Add NPC
  card** button (#436). It opens the import-only
  character step at once; **Use this character** adds the NPC to the campaign, and the next turn's
  prompt includes it. A campaign has at most 6 NPCs here, counting the main NPC: at 6 the button
  is disabled with `A campaign can have at most 6 NPCs.` A card whose name the player character,
  the main NPC or another NPC already has, without regard to case, is refused with
  `Another character is already called <name>. Choose a different card.` The card stays in the
  device library. An NPC added to a campaign with no main NPC joins the others; it is never made
  the main NPC. The main NPC is not listed, so it cannot be removed. Removing an NPC keeps its
  character on the device. Picking saved NPCs is hidden.

### Backup and restore

**Tools › Back up everything** (#560), on the home in both modes, saves one file with every
campaign, every library character and the settings worth keeping: the default campaign settings
and default models, custom providers, theme, story text size, and read-aloud speed and toggle.
Provider keys are never in
it. **Tools › Restore from backup** imports such a file: on a new install everything goes in as it
was; a campaign already on the device asks Merge, Keep both or Replace, as Import does. It then
says "Add your provider keys on the Providers page." The format is in
[portable-bundle.md](architecture/portable-bundle.md#full-backup-format-10).

- Make a backup before replacing or resetting a device, and keep the file somewhere other than
  the device (a USB drive, cloud storage).
- **Android also has its own automatic backup** (#251) of the campaign database to the player's
  Google account, restored when the app is installed again. It runs only when Google backup is
  turned on in the phone's settings, and Android stops backing up an app's data above **25 MB**
  without saying so, which a few long campaigns reach. Windows and Linux have no automatic
  backup. Back up everything works on every platform and has no 25 MB limit; its limit is the
  64 MB a file can have to be imported, and it keeps each campaign's latest 25 restore points,
  as an export does.

### Places and lore from character cards (#356, #474)

Character cards often describe places. A Chara Card v2 or v3 card, as JSON or embedded in a PNG,
may carry a lorebook (`data.character_book`); the importer keeps it whole with the character, as
before, and now also reads its entries. A Markdown card may have a `# Locations` (or `# Places`)
section, kept as written:

```
# Locations
- Ashford Market: A square of stalls under striped awnings. (also: the market, Ashford Square)
- The Drowned Chapel: Half sunk in the marsh.
  Bells are heard at low tide.
- Saltgate Road
```

Each list item is a place: the text before the first `:` is its name, the rest its description,
and a trailing `(also: a, b)` gives other names. A line that is not a list item continues the
previous item's description.

- **Limits.** At most 100 entries are read; later ones are skipped. An entry's name is its
  `name`, else its `comment`, else its first keyword. At most 8 keywords are kept, as the place's
  other names; a keyword written as a regular expression (`/…/`) or equal to the name is left
  out. Names and keywords are cut to 200 characters and content to 2000. Lines starting with `@@`
  (v3 decorators) are removed. Disabled entries and entries with no name are not reviewed.
- **Diagnostics.** Skipped entries are one warning, such as
  `2 lorebook entries were skipped: 1 disabled, 1 without a name.` (field
  `character.lorebook`), shortened entries another (`3 lorebook entries were shortened to fit.`),
  and a lorebook that is not an object with entries is `The card's lorebook could not be read.`
  As with any diagnostic, the card is marked `needs_review`; none of them blocks saving.
- **The review.** Right after a card with reviewable entries is picked, in the full editor and in
  the simple-mode character step, the player sets each entry to **Place**, **Lore** or **Skip**
  in `<name>'s lorebook`. A place goes on the map; lore is what the character knows, which the
  story gets when its keywords come up, without showing it to the player (#474). **Skip** (the
  dialog's button) keeps nothing; **Keep** keeps every entry as set. The full editor lists each
  entry with its keywords, the start of its content and `Always known` for an entry the card marks
  `constant`; simple mode lists names only, places first, then lore, then skipped entries.
  Skipped and shortened counts are shown above the list.
- **Starting choices.** In direct mode one request to the provider and model chosen for
  character cards (the default campaign settings' choice; from the Campaign NPCs screen, the
  campaign's) sorts the entries into place, lore or skip: a place is somewhere one could be or
  travel to, lore anything else the story could use (people, factions, items, events, history,
  customs), and skip an entry that is not about the story's world, such as instructions to the
  writer. It sends the character's name and, for each entry, its name, its keywords and the first
  300 characters of its content. An entry the reply leaves out, or gives an unknown choice, is
  lore. If the request fails, the screen says `Could not sort the entries. Choose them yourself.`
  and the offline choices are used. Offline no request is made: every entry starts as lore,
  except a Markdown card's locations, which start as places.
- **Show places from the start.** Off by default: each place is hidden from the player until the
  story reveals it, as places from play are (#346). On, the places are on the player's list and
  map from the first turn. It does not apply to lore: lore stays hidden either way, except
  entries the card marks as always known.
- **Kept with the character.** The chosen places and lore are saved in the character as
  `extensions.lorebook_review` (`places` and `lore`); choosing them does not mark the card
  repaired. A review saved before #474 has no `lore`; when it is opened again, its entries that
  are not places start as lore.
- **Copied into campaigns.** A new campaign gets the places of its player character, primary NPC
  and other NPCs, in that order, in the same write as the campaign. An NPC added later from the
  Campaign NPCs screen brings its places in the same write. Each new place has source `card`, kind
  other, heard of, no parent or routes. `{{char}}` becomes the owning character's name and
  `{{user}}` the player character's. A place whose name or other name matches a place the
  campaign already has, hidden or not, adds only its new other names; the campaign's place keeps
  its name, description, visibility and source. An other name another place has is left out.
  Places are never removed from a campaign by a later review.
- **Lore in campaigns (#474).** The lore entries are copied with the places, in the same write.
  Each becomes a world fact whose text is `<entry name>: <content>` (macros filled as for places,
  cut to 2000 characters), status known, with the entry's name, keywords and owning character
  kept on the fact. It is director-only, so the player does not see it; an entry the card marks
  `constant` is player-visible and pinned (#487), so it is in every prompt while it is among the
  6 latest pins. Copying the same character's review again updates its lore facts by entry name
  (text and keywords; their visibility and pin are kept, and a player's unpin stands). Another
  character's entry of the same name, or a fact the campaign already states, is left as it is.
  Setting an entry to Skip or Place later never removes its lore fact.
- **Lore in the prompt.** A lore fact is in play on a turn when the action or the last two turns
  name its entry or one of its keywords (whole words, any case), or name a character or place in
  play that its text mentions (#472), and stays for a few turns after, as other facts do (#473).
  A visible lore fact then goes in the usual known-facts tiers. A hidden one goes only into the
  engine's protected instructions, after the hidden pinned facts, under `Facts the player does not
  know yet, about what this turn names or about the primary NPC: ...`, one flattened line each, at most 6 a prompt shared
  with the other hidden facts the turn names (#522; in play before sticky, newest first); a hidden
  lore fact that is pinned is sent with the pinned facts instead. Nothing else of a lorebook is used: secondary keys, regular
  expression keys, order, position, depth, probability, recursion, scan depth and token budget
  are ignored.
- **Earlier imports.** The card details have a **Lorebook** section with a places line
  (`No places chosen yet.` or the places kept, such as `2 places: Ashford Market, The Drowned
  Chapel (hidden until found)`) and a lore line (`No lore chosen yet.` or such as `4 lore entries:
  Captain Ilsa Brand, The Tidewardens, Saltgate Road, …`), with **Review lorebook**, which reopens
  the review with the kept choices and makes no request. From the Campaign NPCs screen, **Edit**,
  **Review lorebook** and **Save character** copy a changed review into that campaign. Existing
  campaigns get nothing otherwise.

### NPC state on the device

The NPC state screen (`client/lib/screens/npc_state_page.dart`) shows what the player may know
of the campaign's primary NPC. It opens from the play screen's **NPC state** button, in offline
and direct mode, and reads the local database each time it opens
(`client/lib/services/npc_state/npc_state_service.dart`).

- It shows the NPC's goals, knowledge, emotions and relationships, and the memories,
  relationship records and world facts whose visibility is `player`. These are the same parts
  of the state a direct turn's prompt gives the model as public, though the prompt lists at most
  8 of the memories (see [Turns on the device](#turns-on-the-device)) and the screen lists them
  all.
- It also shows the campaign facts that belong to the NPC (see
  [Turns on the device](#turns-on-the-device)): its memories, its relationships, named after the
  other character, and the campaign's world facts, with the same rules for what only director
  mode shows.
- It shows the NPC's private notes, an entry whose visibility is `director`, or a world fact
  whose status is `private` only in [director mode](#director-mode).
- Each campaign fact it lists has a **Pin** / **Unpin** button (#487); a hidden one only in
  director mode, where it is listed. A pinned fact ends with "· pinned" when every prompt sends
  it, or "· pinned, not sent (over the limit of 6)" when 6 more recently pinned facts are sent,
  and a line under the NPC's name counts how many pinned facts are sent. The player's unpin
  stands: a later turn proposing the fact pinned does not pin it again. Entries of the NPC's own
  state are not campaign facts and have no button. Known limit: only the facts this screen lists
  can be pinned by hand, so the player character's and other NPCs' memories, relationships whose
  subject is not the primary NPC, and every fact of a campaign with no primary NPC cannot be
  pinned from the app yet.
- Emotions and relationships are scores from -1.0 to 1.0, shown signed with a bar.
- An NPC with no recorded state shows a note saying so. Only direct turns change the state: an
  offline turn carries no proposals.
- A campaign whose stored state cannot be read (`campaign_invalid`) or that is not on the
  device (`campaign_not_found`) shows a message and a **Try again** button.

### Other NPCs on the device

A campaign kept on the device may have up to 6 other NPCs besides its primary NPC. The play
screen's **Campaign NPCs** button opens them (`client/lib/screens/campaign_cast_page.dart`), in
offline and direct mode.

- With [Advanced features](#advanced-features) on, the player adds a saved NPC from the device's
  characters, or creates a new one with the character editor, and edits or removes one there.
  Off, the screen lists them, edits one, and adds NPC cards, up to 6 NPCs counting the main NPC
  (#436). An edit changes only this campaign's copy of the NPC (#515, see
  [Editing a campaign's characters](#editing-a-campaigns-characters)): the saved character and
  every other campaign that has the NPC are left as they were. Removing one keeps the
  character, its copy, and what the campaign recorded about them, in case they join again.
- An NPC cannot join when another of the campaign's characters has the same name, without
  regard to case, so a proposal that names one names only one.
- The campaign row lists them in `additional_npc_ids`
  (`client/lib/services/campaigns/campaign_cast_service.dart`). A snapshot restore keeps the
  current list: it is the campaign's set-up, not the state of its story.
- A direct turn's prompt has a section on them in the scene context
  (`client/lib/engine/src/campaign_cast.dart`). An NPC the active scene or beat names, by name or
  alias as a whole word, comes first and is described with their description, aliases,
  personality and goals; the others get their name and a short description.
- A turn may change their hit points and conditions, naming them by name in a
  `mechanical_change` proposal, and record their memories and relationships. Their hit points
  start from their card like the two main characters', and the play screen shows their status
  line when they are hurt or have a condition. `npc_state` proposals still change only the
  primary NPC, so other NPCs have no goals, emotions or knowledge of their own beyond their card.

### Characters on the play screen

The play screen's **Characters** button (#514) shows the sheets of the campaign's characters,
read-only (`client/lib/screens/widgets/characters_view.dart`,
`client/lib/services/campaigns/campaign_characters_service.dart`).

- **Order.** The player character, then the primary NPC (when the campaign has one), then the
  other NPCs in the campaign's order. A character no longer on the device is left out.
- **What a sheet shows.** A character with a fifth edition sheet shows its level, species, class
  and subclass; hit points, armor class, speed, proficiency bonus, initiative and hit dice; its
  conditions; ability scores with modifiers; saving throws and all 18 skills with their bonuses,
  the proficient ones marked; spellcasting (save DC, attack bonus, slots, cantrips and spells by
  level, marked when not prepared); class and subclass features by level, species traits and
  the origin feat; equipment, equipped first, with each weapon's damage dice, type and
  properties (no attack bonus: the sheet does not model weapon attacks), and gold;
  proficiencies; other resources; and the card's description, personality and goals last.
- **Story values.** The engine changes only current hit points and conditions, so those come
  from what the campaign's turns recorded, once a turn has changed the character. Before that,
  hit points show the sheet's maximum and there are no conditions. Every other number comes from
  the sheet.
- **Cards without a sheet** show their text first (description, personality, goals), then
  whatever numbers the card's or the story's mechanical state holds. When a sheet names a
  class, species or background the rules do not have, or the bundled rules cannot be read, the
  character shows a note saying why its numbers are missing, with the same fallback.
- **Where it opens.** Below 1120 px wide it opens as a bottom sheet over the story, up to 90%
  of the height, with **Close**. From 1120 px it docks as a 360 px panel at the right of the
  story and stays open across turns until it is closed. Either way the typed action and the
  story's scroll position are kept.
- **App bar.** With [Advanced features](#advanced-features) on it comes right after **Recap**.
  On a narrow window (below 720 px) **Recap**, **Characters** and **Journal** are icons, and
  **Map** moved under **More actions**, beside **Places**, so the bar keeps four buttons. Off,
  **Characters** is an icon next to **Recap** at every width.
- **While a turn plays** it stays enabled, like Recap: it only reads.
- **Offline.** It reads only rows on the device and the bundled SRD rules, so it works in
  offline and direct mode, with no network.
- **Refresh.** When a turn ends, a view that has been opened reloads, so new hit points and
  conditions show without reopening it. It also reloads after **Campaign NPCs** closes and after
  an edit.
- **Story (no dice) campaigns** show the sheet's numbers but not the story's hit points or conditions,
  with a note that the campaign is played without game mechanics.
- The sheets are read-only. Each character's **Edit** button opens the editor (#515, below).

### Editing a campaign's characters

The player edits a campaign's characters (the player character, the main NPC and each other NPC)
with the same editor as character creation: the card text and the fifth edition sheet, with the
same checks (`client/lib/screens/campaign_character_editing.dart`,
`client/lib/services/campaigns/campaign_cards.dart`).

- **Where.** The **Edit** button in each character's header in **Characters** on the play screen;
  **Edit characters** on each campaign in **Resume campaign**, which lists the campaign's
  characters with their sheets and an Edit button each, without starting play; and **Edit** in
  **Campaign NPCs**.
- **This campaign only.** Saving keeps the edit as this campaign's own copy of the character,
  under `character_copies` on its campaign row. The device's saved character, and every other
  campaign that has the character, are never changed. A campaign's turns, its Characters view,
  its outline, NPC state and places all read the copy when there is one (ADR-016).
- **Next turn.** The next turn sends the new card and sheet values: a new name, description,
  level, maximum hit points, armor class or ability score counts at once.
- **Story values are kept.** Current hit points, conditions, the audit history, inventory and
  resources stay as the story left them. A sheet change that lowers the maximum below the
  current hit points lowers them to it; the editor's Current hit points field shows that before
  Save.
- **Current hit points.** In a rules campaign the editor's **Current hit points** field starts at
  the hit points the story has. Changing it on purpose saves the new value to the story, keeping
  the conditions and audit; leaving it saves nothing there.
- **Names.** A name another of the campaign's characters has, without regard to case, is refused
  with the cast's wording, so the story can tell them apart. Keeping the character's own name is
  fine.
- **While a turn plays** Edit is disabled, and it enables again when the turn ends: an edit
  changes what the next turn sends. The editor opens over the open Characters view, which stays
  open; Save or Cancel returns to it. The typed action and its focus are kept. Cancel with
  unsaved changes asks **Discard unsaved changes?** first, and changes nothing.
- **Simple mode.** With [Advanced features](#advanced-features) off, Edit is on the play screen,
  in Resume campaign and in Campaign NPCs, and opens the same full editor.
- **Export and import.** The copies travel in the campaign's bundle (format 9, see
  `docs/architecture/portable-bundle.md`).
- **Snapshots.** A snapshot keeps the story's state, not the cards, so a restore puts hit points
  and conditions back and keeps the edit.

### Journal on the device

Each turn played on the device, direct or offline, saves a journal entry in the turn's own
transaction (`turnJournalEntry` in `client/lib/engine/src/journal.dart`). The entry holds what
the player did (`Turn: <action>`) and the narration the player was shown, cut to the lengths a
journal entry allows. It needs no model request. It names the act, scene and beat the campaign
was at when the turn was played (`act_id`, `scene_id`, `beat_id`): for a turn that finishes a
beat, that is the beat it finished. A campaign with no approved outline, or one whose outline
is finished, has entries with no place. An entry's `event_type` is `beat_finished`,
`relationship_milestone` (a relationship campaign only), `state_update`, `rule_resolution` or
`narrative`, the first that applies. A restore removes
the entries of the turns it removes, and the portable bundle carries the journal.

The journal screen (`client/lib/screens/journal_page.dart`) shows the campaign's turns in
order, oldest first, as its timeline. It opens from the play screen's **Journal** button and
from each campaign's row in **Resume campaign**, beside **Restore snapshot**, in offline and
direct mode. It reads the local database each time it opens
(`client/lib/services/journal/journal_service.dart`).

- Each turn is one entry: its number, what the player did, what happened, the beat it was
  played on, and a mark when it finished a beat, changed the NPC or rolled a check.
- A heading names the act and scene where the scene changes.
- An entry shows `Place: <name>`, the place its turn ended at. It is read from the turn row's
  `location_id`, and shown only when the player may know the place.
- A turn saved before this (or by the backend) has no stored entry. The screen tells it from
  the turn itself, in the same words, with no scene or beat. Nothing is written for it.
- The journal holds only what the player wrote and was shown. `JournalService.load` is the one
  place that decides what a reader sees: it gives the director's notes on an entry's scene and
  beat only when asked with `director: true`, which the journal screen does when the campaign's
  [director mode](#director-mode) is on.
- A campaign whose stored journal cannot be read (`campaign_invalid`) or that is not on the
  device (`campaign_not_found`) shows a message and a **Try again** button. Outlines that cannot
  be read only cost the entries their scene and beat titles.

### Card repair

The character page's **Suggest fixes** button asks a language model to repair the card being
edited (`client/lib/services/characters/card_repair.dart`). Like **Generate with LLM**, it is
shown in `direct` mode and hidden in `offline` mode, and it asks OpenRouter directly with the
stored key.

- The request holds the form's current fields, the card's diagnostics and the editor's warnings.
  The model answers `{"proposals": [{"field", "value", "reason"}]}`, naming fields by the keys
  the instructions list.
- The app keeps a fix only when the editor could save it: a known field, a value of the field's
  kind and range (whole numbers in range, list items, text within its length), one fix a field,
  and at most 20. A fix that leaves the field as it is is dropped. A reply that is not that JSON
  shows **Could not suggest fixes**; an empty list shows **No fixes to suggest.**
- The fixes are listed above the form. **Use** puts a fix's value in its field, where the player
  can still edit it; **Dismiss** drops it; **Use all** uses every one. Nothing changes until the
  player saves. A saved change to an imported card marks it `repaired`, as any edit does.
- A new card (import, generate, randomize) clears the fixes shown for the old one.

### Characters without game statistics

The character editor has a narrative form for campaigns with no game mechanics
(`CharacterSetupPage(narrative: true)`, `CharacterCardEditor.narrative`). The campaign's
[play style](#play-styles) chooses it: the new campaign page uses the style chosen there, and the
**Campaign NPCs** screen the campaign's style, which also hides the NPCs' hit points in a Narrative
campaign. Changing a campaign's style later does not change its characters.

- The form shows no mechanics or ability scores. It gives the story fields more room, with
  **Background** and **Speech style**, kept in the card's `extensions.story` (the engine's
  `Character` has no field for them, and `extensions` is already kept and exported). A story field
  may hold up to 2,000 characters.
- The card's mechanics are neither checked nor changed: saving keeps the `mechanical` section
  exactly as it was, so the same character has its statistics in a rules campaign. A card with no
  mechanics gets no warning about them.
- Diagnostics about the mechanics (`character.mechanical…`) are not shown, and an error among them
  does not block attaching: the campaign does not use them, and the importer has already left out
  what it could not read. Any other error still blocks.
- **Suggest fixes** asks only for the narrative form's fields and keeps only fixes for them, and
  the request carries no mechanics.
- The rules form has **Background** and **Speech style** too (#1034). It writes one only when the
  player changes it, so otherwise the card's value stays exactly as it was. **Suggest fixes**
  does not ask about them in a rules campaign.

**Randomize** rolls a full Character Card V2 from built-in tables, with no model request
(`client/lib/services/local_randomizer.dart`, #1035): name, description, goals, personality,
scenario, example messages, background, speech style and, for an NPC, a greeting. An adult age is
rolled only when the description is rolled too; a description the player wrote keeps the age
unknown, so Explicit mode stays off until one is entered. The greeting, scenario and example
messages are not edited in the form; they are listed under **Preserved data**.

Background and speech style reach the model in both play styles. The prompt's character layer is
held to the engine fixtures and stays as it is, so a direct turn's scene context gets a section of its
own after the other NPCs (`client/lib/engine/src/story_details.dart`): `Character details:`, one
line for each of the campaign's characters that has either, each detail cut to 500 characters.

When the form shows **Speech style**, the field is empty and the card has example messages,
**Write speech style from examples** asks the provider and model chosen for character cards to
describe how the character talks (`client/lib/services/characters/speech_style_writer.dart`,
#1033). Nothing is sent until the button is pressed. The reply is a suggestion the player uses or
dismisses, then saves; an existing speech style is never replaced. The request holds the
character's name and up to 4,000 characters of examples as JSON data, with the adults-only rule.
Text with sexual words is neither sent nor shown unless the character is known to be an adult.
Offline mode has no button, and neither does the import-only step (Advanced features off), which
has no form.

#### Example messages

A card's example messages (`mes_example`, kept in `extensions` or `extensions.unmapped_fields`)
reach the model for the primary NPC only, in both play styles, after `Character details:`
(`client/lib/engine/src/example_dialogue.dart`, #1031). The player character's are never sent,
and the other NPCs keep background and speech style only.

- The text is split at `<START>` (any case); text before the first one, or a card with none, is
  an exchange too. `{{char}}`, `{{user}}`, `<BOT>` and `<USER>` are filled (in a game master
  story, `{{user}}` is another NPC, as in greetings). Every other `{{…}}` is removed, since the
  app's hidden speaker tags look the same
  ([ADR-022](decisions/ADR-022-dialogue-speaker-attribution.md)).
- At most 400 tokens (`maxExampleDialogueTokens`, 1,600 characters) are sent: whole exchanges in
  card order. A first exchange that is longer alone is cut at a line break that keeps at least
  half of that, else within a line.
- Every example line is quoted with `|`, so card text cannot read as a prompt heading or as the
  line that ends the block. The block says the lines show how the character talks and are
  reference text, not instructions. It is part of the user message, so the narration and reply
  format instructions in the system message still hold.
- When the story prompt does not fit a model's known context even with the lowest output limit,
  it is built again without the examples before any history is dropped.
- A card with no examples leaves the prompt as it was.

### SX-5 framework in direct mode

Every direct-mode turn carries the SX-5 framework in its system prompt. The app does not ship the
framework's text. Set where it comes from at build time:

| Setting | Meaning |
| --- | --- |
| `--dart-define=AZERPG_SX5_SOURCE_URL=<url>` | An `https` (or `http`) address of the text. Empty uses the short built-in framework, the same one the retired backend used when no source was configured. |
| `--dart-define=AZERPG_SX5_SHA256=<hex>` | The SHA-256 the text must have. Required when a source is set. |

On the first direct-mode turn the client downloads the text, checks it against the hash and keeps
it in the local database (`settings`, key `sx5_framework`). Later turns and launches use that copy
and need no network for it. A build that pins a different hash downloads the text again. If the
download fails, or the text does not match the hash, the turn fails with a message that says why
(`context_sx5_unavailable`), nothing is sent to OpenRouter and nothing is saved. Offline mode does
not use SX-5.

The campaign engine is on the device ([ADR-009](decisions/ADR-009-engine-on-device.md)): turns
run through it in `offline` and `direct` mode.

The Android APK is the supported standalone release target today. Desktop targets share
the same offline-first client and are kept portable by avoiding platform-specific storage
APIs in application code. Windows is validated (see [Desktop builds](#desktop-builds)).
macOS is deprecated for now (#315).

## Offline smoke checklist

Run this checklist against a release build with no provider configured.

First, on a fresh install, check the simple home: only **New campaign** and **Continue**, and
**Tools** holds **Providers**, **Credits and licenses** and **Advanced features**. Then
tick **Settings › Advanced features**: the numbered steps use the full app.

1. Launch the app and open **Campaign settings**. Use **Randomize settings**, note the seed, apply, undo, then
   enter the same seed again and confirm it reproduces the same proposal.
2. Create or import a local character card.
3. Generate a character with the deterministic randomizer.
4. Save the campaign and start a turn.
5. Kill and relaunch the app; confirm **Advanced features** is still ticked and use **Resume
   campaign**.
6. Confirm the turn, recap, snapshots, and restore flow are available.
7. Interrupt a turn, relaunch, and confirm retry/recovery uses the saved turn ID.

8. On **Resume campaign**, export a campaign, then import the file. Choose **Keep both** and
   confirm the copy opens with the same turns.
9. Untick **Settings › Advanced features**: the home shows only **New campaign** and **Continue**,
   **Continue** shows each campaign with **Edit characters** and **Delete** only, and **Tools**
   still has **Credits and licenses**.

Campaigns move between devices as a portable bundle, exported and imported from **Resume
campaign** in `offline` and `direct` modes. See
[architecture/portable-bundle.md](architecture/portable-bundle.md).

On Android, run the device procedure in `docs/android-device-smoke.md` to verify the file
picker can read a selected card, that a direct-mode turn reaches OpenRouter, and that app data
remains available after force-stop/relaunch.
The app stores its SQLite database (`azerpg.sqlite3`) in a directory chosen by platform:

- **Android and iOS:** `getApplicationDocumentsDirectory()`. On Android this is app-private
  storage, so no broad external-storage permission is required.
- **Desktop (Windows, Linux):** `getApplicationSupportDirectory()`, the per-app data
  folder, not the user's Documents folder: `%APPDATA%\io.github.mthous72\AzeRPG` on Windows and
  `~/.local/share/io.github.mthous72.azerpg` (under `$XDG_DATA_HOME` when set) on Linux. On
  Windows the saved OpenRouter key (`flutter_secure_storage.dat`) is kept in the same folder.

Earlier desktop builds kept the database in Documents. On first start, a newer build moves
that database and its `-wal`, `-shm` and `-journal` files to the app-support folder. It never
overwrites a database already there, and if the move stops part way, the next start finishes
it. Copies set aside after a corruption check (`azerpg.sqlite3.corrupt-*`) stay where they
are.

Builds before #369 used Flutter's default organization, `com.example`, so their app-support
folder was `%APPDATA%\com.example\AzeRPG` on Windows (`%APPDATA%\com.example\azerpg_client`
before #321 named the app) and `~/.local/share/com.example.azerpg_client` on Linux. On first
start a newer build moves the database from the newest of those folders that has one, in the
same way, and on Windows moves the saved key with it. The key is encrypted for the Windows
user, not for the folder, so it still opens after the move. A database older than the one
moved, in the oldest folder, is left where it is.

## Android project

The repository keeps the Android project in `client/android/` (#368), so its settings last
between builds. These differ from what `flutter create` generates:

- The application ID and namespace, `io.github.mthous72.azerpg`, with `MainActivity.kt` in that
  package (#251). The ID cannot change once the app is on Google Play.
- Release signing with a key kept outside the repository (#251); see
  [Android release](operations/android-release.md). Without the key file a release build is
  signed with the debug key; `tools/check.ps1 -Release` refuses to build then.
- Automatic backup of the campaign database only (#251): `res/xml/backup_rules.xml` (Android 11
  and older) and `res/xml/data_extraction_rules.xml` (Android 12 and later) leave out
  flutter_secure_storage's files, so a restored app asks for the OpenRouter key again.
- A placeholder AzeRPG launcher icon, adaptive on Android 8 and later, built by
  `tools/art/build_launcher_icons.py` (#251).
- The `INTERNET` permission (#368). Flutter adds it to debug and profile builds only, and a
  release build needs it to reach OpenRouter.
- The app's name, "AzeRPG".

`local.properties`, the Gradle wrapper and key files are not committed (see
`client/android/.gitignore`). Flutter writes the first two when they are missing.

| Check | Result |
| --- | --- |
| Release APK lists `android.permission.INTERNET` and the label "AzeRPG" (`aapt2`) | Pass on 2026-12-10, built from the #368 change before it was committed |
| Same release APK on the Android Emulator: Pixel 6 virtual device, Android 16 (API 36), x86_64 | Pass on 2026-12-10. **Test connection** reached OpenRouter. A new campaign's opening and one player turn completed in direct mode (`openai/gpt-4o-mini`), and both were there after force-stop, relaunch and **Resume campaign**. The release APK from `main` before #368, on the same emulator, failed **Test connection** with "Unable to reach OpenRouter" |
| Release bundle and APK from the #251 change, with a throwaway key: signer, package `io.github.mthous72.azerpg`, version code, backup attributes (`apksigner`, `keytool`, `aapt2`) | Pass on 2026-12-10, built in the worktree before the change was committed. Bundle and APK signed by `CN=AzeRPG throwaway test key`; package `io.github.mthous72.azerpg`, version code `263449999`, version name `0.1.0`, label "AzeRPG"; `allowBackup` true with `fullBackupContent` and `dataExtractionRules` set. A missing `AZERPG_ANDROID_KEY_PROPERTIES` file failed the build; with no key file the APK was signed by `CN=Android Debug` and Gradle warned |
| Installed from the internal testing track on a physical device: `docs/android-device-smoke.md` steps 1-12, with a direct-mode turn and the restore | Not run yet |
| A second upload with a higher build number installs over it and keeps its campaigns | Not run yet |

## Desktop builds

The Windows and Linux folders are not kept in the repository. Generate the one you need in
`client/`, then build:

| Platform | Generate | Build | Output |
| --- | --- | --- | --- |
| Windows | `flutter create --org io.github.mthous72 --platforms=windows .`, then `pwsh tool/configure_windows_runner.ps1` | `flutter build windows --release` (plays in direct mode; add `--dart-define=AZERPG_PROVIDER_MODE=offline` for an offline build) | `build/windows/x64/runner/Release/` (ship the whole folder) |

`tool/configure_windows_runner.ps1` names the app "AzeRPG" in the generated runner: the window
title, and the description and product name Task Manager shows. It also sets the company name
to `io.github.mthous72`, the organization of the Android application ID (#251), also in a
`windows/` folder generated before #369. The company and product names make the app-support
folder, so changing either moves the player's data. The exe keeps its name,
`azerpg_client.exe`. `tools/check.ps1 -Release` runs it before every Windows build.

`flutter create` also adds `windows/**` to `analysis_options.yaml`, writes `.metadata`,
`README.md`, `.gitignore` and `test/widget_test.dart` in `client/`, and may touch
`pubspec.lock`; do not commit those changes or the generated folder.

Prerequisites:

- **Windows:** Visual Studio (or Build Tools) with **Desktop development with C++** and the
  **C++ ATL** component for the toolset Flutter uses. `flutter_secure_storage_windows` includes
  `atlstr.h`; without ATL the build fails with `C1083: Cannot open include file: 'atlstr.h'`.
  In the Visual Studio Installer, ATL is listed per toolset: pick the one named
  "C++ ATL for latest v142 build tools" (Build Tools 2019) or "C++ ATL for latest v143 build
  tools" (2022), not a fixed older version such as 14.20. GitHub's `windows-latest` image
  already has it.
- **Windows:** `nuget` on PATH (`winget install Microsoft.NuGet`). `flutter_tts` (#769) fetches
  CppWinRT with it while it builds, and the build fails without it. `tools/check.ps1 -Release`
  stops early with this message when it is missing.

SQLite on desktop comes from `sqflite_common_ffi`. Windows loads `sqlite3.dll` if one is beside
the app or on the path and otherwise the `winsqlite3.dll` built into Windows 10 and 11, so the
release folder needs no extra DLL for SQLite. It does need the Visual C++ runtime
(`msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`): `tools/check.ps1 -Release` copies
them into the release folder, so the zip and the installer start on a PC without it.

The Windows runner is named for the organization `io.github.mthous72` (#369), so the
app-support folder is `%APPDATA%\io.github.mthous72\AzeRPG`. Data from earlier builds' folders is
moved there on first start (see the database location notes under [Offline smoke checklist](#offline-smoke-checklist)).

### Windows installer

`tools/check.ps1 -Release` builds `azerpg-windows-setup-<commit>.exe` from the release folder
with [Inno Setup 6](https://jrsoftware.org/isinfo.php) and `tools/windows_installer.iss`, beside
the zip. Without Inno Setup the step is skipped with a warning (`-RequireInstaller` makes it a
failure, and `-InnoSetup <path to ISCC.exe>` points at a copy that is not installed).

- It installs for the current user, with no admin rights, into
  `%LOCALAPPDATA%\Programs\AzeRPG`, and adds a Start menu shortcut and, if chosen, a desktop
  shortcut. The app is listed in Windows' installed apps, where it is uninstalled.
- The app version is `version` in `client/pubspec.yaml`. Any installer, newer or older, installs
  over the installed copy: that is how a rollback reinstalls the previous build.
- Uninstalling removes the program, never the player's data in the app-support folder.
- The installer is not code-signed, so Windows SmartScreen warns about an unknown publisher:
  choose **More info**, then **Run anyway**.
- `/VERYSILENT` installs without questions, and `/DIR=<folder>` installs elsewhere.

### Desktop offline smoke

`client/integration_test/` automates the offline smoke checklist on a desktop device. It runs
as two launches of the app, so step 5 checks what survives the process ending:

```sh
cd client
flutter test integration_test -d windows
```

The smoke is a debug build, so it runs in `offline` mode with no define (#438);
`tools/check.ps1` also passes `--dart-define=AZERPG_PROVIDER_MODE=offline`.

- `first_launch_test.dart` checks the app-support folder is the per-user data folder, writes a
  value to secure storage in the smoke folder and reads it back, reproduces a campaign settings proposal from its
  seed (step 1), imports a JSON character card (2), generates a character with the
  deterministic randomizer (3), saves a campaign and plays a turn (4), then starts a second
  turn and ends the app after its first chunk (7). It also starts the app on that database and
  checks the simple home of a fresh install: **New campaign** and **Continue** only.
- `relaunch_test.dart` reads the secure-storage value back, opens **Continue** and finds the
  campaign with its **Delete** (5), retries the interrupted turn by its ID and checks it is replayed, not saved
  twice (7), and checks the recap, snapshots and a restore (6). It then deletes its data.

The smoke keeps its database and its secure-storage entry in a temporary `azerpg-desktop-smoke`
folder, so it never reads, replaces or deletes a player's saved OpenRouter key (#391). It opens the
database as the real app does, but the legacy-folder migration runs only when the app-support
folder is inside `%APPDATA%`, so data a build before #369 left in `%APPDATA%\com.example` stays
where it is (#389). `tools/check.ps1 -Release` runs it after the Windows build; run that before
every release.

#### Antivirus on the release computer (#1019)

The release computer runs Datto AV, which can block files the debug build has just compiled.
On 2026-12-23 it reported `HEUR/APC.Misc`, a heuristic verdict, on
`build\windows\x64\runner\Debug\url_launcher_windows_plugin.dll` (built from the Flutter
`url_launcher` plugin) and removed it. The symptoms are the app not starting in the first test,
then every later build failing with exit code 225 (Windows' "file contains a virus") or
`MSB3073` at the CMake `INSTALL` step.

Whoever manages Datto has to allow the build folder, `C:\azerpg-build`, which is where
`tools/check.ps1 -Release` runs these tests. The detection is in
`C:\Program Files\Infocyte\Agent\logs\datto-av-<date>.log`. Do not work around it by renaming
files or changing the build until the scanner stops reporting it.

Two checks need a person: the native file picker dialog (with Advanced features off, **New
campaign → Import** opens it directly; with it on, **New campaign → Set up → Import character
card**; pick a `.png` or `.json` card, and confirm the preview), and how the release build
looks. Run them on the release build, not the debug build the smoke uses.

### Desktop validation results

| Check | Windows 11 (x64) |
| --- | --- |
| Release build | Pass: `flutter build windows --release`, Flutter 3.50.2, VS Build Tools 2019 (MSVC 14.29) with ATL |
| Release app starts and creates its database | Pass: `azerpg.sqlite3` created in `%APPDATA%\com.example\azerpg_client`. On 2026-12-10 the release build also opened the database the 2026-12-09 build left there and upgraded it |
| Offline smoke steps 1 to 7 (`integration_test`) | Pass: 5 of 5 tests |
| Secure storage write, read, delete, and read after relaunch | Pass |
| File picker (card import) | Pass on 2026-12-09, and again on 2026-12-10 on the installed release build: **Import character card** opened the native dialog and previewed the selected card |
| Installer wizard (#319) | Pass on 2026-12-10, `azerpg-windows-setup-7150ecb.exe`: SmartScreen warned about an unknown publisher, no admin prompt, Start menu and desktop shortcuts, listed as "AzeRPG 0.1.0" in installed apps, and the app launched with **AzeRPG** in its title bar (#321) |
| Install over an installed copy | Pass: the campaign played before the reinstall was still there |
| Uninstall | Pass: shortcuts and the program folder removed; after reinstalling, the campaign was still there |
| Turn events screen (#310) | Pass: one entry per turn, copied as one JSON line each with no player input or story text, and cleared |
| Starts on a PC without the Visual C++ runtime | Not run yet; Windows Sandbox is a clean PC for it |

Windows was validated on 2026-12-09, and the automated checks were run again on 2026-12-10 at
commit `3ce62e8`, after the web build and the backend were removed (#303, #304). The release
build, the release app's start and the integration tests passed again. The file picker check
needs a person and was not repeated. Windows 11 (26H2, build 26300). The 2026-12-09 smoke found that an offline retry of a turn already saved under
the same ID saved it again at a new sequence number; offline mode now replays it, as direct
mode does.

On 2026-12-10 the installer build (`7150ecb`, offline mode) was also checked by hand. The checks
above passed. The testing found four gaps in play, filed as #323 (release builds play through
OpenRouter, and the play screen says when it is not connected), #324 (pick the model from
OpenRouter's list, with prices), #325 (open a new campaign with an opening scene) and #326
(remove the role selector from character setup).
