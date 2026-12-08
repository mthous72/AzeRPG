"""Untrusted cards must fail fast with a diagnostic, not stall or crash (#105)."""

import struct
import time
import zlib
from collections.abc import Callable
from typing import Any, TypeVar

from fastapi.testclient import TestClient

from app.domain.schemas import DiagnosticCode
from app.importers.json_character import MAX_NESTING_DEPTH, JSONCharacterParser
from app.importers.markdown_character import MarkdownCharacterParser
from app.importers.png_character import MAX_TEXT_BYTES, MAX_TEXT_CHUNKS, PNGCharacterParser
from app.main import create_app

TIME_LIMIT_SECONDS = 2.0
T = TypeVar("T")


def _chunk(chunk_type: bytes, data: bytes, crc: int | None = None) -> bytes:
    if crc is None:
        crc = zlib.crc32(chunk_type + data)
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def _png(*chunks: bytes) -> bytes:
    return b"\x89PNG\r\n\x1a\n" + b"".join(chunks) + _chunk(b"IEND", b"")


def _codes(card: object) -> set[DiagnosticCode]:
    return {item.code for item in card.diagnostics}  # type: ignore[attr-defined]


def _timed(action: Callable[..., T], *args: Any, **kwargs: Any) -> T:
    started = time.perf_counter()
    result = action(*args, **kwargs)
    assert time.perf_counter() - started < TIME_LIMIT_SECONDS
    return result


def test_markdown_heading_with_long_whitespace_run_is_linear() -> None:
    hostile = "# a" + " " * 200_000 + "b"
    card = _timed(MarkdownCharacterParser().parse, hostile)
    assert "markdown_sections" in card.character.extensions


def test_markdown_stat_line_with_long_whitespace_run_is_linear() -> None:
    hostile = "# Stats\n- " + " " * 200_000 + "x" + " " * 200_000 + "\n"
    _timed(MarkdownCharacterParser().parse, hostile)


def test_markdown_still_trims_headings_and_fields() -> None:
    card = MarkdownCharacterParser().parse(
        "##   Name   \nMara\n# Role\nnpc\n# Stats\n- HP :  12  \n*AC: 14\n"
    )
    assert card.character.name == "Mara"
    assert card.character.mechanical is not None
    assert card.character.mechanical.hit_points_current == 12
    assert card.character.mechanical.armor_class == 14


def test_png_zlib_bomb_is_rejected_without_inflating_it() -> None:
    bomb = zlib.compress(b" " * (MAX_TEXT_BYTES * 4), 9)
    content = _png(_chunk(b"zTXt", b"chara\x00\x00" + bomb))
    card = _timed(PNGCharacterParser().parse, content)
    assert DiagnosticCode.UNSUPPORTED_FIELD in _codes(card)
    assert "too large" in card.diagnostics[0].message


def test_png_text_budget_is_shared_across_chunks() -> None:
    half = zlib.compress(b"x" * (MAX_TEXT_BYTES // 2 + 1))
    content = _png(
        _chunk(b"zTXt", b"a\x00\x00" + half),
        _chunk(b"zTXt", b"b\x00\x00" + half),
    )
    card = PNGCharacterParser().parse(content)
    assert "too large" in card.diagnostics[0].message


def test_png_rejects_too_many_text_chunks() -> None:
    chunks = [_chunk(b"tEXt", b"k\x00v") for _ in range(MAX_TEXT_CHUNKS + 1)]
    card = PNGCharacterParser().parse(_png(*chunks))
    assert "text chunks" in card.diagnostics[0].message


def test_png_rejects_text_chunk_with_bad_crc() -> None:
    payload = b'chara\x00{"name":"Mara","role":"npc"}'
    card = PNGCharacterParser().parse(_png(_chunk(b"tEXt", payload, crc=0)))
    assert card.character.name == "Unnamed character"
    assert "CRC" in card.diagnostics[0].message


def test_json_out_of_range_numbers_return_a_diagnostic() -> None:
    for number in ("1e999", "-1e999"):
        card = JSONCharacterParser().parse(
            '{"name":"Mara","role":"npc","stats":{"hp":' + number + "}}"
        )
        assert _codes(card) == {DiagnosticCode.INVALID_NUMERIC_VALUE}


def test_json_integers_beyond_the_digit_limit_return_a_diagnostic() -> None:
    card = JSONCharacterParser().parse('{"name":"Mara","level":1' + "0" * 5000 + "}")
    assert _codes(card) == {DiagnosticCode.INVALID_NUMERIC_VALUE}


def test_png_with_hostile_json_returns_a_diagnostic() -> None:
    for payload in ('{"name":"A","level":1e999}', "[" * 100_000 + "]" * 100_000):
        content = _png(_chunk(b"tEXt", b"chara\x00" + payload.encode()))
        card = _timed(PNGCharacterParser().parse, content)
        assert card.diagnostics


def test_json_non_standard_constants_are_rejected() -> None:
    for constant in ("NaN", "Infinity", "-Infinity"):
        card = JSONCharacterParser().parse('{"name":"Mara","level":' + constant + "}")
        assert _codes(card) == {DiagnosticCode.INVALID_NUMERIC_VALUE}


def test_json_deep_nesting_returns_a_diagnostic() -> None:
    for depth in (MAX_NESTING_DEPTH + 1, 100_000):
        content = '{"name":"Mara","x":' + "[" * depth + "]" * depth + "}"
        card = _timed(JSONCharacterParser().parse, content)
        assert _codes(card) == {DiagnosticCode.UNSUPPORTED_FIELD}
        assert "nested" in card.diagnostics[0].message


def test_json_nesting_at_the_limit_is_accepted() -> None:
    depth = MAX_NESTING_DEPTH - 1
    content = '{"name":"Mara","role":"npc","x":' + "[" * depth + "]" * depth + "}"
    card = JSONCharacterParser().parse(content)
    assert card.character.name == "Mara"
    assert not card.diagnostics


def test_preview_endpoint_returns_200_with_diagnostics_for_attack_inputs() -> None:
    client = TestClient(create_app())
    for body in (
        {"format": "json", "content": '{"name":"A","stats":{"hp":1e999}}'},
        {"format": "json", "content": "[" * 100_000 + "]" * 100_000},
        {"format": "markdown", "content": "# a" + " " * 200_000 + "b"},
    ):
        response = _timed(client.post, "/api/v1/characters/preview", json=body)
        assert response.status_code == 200, response.text
        assert response.json()["diagnostics"]
