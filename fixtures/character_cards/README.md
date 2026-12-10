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
