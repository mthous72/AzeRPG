# Plan: load a turn's context once in DeviceTurnEngine (#575)

Written against `main` at `d18c179`.

## Outcome

A turn reads the campaign row once, plus the rows of its characters and their cards once each. The settings read from the row, the characters and the cast are worked out once and passed through every step of the turn. The many `on EngineValueError {…} on TypeError {…}` pairs become one helper. Nothing the player or the model sees changes, so the prompt baselines and engine fixtures stay as they are.

## Today (counted on `d18c179`)

A direct player turn with a check reads `campaigns/<id>` this often:

| Where | Reads |
|---|---|
| `loadCampaign` → `loadEngineCampaign` | 1 |
| provider: light reasoning (`prompt_settings`) | 1 |
| `deathSave` → `isNarrative` | 1 |
| `decideCheck`: `isNarrative`, engine rules and house rules | 2 |
| `prompt`: `isNarrative`, `isRelationship`, `_cast`, house rules and content limits, relationship start | 5 |
| (`prompt` runs again when the story is fitted to the model: +5) | |
| provider: Explicit mode (`campaignContentLimits`) | 1 |
| `save`: `_facts` → `_cast`, `isNarrative`, `_mechanics` → `_cast`, `isRelationship` | up to 4 |
| **Turn total** | **about 15, or 20 when fitted** |
| `status` after the turn: `isRelationship`, `engineCampaign` ×2, `isNarrative`, `_cast` | 5 |

Each character row is also read many times. `_character` validates a fresh `Character` on every call (user and NPC in `prompt`, `_facts`, `_continuity`, `_mechanics`, `deathSave`, `_milestone`). `_mechanicalState`, `_mechanicalCharacter` and `_checkStats` each read the card again, and `storyDetails` reads every card once more.

## Design

### `TurnContext` (new, `client/lib/services/turns/turn_context.dart`)

A turn's campaign as it stood when the turn began. It is immutable and loaded once, by `DeviceTurnEngine.loadTurn(campaignId, trace)`, which takes the place of `loadCampaign`.

- `campaign`: the engine's `Campaign`, built from the row already read. `loadEngineCampaign` is split into a read and `engineCampaignOf(row, npcState)`, so the store and the context share it.
- `row`: the stored campaign row (device shape).
- Settings read from `row`, each with the fallback its reader uses today:
  - `narrative` (Story, a row that cannot be read counts as Rules)
  - `relationship`
  - `houseRules`
  - `engineRules`
  - `contentLimits` (with `explicitModeAllowed`)
  - `relationshipStart`
  - `lightReasoning`
- `user`, `npc`: the validated `Character`s, or null as `_character` returns today.
- `cast`: the other NPCs, as `_cast` builds them from the row and the two characters.
- `cards`: the card row of each of these characters, by ID, read once. `_mechanicalState`, `_mechanicalCharacter`, `_checkStats`, `storyDetails` and `openingContext`'s greetings read from here.
- `charactersReadable`: false when a character or card failed to validate while loading. Today that failure surfaces only in the step that reads it, so it is kept and raised at the same point (see Decisions).

Mechanical states, facts, places, the outline and the story summary are **not** cached. They are engine state that the turn reads at its own steps, and the turn's own save writes some of them. Today's reads of them stay as they are.

### `DeviceTurnEngine`

- `loadTurn(campaignId, trace) → TurnContext` replaces `loadCampaign`. Not found and unreadable map to `campaignNotFound` and `campaignInvalid`, as now.
- `openingContext`, `prompt`, `decideCheck`, `deathSave` and `save` take `TurnContext turn` in place of `Campaign campaign`. Inside them, every `isNarrative(campaign.id)`, `isRelationship`, `_store.campaign`, `_character`, `_cast` and card read becomes a field of `turn`.
- The private helpers that took `campaign.id` (`_facts`, `_continuity`, `_mechanics`, `_milestone`, `_mechanicalCharacter`, `_mechanicalState`, `_checkStats`) take the context, or the card from it.
- The public `isNarrative(campaignId)` and `isRelationship(campaignId)` stay, for the one-off callers outside a turn (`loadTurns`, `_pacing`). `status(campaignId)` and `factNames(campaignId)` load one context and use it, so `status` reads the row once.
- `_orNull`: `Future<T?> _orNull<T>(Future<T> Function() read)` returns null on `EngineValueError` or `TypeError`. A sync twin, and an `_or(read, fallback)` form for the places that fall back to `const MoveChanges()` and similar, replace the repeated pairs. `_readable`, the one that rethrows as `campaignInvalid`, stays.

### Providers

- `DirectTurnProvider.play`: one `loadTurn`, for an opening and for a player's turn. `lightReasoning` and the Explicit flag come from it, so the provider stops reading `store.campaign`. The context is passed to every engine call, including both builds of `prompt`.
- `OfflineTurnProvider`: `loadTurn` once, passed to `openingContext` and `save`.
- `test/support/long_campaign.dart`: follows the new signatures.

