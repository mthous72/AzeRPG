import struct
import zlib

from app.domain.schemas import SourceFormat
from app.importers.png_character import PNGCharacterParser


def _png(chunk_type: bytes, data: bytes) -> bytes:
    return b"\x89PNG\r\n\x1a\n" + struct.pack(">I", len(data)) + chunk_type + data + b"\x00\x00\x00\x00" + struct.pack(">I", 0) + b"IEND" + b"\x00\x00\x00\x00"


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
