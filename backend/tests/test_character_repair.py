import pytest

from app.domain.errors import ConflictError, InvalidInputError
from app.domain.schemas import (
    Character,
    CharacterCard,
    CharacterRole,
    RepairProposal,
    RepairProposalStatus,
)
from app.repair.character_repair import CharacterRepairService
from app.repair.mock import MockRepairProvider


@pytest.mark.asyncio
async def test_repair_proposals_require_explicit_approval_and_preserve_original() -> None:
    original = CharacterCard(
        character=Character(name="Mara", role=CharacterRole.NPC),
    )
    proposal = RepairProposal(
        field_path="character.description",
        original_value="",
        proposed_value="A guarded guide.",
        reason="The source describes Mara as a guide.",
        confidence=0.91,
    )
    service = CharacterRepairService(MockRepairProvider([proposal]))

    proposed = await service.propose(original)
    assert proposed.character.description == ""
    assert len(proposed.repair_proposals) == 1

    rejected = service.apply(proposed, {str(proposal.id): RepairProposalStatus.REJECTED})
    assert rejected.character.description == ""
    assert original.character.description == ""

    approved = service.apply(proposed, {str(proposal.id): RepairProposalStatus.APPROVED})
    assert approved.character.description == "A guarded guide."
    assert original.character.description == ""
    assert approved.character.provenance.repair_status.value == "repaired"


@pytest.mark.asyncio
async def test_edited_repair_value_is_revalidated() -> None:
    original = CharacterCard(
        character=Character(name="Ari", role=CharacterRole.USER),
    )
    proposal = RepairProposal(
        field_path="character.name",
        original_value="Ari",
        proposed_value="Aria",
        reason="Normalize the name.",
        confidence=0.8,
    )
    service = CharacterRepairService(MockRepairProvider([proposal]))
    proposed = await service.propose(original)

    edited = service.apply(proposed, {str(proposal.id): "Aria of the Coast"})
    assert edited.character.name == "Aria of the Coast"


@pytest.mark.asyncio
async def test_malformed_provider_proposal_is_rejected() -> None:
    original = CharacterCard(
        character=Character(name="Ari", role=CharacterRole.USER),
    )
    proposal = RepairProposal(
        field_path="character.secret",
        original_value=None,
        proposed_value="hidden",
        reason="bad path",
        confidence=0.5,
    )
    service = CharacterRepairService(MockRepairProvider([proposal]))

    with pytest.raises(InvalidInputError, match="unsupported repair field path"):
        await service.propose(original)


@pytest.mark.asyncio
async def test_stale_repair_approval_is_rejected() -> None:
    original = CharacterCard(
        character=Character(name="Ari", role=CharacterRole.USER),
    )
    proposal = RepairProposal(
        field_path="character.name",
        original_value="Ari",
        proposed_value="Aria",
        reason="Normalize the name.",
        confidence=0.8,
    )
    service = CharacterRepairService(MockRepairProvider([proposal]))
    proposed = await service.propose(original)
    changed = proposed.model_copy(
        update={"character": proposed.character.model_copy(update={"name": "Ariadne"})}
    )

    with pytest.raises(ConflictError, match="stale repair proposal"):
        service.apply(changed, {str(proposal.id): RepairProposalStatus.APPROVED})
