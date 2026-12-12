# Character card fixtures

Cards that the on-device parser (`client/lib/services/card_import/`) must read as expected. `client/test/card_fixtures_test.dart` runs every card here.

The parser was ported from the backend's importers, which ran the same cards until the backend was retired in #304 (ADR-010).

## Format

Each card is a `.json`, `.md` or `.png` file. Its expected result is in a file with the same name plus `.expected.json`, for example `markdown_full.md.expected.json`.

An expected result holds the parts of a parsed card that are checked:

- **character:** `name`, `role`, `description`, `aliases`, `goals`, `personality`, `mechanical` and `extensions`, plus `provenance.source_format`, `source_name` and `repair_status`.
- **diagnostics:** `code`, `severity`, `message`, `field_path`, `source_section` and `requires_review`, in order.

Null and empty values are left out of both before comparing. A diagnostic with no `message` is compared without it. Use this when the message differs by platform, such as the text of a JSON syntax error.

## Adding a card

1. Add the card file. Keep it small; a PNG needs only the signature, `IHDR`, `IDAT`, its text chunks and `IEND`.
2. Write the expected result by hand. Check every field against what the card should give, not only what the parser gives today.
3. Run the test. If the parser differs, fix the parser, or the expected result if it was wrong.

## Lorebooks

Character cards can describe places (#356) and other lore (#474). Two cards here cover how the parser reads them:

- `json_chara_v2_lorebook.json` is a Chara Card v2 card with an embedded lorebook, `data.character_book`: `{name, scan_depth, token_budget, recursive_scanning, extensions, entries: [...]}`, where each entry has `keys`, `content`, `extensions`, `enabled` and `insertion_order`, and may have `name`, `comment`, `id`, `priority`, `position` and `constant`. The parser keeps the book whole under `extensions.character_book` and reports disabled, unnamed and shortened entries as diagnostics; the lorebook review reads the entries later. Its entries are places (Ashford Market, The Drowned Chapel) and lore (Captain Ilsa Brand, The Tidewardens, Saltgate Road, named by its `comment` and keyed `the road` once its regular expression key is left out, and The Great Flood, `constant`); Old Lighthouse is disabled and never reviewed. The done-when test of #474 (`client/test/card_lore_campaign_test.dart`) keeps the first two as places and the rest as lore.
- `markdown_locations.md` has a `# Locations` section (`# Places` works too). Each list item is one place: `Name: description`, with an optional trailing `(also: a, b)` for other names. A line that is not a list item continues the previous item's description. The parser keeps the section as written under `extensions.markdown_locations`.

Both cards were written for these fixtures; no shared card is copied here (ADR-005).
