# #989: ordering the prompt for a longer cacheable prefix

## Where the prefix breaks today

A turn is one `system` message and one `user` message (ADR-006, #527). The system message is `[engine] [sx5] [rules] [safety]` and then `[this turn]`; the user message is `[campaign] [character] [scene] [Story so far] [Recent turns]` and the action. `[this turn]` changes every turn (speaker list, and the director-only pinned facts, facts and places the turn names), so a prefix cache matches only up to its first line: the 2,411 tokens of engine, SX-5, rules and safety. Everything after it, including the campaign and character layers that never change and the recap that changes every 10 turns, is a miss.

Real runs agree with this: the provider's cached share is 33-34% of the prompt for Haiku (1004 run), and 36% of the turn-200 prompt is the identical prefix (#985).

## What reordering can and cannot do

Layers at turn 200 in the long fixture (estimated tokens): static system 2,411, `[this turn]` 444, campaign 32, character 46, scene 910, recap 1,083, recent turns 1,710, action 31.

| Layout | Stable prefix | Share of the prompt |
|---|---|---|
| Today | 2,411 | 36% |
| Reorder inside the user message only (campaign, character, recap, then scene and recent turns) | 2,411 | 36%: nothing changes, `[this turn]` still sits in front of it and differs each turn |
| Move `[this turn]` to the end of the user message, and put campaign, character and recap first | 3,572 (recap changes every 10 turns) | about 53% |

So the issue's estimate (about 55%) holds, but only for the third layout. The campaign and character layers are small in the fixture (78 tokens); the gain is almost all the recap (about 1,100 tokens). A campaign with long character prose would gain more.

## Why it is not just an order change

The third layout moves director-only text (hidden pinned facts, hidden facts, hidden places, the NPC's private notes, the speaker list) from the `system` message into the `user` message. ADR-006 and its 2026-12-10 and 2026-12-12 notes put exactly these in the system message on purpose: the player must not read them, they carry "do not reveal" instructions, and user-authored text (imported cards, lorebooks) must never share a message with protected layers, so it cannot pose as engine instructions. Stored text is cut to one line and sanitised (#521), which limits injection, but the boundary is the ADR's, not an implementation detail.

The other ways to keep the boundary:
- A mid-conversation `system` message after the static user part. Not every provider takes one (Anthropic's `system` is a single top-level field), so it would need a per-provider layout.
- Moving the campaign and character layers into the system message. This breaks "user-authored text never shares a message with the protected layers", and is worse.

## Recommendation

Do not change the order now. The saving is real but modest (cost only, not tokens, about 17 percentage points more of the prompt cached, and only on providers that cache a prefix), and every route either overturns an ADR-006 decision or needs per-provider message layouts. If the player wants it anyway, the smallest honest version is the third layout behind an ADR-006 amendment, tested by the memory probes (`tool/measure/memory_probes_test.dart`, must not lose a probe) and by a real run that shows the cached share rise; it should be reviewed by the player before it merges, as the issue says.

Nothing was changed in the code and no model was called for this write-up.
