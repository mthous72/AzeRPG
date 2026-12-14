# Issue #699: Refusal fallback to an NSFW provider

## Goal
A story turn that the model refuses is replayed once on a refusal-only fallback provider and model, then fails clearly if that fails too. The normal backup (#448) stays for free limits and outages.

## What exists
- `CampaignModelSettings.backup` (`ModelChoice?`) in `services/campaign_prompt_settings.dart`; resolved by `TaskModels.backupOf` / `TurnBackup` in `services/model_router.dart`.
- `DirectTurnProvider._switchOrFail` switches once, only before narration was shown (`narrationStarted`), for `limit` and `transient`.
- A hard refusal ends the stream with `provider_refused`, only for Anthropic, OpenAI and xAI (`reportsRefusals`). OpenRouter and custom providers give soft refusals: ordinary prose, normal finish.

## Phase 1: Setting
- `CampaignModelSettings.nsfwFallback` (`ModelChoice?`), JSON key `nsfw_fallback`, written only when set; older apps ignore it, so no bundle version bump (same as `backup`).
- Plumb through `campaign_model_settings_service.dart`, `campaign_settings_form.dart` and `campaign_model_fields.dart`: a field "Fallback for refused explicit turns" next to the backup, shown only in builds with Explicit mode and only while the campaign's Explicit mode is on. "None" by default.
- `model_router.dart`: `nsfwFallbackFor(campaignId)` returning the same `TurnBackup`-shaped result (none, same as story model, not ready, ready).

## Phase 2: Detecting a refusal
- Hard: `InferenceException.code == provider_refused` (existing).
- Soft: new `engine/src/refusal_check.dart`, `looksLikeRefusal(String narration)`. Only used while Explicit mode is on. True when the narration opens, outside quotation marks, with an out-of-character refusal (I can't / cannot / won't / am unable / am not able, I'm sorry, I apologise, as an AI, I must decline) and, within its first 200 characters, names the task (continue, write, content, explicit, scene, help with, fulfil). In-character speech starts with a quote or a name, so it is not caught. Pure function, table-tested with refusals and in-character lines.

## Phase 3: Replay
- `_SwitchReason.refused`. A refusal switches to the NSFW fallback, not the backup, once per turn (`refusalSwitched`), even after the backup was used and even after narration was shown.
- New `TurnEvent` `TurnRestart` (sealed class in `turn_provider.dart`): the play screen's `ConversationController` clears the streaming card and any shown text for the turn. Emitted just before the replay with the notice "<Provider> declined this turn, so it is played with <fallback>."
- Hard refusal: handled in the story catch (`_switchOrFail`) with `narrationStarted` ignored for `refused`.
- Soft refusal: after the story reply is read and before it is saved, in Explicit mode, `looksLikeRefusal(narration)`; if true treat as a refusal (same path as hard). The replay sends the same messages.
- No fallback, fallback not ready, or the fallback refuses too: the turn fails with `provider_refused` and a message naming each provider and model that declined; nothing is saved, so a refusal is never stored as story. (Changes today's behaviour where a soft refusal is saved as the turn.)
- Trace and turn event: `backup_reason: refused`, `refused_by` (provider, model) for #700.
- Usage of the refused request counts toward the session cost.

## Phase 4: Docs and tests
- Docs: `docs/architecture/llm-orchestration.md` (fallback chain), `docs/platform-support.md` (setting), `docs/operations/observability.md` (new fields).
- Tests: `refusal_check_test.dart`; scripted-turn tests (existing fakes in `transient_retry_test.dart`) for hard refusal to fallback, soft refusal to fallback, both refuse, no fallback, fallback not ready, a refusal after the normal backup, in-character "I can't" not replayed, Explicit mode off not checked; settings round-trip; widget test for the field and `TurnRestart` clearing the card.

## Decisions Made Autonomously
- **Separate setting, not the normal backup.** Per the issue and the user's decision, refusals use only the NSFW fallback; limits and outages still use the backup. Revisit if one chain is simpler for players.
- **Soft refusals are detected only in Explicit mode** and by a conservative phrase match at the start of the reply. Chosen to avoid false positives on in-character dialogue and on non-explicit campaigns. Revisit if real refusals slip through; a classifier request is the heavier alternative.
- **Replay after narration was shown**, with a `TurnRestart` event, because refusals arrive after text streams. The alternative (buffer the first sentences before showing anything) delays every explicit turn; kept for a later change.
- **A refusal with no fallback now fails the turn** instead of saving the refusal as story. Revisit if players want to keep refusals.
- **At most one refusal replay per turn**, even if the normal backup was already used.
- **No bundle version bump**: the key rides inside `prompt_settings`, which older apps ignore.

## Verification
Automated: `pwsh tools/check.ps1`. Manual (user): the field in the settings and play dialog; a real refusal (e.g. an Anthropic model on OpenRouter) replays on the fallback and the refusal text disappears from the screen.
