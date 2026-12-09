# LLM Orchestration

Default quality-oriented turn flow:

1. Retrieve active scene, relevant NPCs, memories, world facts, and current beat.
2. Assemble protected engine, SX-5, campaign, character, scene, rules, and safety context layers within the token budget.
3. Retrieve the device-local OpenRouter key only at request time.
4. Determine whether a mechanical check is required.
5. Resolve mechanics through the backend rules service.
6. Generate NPC decisions and scene narration directly through OpenRouter.
7. Extract proposed state changes.
8. Validate proposals against authoritative state.
9. Apply accepted updates.
10. Update beat and scene status.
11. Persist the turn and recovery snapshot.
12. Produce recap, pacing prompts, and continuity warnings when needed.

In backend mode a turn's prompt holds, in order: the protected layers as a system message; the campaign and character context; the earlier turns; and the player's action. The last three are separate user messages. The earlier turns are the latest 8 quoted in full, and a recap of older ones, within a budget of about 3,000 tokens (`backend/app/engine/turn_history.py`). The prompt preview shows the same messages.

Prompt layers are labeled, ordered, versioned, and independently testable. Campaign custom instructions are additive by default and cannot replace protected engine, rules, or safety layers.

OpenRouter requests are made with the user's device-local key. The key is never sent to the AzeRPG backend, database, logs, analytics, exports, or crash reports. The provider adapter supports streaming, retries, timeouts, model configuration, usage metadata, and deterministic mocks for tests. A combined-call mode may be added later for latency or cost-sensitive campaigns.
