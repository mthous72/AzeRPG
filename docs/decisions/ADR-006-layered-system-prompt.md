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

## Implementation: message roles (2026-12-08)

Each turn is sent as role-separated chat messages, built in one place (`LoadedCampaignContext.turn_prompt`):

1. `system`: the protected layers, which are engine instructions with the structured output contract, SX-5, rules, and safety (content boundaries).
2. `user`: the campaign, character and scene layers, including the campaign's custom instructions and character prose.
3. `user`: the player's action.

User-authored text never shares a message with the protected layers, so it cannot pose as engine instructions. The prompt preview endpoint calls the same function, so it shows exactly what a turn sends: the configured SX-5 text, the real characters, NPC state, and the effective model settings. Model settings come from the campaign. A field the campaign leaves unset (null) falls back to the server's `AZERPG_OPENROUTER_*` setting; any value the campaign sets is used, even one equal to the built-in default (#159).

**Note (2026-12-10, #346).** Some campaign data goes in the engine layer of the `system` message,
because the player must not read it. Character names and hit points already do
(`mechanicsInstructions`). Hidden places now do too: places the player does not know yet, which
may come from an imported card or lorebook. Each name, alias and description has its whitespace
and newlines run together and its length cut. The entries sit under a heading that says they are
campaign data, not instructions. Places the player knows stay in the scene context.

**Note (2026-12-12, #487).** Hidden pinned facts join the engine layer like hidden places: a
pinned memory, relationship or world fact the player does not know yet is sent only there, after
the campaign facts contract, under a heading that says it is director-only campaign data, not
instructions, with its text on one line and cut to 300 characters. Visible pinned facts go in the
scene context under `Pinned facts:`.

**Note (2026-12-12, #474).** Matched hidden lore joins the engine layer the same way: a hidden
world fact copied from a lorebook entry of a character's card, whose entry name or keywords the
turn's window names, is sent only there, after the hidden pinned facts, at most 4 a prompt. Its
text comes from a third-party card, so it is normalized as the others are (whitespace run together,
cut to 300 characters, one line each) and sits under a heading that says it is campaign data, not
instructions. Matching never makes it visible; visible lore goes in the scene context with the
other known facts.

**Note (2026-12-13, #532).** The `system` message now starts with the text that is the same on
every turn of a campaign, so a provider can cache it: the engine instructions and the always-on
contracts, SX-5, rules and safety. The engine text that changes from turn to turn follows them
under a `[this turn]` heading: the active beat's contracts, the mechanics (hit points and the cast
in the scene), hidden pinned facts, hidden lore, hidden places and the scene's planned place. A
rolled check's result comes last (#527). The protected/context split is unchanged; only the order
inside the protected text moved. The fixed part is marked for caching with
`cache_control: {type: ephemeral}` on Anthropic's own API (`system` as text blocks) and, through
OpenRouter, for `anthropic/` models only (the system content as text parts). Every other provider
and model gets the same plain-text system message as before, in the new order; providers that
cache a matching prefix on their own need no marker.

**Note (2026-12-13, #522).** Matched hidden facts join the engine layer like hidden lore: not
only lore, but any memory, relationship or world fact the player does not know yet whose
characters or names the turn's window names, or did on one of the last three turns. Lore and
these share one cap, 6 a prompt, under the hidden-lore heading generalised to fit both; hidden
pinned facts keep priority and are not sent twice. A hidden fact the turn does not name is still
not sent. The primary NPC's private notes follow them, the newest 5, under their own
director-only heading. Both are normalized as the others are (one line each, cut to 300
characters) and go in the per-turn `[this turn]` text, never the cached fixed text (#532) or the
player's context.

**Note (2026-12-13, #658).** Hidden facts about the primary NPC join the same section. The
primary NPC is never a name in play, so until now a hidden memory, relationship or world fact
about them came back only when its text also named another character or a place in play. They
now have a tier of their own after the in-play and sticky facts: a memory or relationship of
theirs, or a fact whose text names them (not lore, which keeps its keywords), newest first,
within the same cap of 6. While there are such facts the turn does not name, 2 of the 6 are kept
for them, so the facts the turn names fill at least 4 and still come first. Pins keep priority and
nothing is sent twice. The heading says the section is about what the turn names or about the
primary NPC. Placement is unchanged: the per-turn `[this turn]` text only.

**Note (2026-12-13, #670).** A campaign's house rules join the protected rules layer, right after
the play style's rules, in the fixed text that is cached (#532). They are the player's text, so
they are treated as campaign data is in the engine layer: each line is sent as a list item with its
whitespace run together, so none can start a heading, and the text is cut to 2,000 characters. The
section says they replace the standard rules wherever they conflict and cannot change the content
and safety rules; the safety layer still follows them. Empty house rules add nothing, so the prompt
and its cached prefix are byte for byte as before. They are separate from the campaign's custom
instructions, which stay in the campaign layer of the user message.

**Note (2026-12-11, #471).** Director mode on the device now shows the last story prompt, as this
ADR planned. The play screen's **Last prompt** view lists the messages the latest story turn
sent, each with its layers and an approximate token count (characters / 4), and copies the
exact prompt text.

- It is the narration prompt only. The request that asks whether an action needs a check is
  not shown.
- The prompt is held in the play screen's memory only. It is never saved, cached, exported,
  logged or put in a crash report, because the engine layer can name hidden places.
- It is shown only with the campaign's director mode on.

**Note (2026-12-13, #676).** Explicit mode changes what the safety layer holds, not where it is.
With a campaign's Explicit mode on, its content limits text is only the themes the player chose to
avoid and the adults-only rule (`adultsOnlyRule`), which is always sent in every mode. It is still
the protected safety layer, so campaign instructions and house rules cannot override it. With it
off, the prompt is as before. A build without Explicit mode (`AZERPG_EXPLICIT_MODE=false`) sends
the default limits for such a campaign. The SX-5 text says nothing about content or explicitness.

**Note (2026-12-24).** Current behaviour, where it differs from the text above:

- The age rule is also enforced in code, not only in the prompt: `client/lib/engine/src/age_gate.dart` refuses sexual content involving a minor in the player's input or the reply, and character ages can turn romance or Explicit mode off (#1049).
- With Explicit mode on, story turns also get the writing instruction for the campaign's heat level in the safety layer (#698).
- There is no server and no prompt preview endpoint ([ADR-010](ADR-010-standalone-distributions.md)). The **Last prompt** view shows what a story turn sent (#471, now part of Diagnostics, #956).
