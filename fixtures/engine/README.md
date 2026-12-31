# Engine fixtures

Cases that the device's campaign engine (`client/lib/engine`) must answer as the Python backend's engine did. The engine was ported from the backend (ADR-009), and the backend wrote these answers. The backend was retired in #304 (ADR-010), so the answers are now frozen: they are the reference the engine is held to. The backend's code, including the tool that wrote these files (`backend/tools/engine_fixtures.py`), is in the git history before #304.

Three tests use these files:

- `client/test/engine/parity_test.dart`: the engine gives the same result for every case.
- `client/test/engine/schema_parity_test.dart`: every model in the port has the backend's fields, types, limits and defaults (`schemas.json`).
- `client/test/engine/engine_test.dart`: the port's own API, and what the shared cases cannot hold.

## Files

Each case file is `{"cases": [...]}` with one case per line, in ASCII. A case has:

- `name`: unique in its file.
- `op`: what to run (see below).
- `input`: the JSON given to it.
- `expected`: `{"ok": value}`, or `{"error": {...}}` for a failure the engine names.

| File | Holds |
|------|-------|
| `constants.json` | Limits, defaults, fixed prompt text and enum values |
| `coercion.json` | How each field type reads its input, and the errors it gives |
| `ids_and_times.json` | UUID and timestamp forms |
| `models.json` | Every model: defaults, limits, cross-field checks, retired fields |
| `text.json` | Python's whitespace, lengths, slices, `repr`, JSON reading and seeded dice |
| `context.json` | Prompt layers, budgets, loading a campaign's context, turn prompts |
| `history.json` | Recent turns and the recap |
| `turn_output.json` | Parsing a model's reply, whole and streamed |
| `turns.json` | Building a turn from a reply and applying it |
| `engines.json` | Beat transitions, checks, mechanics, NPC state, recap, pacing, outlines |
| `schemas.json` | A description of every backend model as it was at #304, not a list of cases |

## Results

A value is compared as the JSON the backend wrote for it (`model_dump(mode="json")`). A whole number and a decimal one are different values here: `1` is not `1.0`.

- **Errors:** `kind` is `validation`, `invalid_input`, `conflict`, `turn_context` or `turn_generation`. A validation error lists every problem in order with its `type`, `loc` and `msg`. Problems with a UUID or a timestamp are compared by `type` family and `loc` only, because their messages come from the parsing library.
- **Numbers that are not finite** are written as `{"$float": "inf"}`, `"-inf"` or `"nan"`.
- **New IDs and the time:** each case is run twice, and every string that differs between the runs is replaced: an ID by `<id:1>`, `<id:2>` and so on in order of appearance, anything else by `<now>`. Anything but a string that differs between runs is a failure.

## Operations

`runCase` in `client/test/engine/support.dart` holds the list. The backend's `run_case` held the same one.

`constants`, `validate`, `text`, `float_repr`, `float_map_repr`, `json_loads`, `randints`, `context.assemble`, `context.load`, `context.turn_prompt`, `history.from_turns`, `output.parse`, `output.stream`, `turns.build`, `turns.apply`, `beats.transition`, `rules.resolve`, `mechanics.apply`, `npc.apply`, `continuity.generate`, `pacing.suggest`, `outline.prompt`, `outline.generate`, `outline.with_change`.

## Changing the cases

With the backend gone, no tool writes these files. They hold the behaviour that existing campaigns were played with, so most engine changes should leave them alone:

- **New behaviour** goes in device-only engine files, with its own tests in `client/test/engine` (ADR-009). It needs no case here.
- **A deliberate change to existing behaviour** is made by editing the affected `expected` values by hand, in the same pull request, and saying why in its description. Keep each file's layout: one case per line, in ASCII.
- **A failing case you did not mean to change** is a regression in the engine. Fix the engine, not the case.

The same goes for `schemas.json`: change a model's entry only when the model is meant to change.

### Changed by hand

