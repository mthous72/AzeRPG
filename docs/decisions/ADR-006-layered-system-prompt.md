# ADR-006: Layered System Prompt

## Status

Accepted

## Decision

AzeRPG will assemble model context from protected and user-configurable layers:

```
Base engine instructions
→ SX-5 framework
→ Campaign system instructions
→ Character and NPC instructions
→ Scene and beat context
→ Runtime rules and safety boundaries
```

The campaign custom system prompt is additive by default. It may guide setting conventions, tone, formatting, world rules, NPC behavior, and author preferences. It cannot replace protected engine, rules, or safety layers.

## User experience

Campaign settings expose:

- Story and tone
- World rules
- Custom system instructions
- Content boundaries
- Model settings
- Advanced context preview

Director mode may show the assembled context, layer labels, approximate token usage, and prompt version history.

## Consequences

- Prompt layers require explicit ordering and visibility metadata.
- Campaign prompt changes are versioned.
- Character prose cannot silently override protected instructions.
- Context assembly must be deterministic and testable.
- Reset-to-default behavior must be supported.
