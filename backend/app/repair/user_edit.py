"""Apply the player's own edits to an imported card as approved repairs."""

from app.domain.errors import InvalidInputError
from app.domain.schemas import (
    CardDiagnostic,
    CharacterCard,
    DiagnosticCode,
    RepairProposal,
    RepairProposalStatus,
)
from app.importers.common import is_unnamed
from app.repair.character_repair import CharacterRepairService

_EDITABLE_FIELDS = ("name", "description")


class UserRepairProvider:
    """Proposes the player's edits, unchanged."""

    def __init__(self, proposals: list[RepairProposal]) -> None:
        self.proposals = proposals

    async def propose(
        self, card: CharacterCard, diagnostics: list[CardDiagnostic]
    ) -> list[RepairProposal]:
        del card, diagnostics
        return self.proposals


async def apply_user_edit(card: CharacterCard, *, name: str, description: str) -> CharacterCard:
    """The card with the player's name and description applied and revalidated.

    A field the player left unchanged is not touched, so a card with no
    changes is returned as it is.
    """
    name = name.strip()
    if is_unnamed(name):
        raise InvalidInputError("Character name is required")
    edits = {"name": name, "description": description.strip()}
    proposals = [
        RepairProposal(
            field_path=f"character.{field}",
            original_value=getattr(card.character, field),
            proposed_value=edits[field],
            reason="Change reviewed by the user",
            confidence=1,
        )
        for field in _EDITABLE_FIELDS
        if getattr(card.character, field) != edits[field]
    ]
    if not proposals:
        return card
    # Parser diagnostics describe the original input: drop only the
    # missing-field diagnostics the edit resolves before revalidating.
    resolved = {proposal.field_path for proposal in proposals}
    card = card.model_copy(
        update={
            "diagnostics": [
                item
                for item in card.diagnostics
                if not (
                    item.code is DiagnosticCode.MISSING_REQUIRED_FIELD
                    and item.field_path in resolved
                )
            ]
        }
    )
    service = CharacterRepairService(UserRepairProvider(proposals))
    card = await service.propose(card)
    approvals = {str(proposal.id): RepairProposalStatus.APPROVED for proposal in proposals}
    return service.apply(card, approvals)
