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


class PNGCharacterParser:
    """Extract embedded JSON character metadata from PNG ancillary chunks."""

    _SIGNATURE = b"\x89PNG\r\n\x1a\n"

    def parse(self, content: bytes, *, source_name: str | None = None) -> CharacterCard:
        if not content.startswith(self._SIGNATURE):
            return self._invalid(content, source_name, "Invalid PNG signature")
        metadata: list[str] = []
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
                if chunk_type == b"tEXt":
                    _, _, text = data.partition(b"\x00")
                    metadata.append(text.decode("latin-1"))
                elif chunk_type == b"iTXt":
                    parts = data.split(b"\x00", 5)
                    if len(parts) == 6:
                        metadata.append(parts[5].decode("utf-8"))
                elif chunk_type == b"zTXt":
                    _, _, compressed = data.partition(b"\x00")
                    if compressed.startswith(b"\x00"):
                        metadata.append(zlib.decompress(compressed[1:]).decode("latin-1"))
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
            card = JSONCharacterParser().parse(value, source_name=source_name)
            card.character.provenance = card.character.provenance.model_copy(
                update={"source_format": SourceFormat.PNG}
            )
            card.source_format = SourceFormat.PNG
            card.raw_content = content.decode("latin-1")
            return card
        return self._invalid(content, source_name, "PNG has no embedded JSON character metadata", DiagnosticCode.MISSING_REQUIRED_FIELD)

    def _invalid(self, content: bytes, source_name: str | None, message: str, code: DiagnosticCode = DiagnosticCode.UNSUPPORTED_FIELD) -> CharacterCard:
        return CharacterCard(
            character=Character(name="Unnamed character", role=CharacterRole.NPC),
            raw_content=content.decode("latin-1"),
            source_format=SourceFormat.PNG,
            diagnostics=[CardDiagnostic(code=code, severity=DiagnosticSeverity.ERROR, message=message, requires_review=True)],
        )
