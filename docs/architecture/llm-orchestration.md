# LLM Orchestration

The engine runs on the device for Android and desktop, and on the backend for the web build
([ADR-009](../decisions/ADR-009-engine-on-device.md)). The turn flow is the same in both places.
Offline mode runs every step that needs no model, with templated narration.

Default quality-oriented turn flow (for a campaign played with rules; a Narrative campaign skips steps 4 and 5 and every hit point and condition, see [Play styles](../platform-support.md#play-styles)):

1. Retrieve active scene, relevant NPCs, memories, world facts, and current beat.
2. Assemble protected engine, SX-5, campaign, character, scene, rules, and safety context layers within the token budget.
3. Retrieve the device-local OpenRouter key only at request time.
4. Determine whether a mechanical check is required.
5. Resolve mechanics through the engine's rules service.
6. Generate NPC decisions and scene narration through OpenRouter (directly from the device, or
   from the backend for the web build).
7. Extract proposed state changes.
8. Validate proposals against authoritative state.
9. Apply accepted updates.
10. Update beat and scene status.
11. Persist the turn and recovery snapshot.
12. Produce recap, pacing prompts, and continuity warnings when needed.

In backend mode a turn's prompt holds, in order: the protected layers as a system message; the campaign and character context; the earlier turns; and the player's action. The last three are separate user messages. The earlier turns are the latest 8 quoted in full, and a recap of older ones, within a budget of about 3,000 tokens (`backend/app/engine/turn_history.py`). The prompt preview shows the same messages.

Steps 4 and 5 run on the device in direct mode: a short request asks the model whether the action needs a check, the engine sets the target number and rolls, and the narration prompt is given the result as final (`client/lib/engine/src/check_decision.dart`). So a direct turn makes two requests. The backend rolls only the checks a request lists, and the client sends it none. The narration's reply may also propose damage, healing and conditions for either character, which the engine checks and applies with the turn (`client/lib/engine/src/turn_mechanics.dart`).

Steps 1, 8 and 9 also cover campaign facts on the device in direct mode: the prompt lists the memories, relationships and world facts the player may know, the model may propose new ones, and the engine checks each and keeps the good ones in the turn's transaction (`client/lib/engine/src/campaign_facts.dart`; see [Turns on the device](../platform-support.md#turns-on-the-device)). The backend keeps these only in the primary NPC's state. Step 1 also retrieves a campaign's other NPCs on the device, with more about those the active scene or beat names (`client/lib/engine/src/campaign_cast.dart`; see [Other NPCs on the device](../platform-support.md#other-npcs-on-the-device)).

Step 10 runs on the device in direct mode: the model proposes that the active beat is finished, and the engine checks the proposal, finishes the beat and activates the next one (`client/lib/engine/src/outline_progress.dart`; see [Turns on the device](../platform-support.md#turns-on-the-device)). The backend does not move the outline. In a relationship campaign the outline follows the arc of a relationship and a beat is finished when the relationship changes (see [Campaign types](../platform-support.md#campaign-types)).

The pacing prompt of step 12 needs no model. On the device the engine offers one when several turns were played on the active beat without it finishing, and the conversation screen shows it as an optional suggestion (`client/lib/engine/src/stall.dart`; see [Outlines on the device](../platform-support.md#outlines-on-the-device)). The backend's pacing route is not called by the client. Continuity warnings come from the engine's checks of the state it keeps and from the model's own reports, and are saved with the turn and shown after its narration without blocking play (`client/lib/engine/src/continuity_warnings.dart`; see [Turns on the device](../platform-support.md#turns-on-the-device)).

An outline is generated in one request, apart from the turn flow. On the device, direct mode sends the outline instructions and reply format as the system message and the campaign and brief as user content, then the engine checks the reply and builds the outline from it (`client/lib/engine/src/outline_reply.dart`; see [Outlines on the device](../platform-support.md#outlines-on-the-device)). Offline mode and the backend use the template outline.

Prompt layers are labeled, ordered, versioned, and independently testable. Campaign custom instructions are additive by default and cannot replace protected engine, rules, or safety layers. On the device the safety layer holds the campaign's content boundaries, then its structured content limits, and always ends with a rule allowing romantic or sexual content only between adult characters (`client/lib/engine/src/content_limits.dart`; see [Content limits](../platform-support.md#content-limits)).

OpenRouter requests are made with the user's device-local key. The key is never sent to the AzeRPG backend, database, logs, analytics, exports, or crash reports, except that the web build's `backend` mode sends it with each turn request, for that request only (ADR-007).

The SX-5 layer's text is downloaded from its configured URL on first use, checked against its pinned hash and cached on the device; the backend loads it the same way. The provider adapter supports streaming, retries, timeouts, model configuration, usage metadata, and deterministic mocks for tests. A combined-call mode may be added later for latency or cost-sensitive campaigns.
