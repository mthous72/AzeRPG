import base64
import binascii
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, ValidationError
from sqlalchemy.orm import Session

from app.domain.schemas import (
    CardDiagnostic,
    Character,
    CharacterCard,
    CharacterRole,
    RepairProposal,
    RepairProposalStatus,
)
from app.importers.common import is_unnamed
from app.importers.json_character import JSONCharacterParser
from app.importers.markdown_character import MarkdownCharacterParser
from app.importers.png_character import PNGCharacterParser
from app.repair.character_repair import CharacterRepairService
from app.storage.repositories import CharacterRepository
from app.validation.character_card import CharacterCardValidator


class UserRepairProvider:
    def __init__(self, proposals: list[RepairProposal]) -> None:
        self.proposals = proposals

    async def propose(self, card: CharacterCard, diagnostics: list[CardDiagnostic]) -> list[RepairProposal]:
        return self.proposals


# The longest card text a preview accepts. A PNG arrives base64-encoded, so this
# allows an image of about 6 MB.
PREVIEW_CONTENT_MAX_LENGTH = 8_000_000


class PreviewRequest(BaseModel):
    format: Literal['json', 'markdown', 'png']
    content: str = Field(max_length=PREVIEW_CONTENT_MAX_LENGTH)
    source_name: str | None = Field(default=None, max_length=300)


class RepairRequest(BaseModel):
    card: CharacterCard
    name: str = Field(min_length=1, max_length=200)
    description: str


class SaveCharacterRequest(BaseModel):
    character: Character
    expected_role: CharacterRole


def character_router(get_session: object) -> APIRouter:
    router = APIRouter(prefix='/api/v1/characters', tags=['characters'])

    @router.post('/preview', response_model=CharacterCard)
    def preview(request: PreviewRequest) -> CharacterCard:
        try:
            if request.format == 'json':
                card = JSONCharacterParser().parse(request.content, source_name=request.source_name)
            elif request.format == 'markdown':
                card = MarkdownCharacterParser().parse(request.content, source_name=request.source_name)
            else:
                data = base64.b64decode(request.content, validate=True)
                card = PNGCharacterParser().parse(data, source_name=request.source_name)
        except (ValueError, binascii.Error, ValidationError) as error:
            raise HTTPException(status_code=422, detail='Invalid character card') from error
        card.diagnostics = CharacterCardValidator().validate(card)
        card.raw_content = ''
        return card

    @router.post('/repair', response_model=CharacterCard)
    async def repair(request: RepairRequest) -> CharacterCard:
        name = request.name.strip()
        if is_unnamed(name):
            raise HTTPException(status_code=422, detail='Character name is required')
        card = request.card
        proposals = []
        for field, value in (('name', name), ('description', request.description.strip())):
            original = getattr(card.character, field)
            if original != value:
                proposals.append(RepairProposal(
                    field_path=f'character.{field}', original_value=original,
                    proposed_value=value, reason='Change reviewed by the user', confidence=1,
                ))
        if not proposals:
            return card
        # Parser diagnostics describe the original input; remove only diagnostics
        # that the approved edit actually resolves before revalidating the card.
        resolved_fields = {
            proposal.field_path for proposal in proposals
            if proposal.field_path in {'character.name', 'character.description'}
        }
        card = card.model_copy(update={'diagnostics': [
            item for item in card.diagnostics
            if not (item.code.value == 'missing_required_field'
                    and item.field_path in resolved_fields)
        ]})
        service = CharacterRepairService(UserRepairProvider(proposals))
        card = await service.propose(card)
        approvals = {str(p.id): RepairProposalStatus.APPROVED for p in proposals}
        return service.apply(card, approvals)

    @router.post('', response_model=Character, status_code=201)
    def save(request: SaveCharacterRequest, session: Annotated[Session, Depends(get_session)]) -> Character:
        character = request.character
        if character.role != request.expected_role:
            raise HTTPException(status_code=422, detail='Character role does not match the selected slot')
        if is_unnamed(character.name):
            raise HTTPException(status_code=422, detail='Character name is required')
        if CharacterRepository(session).get(character.id) is not None:
            raise HTTPException(status_code=409, detail='Character already exists')
        return CharacterRepository(session).save(character)

    return router
