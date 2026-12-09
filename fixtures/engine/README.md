# Engine fixtures

Cases that the backend's campaign engine (`backend/app/engine`, `backend/app/domain`) and the device's port of it (`client/lib/engine`) must answer the same way. The backend is the reference: its answers are written here, and the port is checked against them (ADR-009).

Four tests use these files:

- `backend/tests/test_engine_fixtures.py`: the files are what the backend gives today.
- `client/test/engine/parity_test.dart`: the port gives the same result for every case.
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
| `schemas.json` | A description of every backend model, not a list of cases |

## Results

A value is compared as the JSON the backend writes for it (`model_dump(mode="json")`). A whole number and a decimal one are different values here: `1` is not `1.0`.

- **Errors:** `kind` is `validation`, `invalid_input`, `conflict`, `turn_context` or `turn_generation`. A validation error lists every problem in order with its `type`, `loc` and `msg`. Problems with a UUID or a timestamp are compared by `type` family and `loc` only, because their messages come from the parsing library.
- **Numbers that are not finite** are written as `{"$float": "inf"}`, `"-inf"` or `"nan"`.
- **New IDs and the time:** each case is run twice on each side, and every string that differs between the runs is replaced: an ID by `<id:1>`, `<id:2>` and so on in order of appearance, anything else by `<now>`. Anything but a string that differs between runs is a failure.

## Operations

`run_case` in `backend/tools/engine_fixtures.py` and `runCase` in `client/test/engine/support.dart` hold the same list. To add an operation, add it to both.

`constants`, `validate`, `text`, `float_repr`, `float_map_repr`, `json_loads`, `randints`, `context.assemble`, `context.load`, `context.turn_prompt`, `history.from_turns`, `output.parse`, `output.stream`, `turns.build`, `turns.apply`, `beats.transition`, `rules.resolve`, `mechanics.apply`, `npc.apply`, `continuity.generate`, `pacing.suggest`, `outline.prompt`, `outline.generate`, `outline.with_change`.

## Changing the cases

The files are written by a tool. Do not edit them by hand.

1. Add or change a case in `backend/tools/engine_fixtures.py`.
2. From `backend/`, run `python tools/engine_fixtures.py`.
3. Read the new `expected` values: they are what the backend does, which is not always what was meant.
4. Run the backend test and the client's `test/engine` tests.

A change to a backend model changes `schemas.json` the same way. The schema test then fails until the port is changed to match.

## Where the port differs

These are deliberate, and no case here covers them:

- **IDs of stored things.** The device's own IDs are not UUIDs, so the port accepts any non-empty text for the ID of a campaign, character, turn and other things the device stores (`_deviceIds` in the schema test lists every such field). IDs the engine makes are still UUIDs.
- **Unassigned characters.** Python's `repr` escapes code points that Unicode has not assigned. The port does not, so text holding one can differ where a value is shown with `repr` (emotion names in the prompt).
- **Very large numbers and deep nesting.** In JSON from a model, a whole number beyond 64 bits is read as a float, and nesting stops at 500 levels. Text holding a whole number beyond 64 bits is an error in a field with no limit, where the backend keeps the number.
- **A relationship's default value.** The backend holds the whole number 0 until the state is written, and writes `0.0`. The port holds one form and keeps `0`, so the prompt shows it as the backend's does. Both read either form back as `0.0`. The parity test allows this one difference by name.
- **Numbers that are not finite.** A model's reply can hold `NaN` or `Infinity` in a proposal's data, and both engines keep it. Python writes it to JSON; Dart's `jsonEncode` refuses. Whatever stores a turn must deal with it.
- **Dates at the ends of the calendar.** A timestamp that leaves years 1 to 9999 when converted to UTC is a validation error. The backend fails with an `OverflowError`.
- **Web.** A browser cannot tell `1` from `1.0`. The port is for Android and desktop, and its tests run on the Dart VM.
