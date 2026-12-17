# #835 NPC action draw: research gate note

Gate (from the issue): can a cheap model return parseable, rule-following,
varied weighted NPC candidates? Harness:
`client/tool/playtest/npc_intent_gate_playtest_test.dart`. Raw replies are in
the `2026-12-17-npc-intent-gate-*-raw.md` files beside this note.

| Model | Parsed | Rule-compliant | Distinct top actions | Latency | Cost/call |
|---|---|---|---|---|---|
| anthropic/claude-haiku-5.5 | 5/5 | 5/5 | 10/10 | ~4.7 s | ~$0.0005 |
| qwen/qwen4-35b-a3b | 5/5 | 4/5 | 10/10 | ~1.9–5.0 s | ~free tier |

Result: **passed**. The engine reader drops rule breaches (extra askers) and
asks again on an unreadable reply, so Qwen's one slip is handled.

Caveat: Haiku's top pick for Brann was "his cousin's boat went missing" in 4 of
5 runs. The draw (weights, not top pick) is what spreads the behaviour.

Predictability check (#834 note): NPCs answered 10/10 reply turns in every
setup, so the gate to build #835 stayed open.

Not run: a full end-to-end playtest with the option on. Unit and provider tests
cover the flow; the latency is the measured cost of the extra call.