### Not changed

- `ModelRouter.forCampaign`, `backupFor` and `nsfwFallbackFor` read the campaign's model choice themselves. That is a separate service, so they stay as they are and are left out of the count.
- `loadTurns`, `loadScene` and `loadPlace` are separate calls from the play screen, outside a turn. Each reads the row at most once.
- No behaviour, prompt text, saved shape or schema changes.

## Steps

1. Split `loadEngineCampaign` into `engineCampaignOf(row, npcState)` plus the read (`engine_campaign.dart`).
2. Add `TurnContext` and `DeviceTurnEngine.loadTurn`, building the characters, cast and cards with the same rules and fallbacks as `_character` and `_cast`.
3. Move `openingContext`, `prompt`, `decideCheck`, `deathSave` and `save`, and their helpers, onto the context. Remove `loadCampaign`.
4. Rework `status` and `factNames` to load one context each.
5. Add `_orNull` and `_or`, and replace the repeated catch pairs.
6. Update `DirectTurnProvider`, `OfflineTurnProvider` and `test/support/long_campaign.dart`.
7. Tests (new `test/turn_context_test.dart`): a `MemoryDatabase` that counts `get('campaigns', …)`. Assert one campaign read for:
   - a Rules player turn with a check and a death save
   - a turn whose story is fitted (the prompt is built twice)
   - an opening
   - an offline turn
   - `status`

   Also cover a context whose NPC card cannot be read: the prompt fails with `campaign_invalid` as before, and the check is still decided.
8. Docs: update the doc comment on `DeviceTurnEngine` (the three steps), and `docs/architecture` if it names `loadCampaign`.
9. `pwsh tools/check.ps1`. The prompt baselines and `test/engine` must pass unchanged.

## Acceptance criteria → evidence

| Criterion | Evidence |
|---|---|
| One campaign read per turn | `turn_context_test.dart` read counts (direct, fitted, opening, offline, status) |
| Engine tests unchanged | `test/engine/**` and the prompt baselines are not edited, and they pass |
| `_orNull` for the repeated catches | `device_turn_engine.dart` has no `on EngineValueError` pair outside `_orNull`, `_or` and `_readable` |

## Decisions made autonomously

1. **Characters cached with the row.** The ticket's "and the cast" covers the user, the NPC and the other NPCs, so all three are loaded once. Their card rows are cached too, because the mechanical state and check stats read the card each time. *Revisit if* a turn step ever edits a card mid-turn; none does today.
2. **Engine state is not cached.** Mechanical states, facts, places, the outline and the summary are left out of the context. The turn's own save writes them, and reading them at each step is the current, correct behaviour. *Revisit* only for a measured cost.
3. **Unreadable characters fail where they fail today.** A character that cannot be validated does not fail `loadTurn`. Instead `charactersReadable` is false: `prompt` and `openingContext` throw `campaign_invalid` as now, while `decideCheck`, `deathSave` and the parts of `save` that tolerate it still do. That keeps behaviour identical. *Revisit if* we would rather fail the turn up front, which would be a behaviour change.
4. **`loadCampaign` is removed, not kept beside `loadTurn`.** Its only callers are the two providers and `long_campaign.dart`. Two ways in would let a caller skip the context. *Revisit* never, unless an outside caller appears.
5. **`status` reads the row once, as its own call.** The ticket counts the status line's reads. It is a separate call after the turn, so it loads its own context, not the turn's. *Revisit if* the provider should hand the turn's context to the status line, which is not worth the coupling now.
6. **`ModelRouter` reads are out of scope.** It is its own service with its own settings lookup. *Revisit* in #576 (provider clients), which reworks that layer.
7. **The public `isNarrative` and `isRelationship` are kept** for the callers outside a turn (`loadTurns`, `_pacing`), so they keep a one-line API.

## Found while implementing

- **Each card read the campaign row again.** `LocalTurnStore.character` goes through `CampaignCards.card`, which reads the campaign row to find the campaign's own copy of the card. `loadTurn` now reads the cards with `characterIn(row, id)`, so they share the one read.
- **The undo snapshot reads the row too.** `LocalTurnStore.saveTurn` records the stored campaign row (house rules and engine rules) in the turn's snapshot, and read it twice on a campaign's first turn. It now reads the row once per save, and that read is kept **fresh**, not taken from the context. If the player edits the campaign while a turn plays, an undo still restores that edit. So a saved turn reads the row twice: once in `loadTurn`, once for the snapshot. Everything between those two reads none. The tests assert exactly that.
- **`_mechanics` with an unreadable character.** It used to throw out of `save` when the player character or the NPC could not be validated. It now changes nothing, as it already did for a missing character. That path is only reachable by an offline turn, because a direct turn fails earlier in `prompt`.

