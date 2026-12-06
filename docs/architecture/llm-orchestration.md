# LLM Orchestration

Default quality-oriented turn flow:

1. Retrieve active scene, relevant NPCs, memories, world facts, and current beat.
2. Assemble protected engine, SX-5, campaign, character, scene, rules, and safety context layers within the token budget.
3. Determine whether a mechanical check is required.
4. Resolve mechanics through the backend rules service.
5. Generate NPC decisions and scene narration.
6. Extract proposed state changes.
7. Validate proposals against authoritative state.
8. Apply accepted updates.
9. Update beat and scene status.
10. Persist the turn and recovery snapshot.
11. Produce recap, pacing prompts, and continuity warnings when needed.

Prompt layers are labeled, ordered, versioned, and independently testable. Campaign custom instructions are additive by default and cannot replace protected engine, rules, or safety layers.

OpenRouter access is server-side. The provider adapter supports streaming, retries, timeouts, model configuration, usage metadata, and deterministic mocks for tests. A combined-call mode may be added later for latency or cost-sensitive campaigns.
