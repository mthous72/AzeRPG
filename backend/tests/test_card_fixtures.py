"""The shared character-card fixtures, which the client's on-device parser
also runs (client/test/card_fixtures_test.dart), give the expected results
(#197)."""

import json
from pathlib import Path
from typing import Any

import pytest

from app.domain.schemas import CharacterCard
from app.importers.json_character import JSONCharacterParser
from app.importers.markdown_character import MarkdownCharacterParser
from app.importers.png_character import PNGCharacterParser

FIXTURES = Path(__file__).resolve().parents[2] / "fixtures" / "character_cards"
CHARACTER_KEYS = (
    "name", "role", "description", "aliases", "goals", "personality", "mechanical", "extensions",
)
PROVENANCE_KEYS = ("source_format", "source_name", "repair_status")
DIAGNOSTIC_KEYS = ("code", "severity", "message", "field_path", "source_section", "requires_review")
CARDS = sorted(
    path for path in FIXTURES.iterdir()
    if path.suffix in {".json", ".md", ".png"}
    and not path.name.endswith(".expected.json")
    and path.name != "README.md"
)


def _prune(value: Any) -> Any:
    """`value` without null or empty entries, as both test suites compare it."""
    if isinstance(value, dict):
        pruned = {key: _prune(item) for key, item in value.items()}
        return {key: item for key, item in pruned.items() if item not in (None, "", [], {})}
    if isinstance(value, list):
        return [_prune(item) for item in value]
    return value


def normalize(card: dict[str, Any]) -> dict[str, Any]:
    """The parts of a parsed card that the backend and the device must agree on."""
    character = card["character"]
    provenance = character["provenance"]
    return _prune({
        "character": {
            **{key: character.get(key) for key in CHARACTER_KEYS},
            "provenance": {key: provenance.get(key) for key in PROVENANCE_KEYS},
        },
        "diagnostics": [
            {key: diagnostic.get(key) for key in DIAGNOSTIC_KEYS}
            for diagnostic in card["diagnostics"]
        ],
    })


def _parse(path: Path) -> CharacterCard:
    if path.suffix == ".png":
        return PNGCharacterParser().parse(path.read_bytes(), source_name=path.name)
    text = path.read_text(encoding="utf-8")
    if path.suffix == ".md":
        return MarkdownCharacterParser().parse(text, source_name=path.name)
    return JSONCharacterParser().parse(text, source_name=path.name)


def test_every_card_has_an_expected_result() -> None:
    assert len(CARDS) >= 18
    for path in CARDS:
        assert path.with_name(path.name + ".expected.json").exists(), path.name


@pytest.mark.parametrize("path", CARDS, ids=lambda path: path.name)
def test_card_fixture(path: Path) -> None:
    expected = json.loads(path.with_name(path.name + ".expected.json").read_text(encoding="utf-8"))
    actual = normalize(_parse(path).model_dump(mode="json"))
    # A message that differs by platform (such as a JSON syntax error) is left
    # out of the expected result and not compared.
    for want, got in zip(expected.get("diagnostics", []), actual.get("diagnostics", [])):
        if "message" not in want:
            got.pop("message", None)
    assert actual == expected
