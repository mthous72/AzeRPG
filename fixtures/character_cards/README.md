# Character card fixtures

Cards that the backend importers (`backend/app/importers/`) and the on-device parser (`client/lib/services/card_import/`) must read the same way. Two tests run every card here:

- `backend/tests/test_card_fixtures.py`
- `client/test/card_fixtures_test.dart`

## Format

Each card is a `.json`, `.md` or `.png` file. Its expected result is in a file with the same name plus `.expected.json`, for example `markdown_full.md.expected.json`.

An expected result holds the parts of a parsed card that both sides must agree on:

- **character:** `name`, `role`, `description`, `aliases`, `goals`, `personality`, `mechanical` and `extensions`, plus `provenance.source_format`, `source_name` and `repair_status`.
- **diagnostics:** `code`, `severity`, `message`, `field_path`, `source_section` and `requires_review`, in order.

Null and empty values are left out on both sides before comparing. A diagnostic with no `message` is compared without it. Use this when the message differs by platform, such as the text of a JSON syntax error.

## Adding a card

1. Add the card file. Keep it small; a PNG needs only the signature, `IHDR`, `IDAT`, its text chunks and `IEND`.
2. Write the expected result by hand, or print the backend's result and check every field:

   ```python
   # from backend/
   import json, sys; sys.path.insert(0, "tests")
   import test_card_fixtures as fx
   from pathlib import Path
   path = fx.FIXTURES / "your_card.md"
   print(json.dumps(fx.normalize(fx._parse(path).model_dump(mode="json")), indent=2))
   ```

3. Run both tests. If the device differs, fix the device parser, or fix the backend if the backend is wrong.
