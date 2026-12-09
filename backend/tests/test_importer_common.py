"""The JSON and Markdown importers read names and roles the same way."""

import json

import pytest

from app.domain.schemas import CharacterRole, DiagnosticCode, RepairStatus, SourceFormat
from app.importers.common import UNNAMED_CHARACTER, invalid_card, is_unnamed, resolve_role
from app.importers.json_character import JSONCharacterParser
from app.importers.markdown_character import MarkdownCharacterParser


def _markdown(role: str) -> str:
    return f"# Name\nAri\n\n## Role\n{role}\n"


def _json(role: str) -> str:
    return json.dumps({"name": "Ari", "role": role})


@pytest.mark.parametrize("role", ["user", "Player", "protagonist", "PC"])
def test_user_role_aliases_match_across_formats(role: str) -> None:
    assert JSONCharacterParser().parse(_json(role)).character.role == CharacterRole.USER
    assert MarkdownCharacterParser().parse(_markdown(role)).character.role == CharacterRole.USER


def test_ambiguous_role_gives_the_same_diagnostics_in_both_formats() -> None:
    from_json = JSONCharacterParser().parse(_json("sidekick"))
    from_markdown = MarkdownCharacterParser().parse(_markdown("sidekick"))
    for card in (from_json, from_markdown):
        assert card.character.role == CharacterRole.NPC
        assert [item.code for item in card.diagnostics] == [DiagnosticCode.AMBIGUOUS_ROLE]


def test_resolve_role_accepts_npc_without_a_diagnostic() -> None:
    diagnostics: list = []
    assert resolve_role(" Non-Player Character ", diagnostics) == CharacterRole.NPC
    assert diagnostics == []


@pytest.mark.parametrize(
    ("name", "unnamed"),
    [("", True), ("   ", True), (UNNAMED_CHARACTER, True), (f" {UNNAMED_CHARACTER} ", True), ("Ari", False)],
)
def test_is_unnamed(name: str, unnamed: bool) -> None:
    assert is_unnamed(name) is unnamed


def test_invalid_card_needs_review() -> None:
    card = invalid_card(
        SourceFormat.JSON, "{", source_name="a.json", message="bad", code=DiagnosticCode.INVALID_JSON
    )
    assert card.character.name == UNNAMED_CHARACTER
    assert card.character.provenance.repair_status == RepairStatus.NEEDS_REVIEW
    assert card.character.provenance.source_name == "a.json"
    assert card.diagnostics[0].requires_review
