# Lorebook fixtures

Standalone lorebook files that **Import lorebook** on the Places page (#357) must read as expected. `client/test/lorebook_importer_test.dart` runs every `.json` file here through `LorebookImporter.read` and checks it against the file with the same name plus `.expected.json`.

## The World Info format

SillyTavern keeps world lore in World Info files, separate from any card. A World Info file is a JSON object whose `entries` is an object keyed by number (`"0"`, `"1"`, ...), read in numeric order. Each entry has:

- `key`: the trigger keywords. One written as `/.../flags` is a regular expression and is left out.
- `comment`: the entry's title, used as its name. An entry with no title is named by its first plain keyword; one with neither is skipped as unnamed.
- `content`: the text. Lines starting with `@@` are SillyTavern directives and are left out.
- `constant`: always in the prompt. Kept: a constant lore entry is shown to the player and pinned.
- `disable`: a disabled entry is skipped.
- Activation settings (`keysecondary`, `selective`, `selectiveLogic`, `order`, `position`, `depth`, `probability`, `useProbability`, `excludeRecursion`, `group`, `displayIndex`, `uid`) are ignored. The engine decides what goes in the prompt.

A card's embedded lorebook (`character_book`, with `entries` as a list and `keys`, `name` and `enabled`) can be imported the same way; `fixtures/character_cards/README.md` describes it.

## Expected results

An expected result holds the book's `name` (its `name` field, else the file name without `.json`), its `shape`, the entries the review lists (`name`, `keys`, `content`, `constant`), and the counts of `disabled`, `unnamed` and `over_limit` entries.

## Files

- `world_info_saltmere.json`: places (Saltmere, The Lantern Inn), lore (The Brine Guild, with a `@@` line; The Long Storm, `constant`), Drowned Isle (no title and a regular expression key, so named by its plain keyword), a disabled entry (Smugglers' Cave) and an unnamed instruction entry.

The files were written for these fixtures; no shared lorebook is copied here (ADR-005).
