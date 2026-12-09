"""Characters: preview an imported card, apply the player's edits, save."""

import base64
import binascii
from collections.abc import Callable
from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel, Field, ValidationError

from app.api.deps import SessionDep
from app.domain.errors import ConflictError, InvalidInputError
from app.domain.schemas import Character, CharacterCard, CharacterRole
from app.importers.common import is_unnamed
from app.importers.json_character import JSONCharacterParser
from app.importers.markdown_character import MarkdownCharacterParser
from app.importers.png_character import PNGCharacterParser
from app.repair.user_edit import apply_user_edit
from app.storage.repositories import CharacterRepository
from app.validation.character_card import CharacterCardValidator

router = APIRouter(prefix="/api/v1/characters", tags=["characters"])

# The longest card text a preview accepts. A PNG arrives base64-encoded, so this
# allows an image of about 6 MB.
PREVIEW_CONTENT_MAX_LENGTH = 8_000_000

# The longest description the player can save from the card editor.
DESCRIPTION_MAX_LENGTH = 20_000

CardFormat = Literal["json", "markdown", "png"]


def _parse_png(content: str, source_name: str | None) -> CharacterCard:
    return PNGCharacterParser().parse(
        base64.b64decode(content, validate=True), source_name=source_name
    )


_PARSERS: dict[str, Callable[[str, str | None], CharacterCard]] = {
    "json": lambda content, source: JSONCharacterParser().parse(content, source_name=source),
    "markdown": lambda content, source: MarkdownCharacterParser().parse(
        content, source_name=source
    ),
    "png": _parse_png,
}


class PreviewRequest(BaseModel):
    format: CardFormat
    content: str = Field(max_length=PREVIEW_CONTENT_MAX_LENGTH)
    source_name: str | None = Field(default=None, max_length=300)


class RepairRequest(BaseModel):
    card: CharacterCard
    name: str = Field(min_length=1, max_length=200)
    description: str = Field(max_length=DESCRIPTION_MAX_LENGTH)


class SaveCharacterRequest(BaseModel):
    character: Character
    expected_role: CharacterRole


@router.post("/preview", response_model=CharacterCard)
def preview(request: PreviewRequest) -> CharacterCard:
    try:
        card = _PARSERS[request.format](request.content, request.source_name)
    except (ValueError, binascii.Error, ValidationError) as error:
        raise InvalidInputError("Invalid character card") from error
    card.diagnostics = CharacterCardValidator().validate(card)
    card.raw_content = ""
    return card


@router.post("/repair", response_model=CharacterCard)
async def repair(request: RepairRequest) -> CharacterCard:
    return await apply_user_edit(request.card, name=request.name, description=request.description)


@router.post("", response_model=Character, status_code=201)
def save(request: SaveCharacterRequest, session: SessionDep) -> Character:
    character = request.character
    if character.role != request.expected_role:
        raise InvalidInputError("Character role does not match the selected slot")
    if is_unnamed(character.name):
        raise InvalidInputError("Character name is required")
    repository = CharacterRepository(session)
    if repository.get(character.id) is not None:
        raise ConflictError("Character already exists")
    return repository.save(character)
