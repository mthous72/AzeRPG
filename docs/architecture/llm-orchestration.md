# LLM Orchestration

The engine runs on the device ([ADR-009](../decisions/ADR-009-engine-on-device.md),
[ADR-010](../decisions/ADR-010-standalone-distributions.md)). Direct mode runs the whole turn flow;
offline mode runs every step that needs no model, with templated narration.

Default quality-oriented turn flow (for a campaign played with rules; a Narrative campaign skips steps 4 and 5 and every hit point and condition, see [Play styles](../platform-support.md#play-styles)):

1. Retrieve active scene, relevant NPCs, memories, world facts, and current beat.
2. Assemble protected engine, SX-5, campaign, character, scene, rules, and safety context layers within the token budget.
3. Retrieve the device-local OpenRouter key only at request time.
4. Determine whether a mechanical check is required.
5. Resolve mechanics through the engine's rules service.
6. Generate NPC decisions and scene narration through OpenRouter, directly from the device.
7. Extract proposed state changes.
8. Validate proposals against authoritative state.
9. Apply accepted updates.
10. Update beat and scene status.
11. Persist the turn and recovery snapshot.
12. Produce recap, pacing prompts, and continuity warnings when needed.

A turn's prompt holds, in order: the protected layers as a system message; the campaign and character context; the earlier turns; and the player's action. The last three are separate user messages. The earlier turns are the latest 8 quoted in full, and a recap of older ones, within a budget of about 3,000 tokens (`client/lib/engine/src/turn_history.dart`).

Each direct story turn reports the prompt it sends once to the play screen, as a `TurnPromptSent` event before its first request, for the [Last prompt](../platform-support.md#last-prompt) view. The play screen holds it in memory only. The long fixture campaign (`fixtures/campaigns/long-campaign/`, replayed by `client/test/long_campaign_test.dart`) is the yardstick for changes to what the prompt holds: it records which early facts, places and events reach the next prompt of a 40-turn campaign, and its token counts (see `fixtures/campaigns/README.md`). It also records whether six early details reach the prompt of a late question about them (#488).

Steps 4 and 5 run on the device in direct mode: a short request asks the model whether the action needs a check, the engine sets the target number and rolls, and the narration prompt is given the result as final (`client/lib/engine/src/check_decision.dart`). So a direct turn makes two requests. The narration's reply may also propose damage, healing and conditions for either character, which the engine checks and applies with the turn (`client/lib/engine/src/turn_mechanics.dart`).

Steps 1, 8 and 9 also cover campaign facts on the device in direct mode: the prompt lists the memories, relationships and world facts the player may know, the model may propose new ones, and the engine checks each and keeps the good ones in the turn's transaction (`client/lib/engine/src/campaign_facts.dart`; see [Turns on the device](../platform-support.md#turns-on-the-device)). Facts that refer to an NPC or known place named in the action or the last two turns are listed first, then those that were named so on one of the last three turns, then the most recent (`client/lib/engine/src/names_in_play.dart`, `stickyFactTurns` in `campaign_facts.dart`). They cover places the same way: the prompt lists the places the player knows in the scene context, and hidden places only in the protected engine instructions. The model may propose new and updated places, and the engine checks them, lays new ones out and keeps them in the turn's transaction (`client/lib/engine/src/location_proposals.dart`). A proposed link that contradicts the map is left out and becomes a continuity warning. Step 1 also retrieves a campaign's other NPCs on the device, with more about those the active scene or beat names (`client/lib/engine/src/campaign_cast.dart`; see [Other NPCs on the device](../platform-support.md#other-npcs-on-the-device)).

Step 10 runs on the device in direct mode: the model proposes that the active beat is finished, and the engine checks the proposal, finishes the beat and activates the next one (`client/lib/engine/src/outline_progress.dart`; see [Turns on the device](../platform-support.md#turns-on-the-device)). In a relationship campaign the outline follows the arc of a relationship and a beat is finished when the relationship changes (see [Campaign types](../platform-support.md#campaign-types)).

The pacing prompt of step 12 needs no model. On the device the engine offers one when several turns were played on the active beat without it finishing, and the conversation screen shows it as an optional suggestion (`client/lib/engine/src/stall.dart`; see [Outlines on the device](../platform-support.md#outlines-on-the-device)). Continuity warnings come from the engine's checks of the state it keeps and from the model's own reports, and are saved with the turn and shown after its narration without blocking play (`client/lib/engine/src/continuity_warnings.dart`; see [Turns on the device](../platform-support.md#turns-on-the-device)).

An outline is generated in one request, apart from the turn flow. On the device, direct mode sends the outline instructions and reply format as the system message, with the campaign's places and its characters' cards as pruned, size-limited JSON (#411), and the campaign and brief as user content, then the engine checks the reply and builds the outline from it (`client/lib/engine/src/outline_reply.dart`; see [Outlines on the device](../platform-support.md#outlines-on-the-device)). Offline mode uses the template outline.

Prompt layers are labeled, ordered, versioned, and independently testable. Campaign custom instructions are additive by default and cannot replace protected engine, rules, or safety layers. On the device the safety layer holds the campaign's content boundaries, then its structured content limits, and always ends with a rule allowing romantic or sexual content only between adult characters (`client/lib/engine/src/content_limits.dart`; see [Content limits](../platform-support.md#content-limits)).

OpenRouter requests are made with the user's device-local key. The key is sent only to OpenRouter, and never stored in the campaign database or written to logs, exports or crash reports (ADR-007, ADR-010).

The SX-5 layer's text is downloaded from its configured URL on first use, checked against its pinned hash and cached on the device. Requests go through one chat client for any OpenAI-compatible provider, with OpenRouter as its built-in provider (ADR-014). Each campaign names the provider and model for its story turns, and may name others for its outline and character cards (#446); `ModelRouter` gives each task a client bound to its provider's key. A campaign saved before #446 names none and plays on OpenRouter. A provider may also be one the player added (#447), such as a local Ollama server, which may need no key. When a provider says a free limit was reached (HTTP 429, or a 402/403 or
in-stream error that names a quota or rate limit), the player is told which provider, when to
retry if it said (`Retry-After`) and its free limits from the bundled catalog; a campaign may name
a backup provider and model that a story turn switches to once, only before any narration has
arrived (#448). It supports streaming, timeouts and model configuration, sends a provider's own body fields and headers only to that provider, and tests replace it with deterministic fakes. A combined-call mode may be added later for latency or cost-sensitive campaigns.