- **#432:** `Campaign.primary_npc_id` is optional on the device, because a simple-mode campaign may have no primary NPC. In `models.json`, the case "campaign missing fields" no longer lists a missing `primary_npc_id`. `schemas.json` is unchanged: `_deviceOptional` in the schema test lists the field instead.
- **#519:** a proposal that fails validation is left out and the turn is kept (ADR-003, amended 2026-12-12). In `turns.json`, the `turns.build` cases "invalid proposal", "proposal with unknown field" and "proposal text with half a surrogate pair" now give the turn with no proposals, where the backend failed with `model_invalid_update`. The `turns.apply` cases "out of range", "unknown field" and "null field" give the turn and campaign with nothing applied, and "first is applied, second is rejected" applies the first proposal alone.
- **#527:** a story turn's prompt is one system message and one user message, so strict chat templates on local servers accept it. In `context.json`, the four `context.turn_prompt` cases give the campaign context, the earlier turns and the player's action as one user message, joined with a blank line, where the backend sent each as its own; `text` changes to match. The text the model gets is otherwise the same.
- **#532:** the system message puts the engine text that changes from turn to turn (the active beat's contracts, the mechanics, hidden pinned facts, hidden lore, hidden places and the scene's planned place) after the safety layer, under `[this turn]`, so the text before it is the same on every turn and can be cached. No case here changed: the cases have none of that text, since the backend sent none of it, so their layers, `protected_text` and turn prompts are byte for byte the same. The new order is covered by the port's own tests (`client/test/engine`, `client/test/prompt_caching_test.dart`) and by the long campaign's `next-prompt.txt` (`fixtures/campaigns/README.md`).
- **#605:** a number field refuses NaN and infinity, which Dart's `jsonEncode` cannot store, with `finite_number` ("Input should be a finite number"), as a whole-number field already did. The backend accepted the words `inf`, `infinity` and `nan` (any case, with a sign) and text too large for a float, such as `1e400`. In `coercion.json`, the cases "float 19" to "float 25", "float 45" and "float 55" to "float 57" now give `finite_number` where the backend gave a range error, and the matching "free float" cases give `finite_number` where the backend kept the value. In `models.json`, "npc updates 7" gives `finite_number` where the backend gave `less_than_equal`. The `json_loads` and `output.parse` cases that read `NaN` or `Infinity` are unchanged: the parser still keeps them, and the model refuses them.
- **#600:** an NPC's memory is a campaign fact, not part of the NPC's state. In `engines.json`, the `npc.apply` cases "npc: memory" and "npc: memory with its own id" keep no new memory in `memories` and none in the `update_history` entry's `updates` (the other fields apply as before, and the memory is still checked). In `turns.json`, the `turns.apply` case "memory is added" likewise adds no memory to the state or its history; the turn records the fact (see `applyFactProposals`, `client/test/engine/npc_memory_facts_test.dart`). In `constants.json` and `context.json`, the engine instructions no longer list `memory` among the `npc_state` fields, and the character layer has no `NPC memories:` line (the memories reach the prompt as known facts). `schemas.json` is unchanged: `NpcState.memories` and `NpcStateUpdates.memory` are still read, to upgrade older rows and accept an older reply.
- **2026-12-11, default model:** in `constants.json`, `default_model` is `anthropic/claude-haiku-5.5`, not the backend's `openai/gpt-4o-mini`. In play-tests gpt-4o-mini narrated in a choose-your-own-adventure style and Haiku did not. A campaign that leaves its model unset now plays on Haiku.
- **2026-12-25, default model:** in `constants.json`, `default_model` is now `qwen/qwen4-35b-a3b` (#1192). A campaign saved before then with no model of its own keeps Haiku: the database upgrade writes it in.
- **2026-12-31, default model:** in `constants.json`, `default_model` is now `deepseek/deepseek-v4.1-flash-1214` (#1478). A campaign saved before then with no model of its own keeps Qwen4 35B, or Haiku as above.

## Where the port differs

These are deliberate, and no case here covers them:

- **IDs of stored things.** The device's own IDs are not UUIDs, so the port accepts any non-empty text for the ID of a campaign, character, turn and other things the device stores (`_deviceIds` in the schema test lists every such field). IDs the engine makes are still UUIDs.
- **Unassigned characters.** Python's `repr` escapes code points that Unicode has not assigned. The port does not, so text holding one can differ where a value is shown with `repr` (emotion names in the prompt).
- **Very large numbers and deep nesting.** In JSON from a model, a whole number beyond 64 bits is read as a float, and nesting stops at 500 levels. Text holding a whole number beyond 64 bits is an error in a field with no limit, where the backend keeps the number.
- **A relationship's default value.** The backend holds the whole number 0 until the state is written, and writes `0.0`. The port holds one form and keeps `0`, so the prompt shows it as the backend's does. Both read either form back as `0.0`. The parity test allows this one difference by name.
- **Numbers that are not finite.** A model's reply can hold `NaN` or `Infinity` in a proposal's data. The parser keeps it, as the backend's did, but `buildTurn` leaves out a proposal holding one, because Dart's `jsonEncode` cannot store it (#519). Python wrote it to JSON. A number field refuses one, whether written as a number or as text such as `"nan"` (#605, under "Changed by hand"), so an NPC update holding one is dropped and the turn is kept, and an import holding one is refused.
- **Dates at the ends of the calendar.** A timestamp that leaves years 1 to 9999 when converted to UTC is a validation error. The backend fails with an `OverflowError`.
- **Web.** A browser cannot tell `1` from `1.0`. The port is for Android and desktop, and its tests run on the Dart VM. There is no web build (ADR-010).
