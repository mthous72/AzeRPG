import base64
import struct
import zlib

from app.domain.schemas import RepairStatus, SourceFormat
from app.importers.png_character import MAX_TEXT_BYTES, PNGCharacterParser


def _chunk(chunk_type: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(chunk_type + data)
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def _png(chunk_type: bytes, data: bytes) -> bytes:
    return b"\x89PNG\r\n\x1a\n" + _chunk(chunk_type, data) + _chunk(b"IEND", b"")


def test_png_parser_extracts_json_text_and_preserves_source() -> None:
    payload = b"character\x00{\"name\":\"Mara\",\"role\":\"npc\"}"
    card = PNGCharacterParser().parse(_png(b"tEXt", payload), source_name="mara.png")
    assert card.character.name == "Mara"
    assert card.source_format is SourceFormat.PNG
    assert card.raw_content


def test_png_parser_supports_compressed_text_and_reports_missing_metadata() -> None:
    value = zlib.compress(b"{\"name\":\"Ari\",\"role\":\"user\"}")
    card = PNGCharacterParser().parse(_png(b"zTXt", b"character\x00\x00" + value))
    assert card.character.name == "Ari"
    empty = PNGCharacterParser().parse(_png(b"IEND", b""))
    assert empty.diagnostics


def _itxt(text: bytes, *, compressed: bool, language: bytes = b"", method: int = 0) -> bytes:
    """An iTXt `chara` chunk: keyword, flag, method, language, translated keyword, text."""
    body = zlib.compress(text) if compressed else text
    flag = b"\x01" if compressed else b"\x00"
    return b"chara\x00" + flag + bytes([method]) + language + b"\x00" + b"\x00" + body


def test_png_parser_inflates_compressed_itxt_cards() -> None:
    card_json = b'{"name":"Iris","role":"npc"}'
    card = PNGCharacterParser().parse(_png(b"iTXt", _itxt(card_json, compressed=True)))
    assert card.character.name == "Iris"
    assert card.source_format is SourceFormat.PNG

    encoded = base64.b64encode(card_json)
    card = PNGCharacterParser().parse(
        _png(b"iTXt", _itxt(encoded, compressed=True, language=b"en"))
    )
    assert card.character.name == "Iris"


def test_png_parser_reads_uncompressed_itxt_with_a_language_tag() -> None:
    card = PNGCharacterParser().parse(
        _png(b"iTXt", _itxt(b'{"name":"Oren","role":"npc"}', compressed=False, language=b"en-GB"))
    )
    assert card.character.name == "Oren"


def test_png_parser_skips_itxt_with_an_unknown_compression_method() -> None:
    chunk = _itxt(b'{"name":"Iris","role":"npc"}', compressed=True, method=7)
    card = PNGCharacterParser().parse(_png(b"iTXt", chunk))
    assert card.character.name == "Unnamed character"
    assert card.diagnostics


def test_png_parser_limits_compressed_itxt_output() -> None:
    bomb = _itxt(b"{" + b" " * (MAX_TEXT_BYTES + 10) + b"}", compressed=True)
    card = PNGCharacterParser().parse(_png(b"iTXt", bomb))
    assert any("too large" in d.message for d in card.diagnostics)


def test_png_parser_failure_records_png_provenance() -> None:
    card = PNGCharacterParser().parse(b"not a png", source_name="broken.png")
    provenance = card.character.provenance
    assert provenance.source_format is SourceFormat.PNG
    assert provenance.source_name == "broken.png"
    assert provenance.repair_status is RepairStatus.NEEDS_REVIEW
