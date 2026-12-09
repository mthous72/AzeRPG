import json
import struct
import zlib

from app.domain.schemas import (
    CardDiagnostic,
    Character,
    CharacterCard,
    CharacterRole,
    DiagnosticCode,
    DiagnosticSeverity,
    SourceFormat,
)
from app.importers.json_character import JSONCharacterParser

MAX_TEXT_CHUNKS = 64
MAX_TEXT_BYTES = 4 * 1024 * 1024
_TEXT_CHUNKS = (b"tEXt", b"zTXt", b"iTXt")


class PNGCharacterParser:
    """Extract embedded JSON character metadata from PNG ancillary chunks."""

    _SIGNATURE = b"\x89PNG\r\n\x1a\n"

    def parse(self, content: bytes, *, source_name: str | None = None) -> CharacterCard:
        if not content.startswith(self._SIGNATURE):
            return self._invalid(content, source_name, "Invalid PNG signature")
        metadata: list[str] = []
        text_chunks = 0
        text_bytes = 0
        offset = len(self._SIGNATURE)
        try:
            while offset + 12 <= len(content):
                length = struct.unpack(">I", content[offset : offset + 4])[0]
                chunk_type = content[offset + 4 : offset + 8]
                data_start = offset + 8
                data_end = data_start + length
                if data_end + 4 > len(content):
                    raise ValueError("truncated PNG chunk")
                data = content[data_start:data_end]
                if chunk_type in _TEXT_CHUNKS:
                    text_chunks += 1
                    if text_chunks > MAX_TEXT_CHUNKS:
                        raise ValueError(f"more than {MAX_TEXT_CHUNKS} text chunks")
                    (expected_crc,) = struct.unpack(">I", content[data_end : data_end + 4])
                    if zlib.crc32(chunk_type + data) != expected_crc:
                        raise ValueError("text chunk failed its CRC check")
                    text = self._text(chunk_type, data, MAX_TEXT_BYTES - text_bytes)
                    if text is not None:
                        text_bytes += len(text)
                        metadata.append(text)
                offset = data_end + 4
                if chunk_type == b"IEND":
                    break
        except (UnicodeDecodeError, ValueError, zlib.error, struct.error) as error:
            return self._invalid(content, source_name, f"Invalid PNG metadata: {error}")
        for value in metadata:
            try:
                json.loads(value)
            except json.JSONDecodeError:
                continue
            except (ValueError, RecursionError):
                # Valid JSON syntax with hostile numbers or nesting:
                # JSONCharacterParser reports it as a diagnostic.
                pass
            card = JSONCharacterParser().parse(value, source_name=source_name)
            card.character.provenance = card.character.provenance.model_copy(
                update={"source_format": SourceFormat.PNG}
            )
            card.source_format = SourceFormat.PNG
            card.raw_content = content.decode("latin-1")
            return card
        return self._invalid(content, source_name, "PNG has no embedded JSON character metadata", DiagnosticCode.MISSING_REQUIRED_FIELD)

    def _text(self, chunk_type: bytes, data: bytes, budget: int) -> str | None:
        """Decode one text chunk, never producing more than ``budget`` bytes."""
        if chunk_type == b"tEXt":
            _, _, raw = data.partition(b"\x00")
        elif chunk_type == b"iTXt":
            parts = data.split(b"\x00", 5)
            if len(parts) != 6:
                return None
            raw = parts[5]
        else:
            _, _, compressed = data.partition(b"\x00")
            if not compressed.startswith(b"\x00"):
                return None
            raw = self._inflate(compressed[1:], budget)
        if len(raw) > budget:
            raise ValueError("embedded text is too large")
        return raw.decode("utf-8" if chunk_type == b"iTXt" else "latin-1")

    def _inflate(self, compressed: bytes, budget: int) -> bytes:
        decompressor = zlib.decompressobj()
        # Asking for one byte over budget is enough to detect oversized output
        # without ever inflating the rest of it.
        output = decompressor.decompress(compressed, budget + 1)
        if len(output) > budget:
            raise ValueError("embedded text is too large")
        return output

    def _invalid(self, content: bytes, source_name: str | None, message: str, code: DiagnosticCode = DiagnosticCode.UNSUPPORTED_FIELD) -> CharacterCard:
        return CharacterCard(
            character=Character(name="Unnamed character", role=CharacterRole.NPC),
            raw_content=content.decode("latin-1"),
            source_format=SourceFormat.PNG,
            diagnostics=[CardDiagnostic(code=code, severity=DiagnosticSeverity.ERROR, message=message, requires_review=True)],
        )
