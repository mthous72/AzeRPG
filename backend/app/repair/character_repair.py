from typing import Any, Protocol

from app.domain.schemas import (
    CardDiagnostic,
    CharacterCard,
    RepairProposal,
    RepairProposalStatus,
    RepairStatus,
)
from app.validation.character_card import CharacterCardValidator


class RepairProvider(Protocol):
    async def propose(
        self,
        card: CharacterCard,
        diagnostics: list[CardDiagnostic],
    ) -> list[RepairProposal]:
        ...


class CharacterRepairService:
    def __init__(
        self,
        provider: RepairProvider,
        validator: CharacterCardValidator | None = None,
    ) -> None:
        self.provider = provider
        self.validator = validator or CharacterCardValidator()

    async def propose(self, card: CharacterCard) -> CharacterCard:
        proposals = await self.provider.propose(card, card.diagnostics)
        valid: list[RepairProposal] = []
        for proposal in proposals:
            self._validate_path(proposal.field_path)
            valid.append(proposal)
        return card.model_copy(update={"repair_proposals": valid})

    def apply(
        self,
        card: CharacterCard,
        approvals: dict[str, RepairProposalStatus | Any],
    ) -> CharacterCard:
        data = card.character.model_dump(mode="python")
        applied: list[RepairProposal] = []
        for proposal in card.repair_proposals:
            decision = approvals.get(str(proposal.id), proposal.status)
            if isinstance(decision, RepairProposalStatus):
                status = decision
                value = proposal.proposed_value
            else:
                status = RepairProposalStatus.EDITED
                value = decision
            if status in {RepairProposalStatus.REJECTED, RepairProposalStatus.PENDING}:
                continue
            self._validate_path(proposal.field_path)
            current_value = self._get_path(
                data, proposal.field_path.removeprefix("character.")
            )
            if current_value != proposal.original_value:
                raise ValueError(
                    f"stale repair proposal for {proposal.field_path}: "
                    "the original value has changed"
                )
            self._set_path(data, proposal.field_path.removeprefix("character."), value)
            applied.append(proposal.model_copy(update={
                "status": status,
                "proposed_value": value,
            }))
        character = card.character.model_validate(data)
        repaired = character.model_copy(update={
            "provenance": character.provenance.model_copy(
                update={"repair_status": RepairStatus.REPAIRED}
            )
        })
        result = card.model_copy(update={
            "character": repaired,
            "repair_proposals": applied,
        })
        result.diagnostics = self.validator.validate(result)
        return result

    def _validate_path(self, path: str) -> None:
        allowed = {
            "character.name",
            "character.role",
            "character.description",
            "character.aliases",
            "character.goals",
            "character.personality",
            "character.mechanical",
            "character.provenance",
        }
        if path not in allowed and not path.startswith("character.mechanical."):
            raise TypeError(f"unsupported repair field path: {path}")

    def _set_path(self, data: dict[str, Any], path: str, value: Any) -> None:
        parts = path.split(".")
        target: Any = data
        for part in parts[:-1]:
            if not isinstance(target, dict) or part not in target:
                raise TypeError(f"unsupported repair field path: character.{path}")
            target = target[part]
        if not isinstance(target, dict):
            raise TypeError(f"unsupported repair field path: character.{path}")
        target[parts[-1]] = value

    def _get_path(self, data: dict[str, Any], path: str) -> Any:
        target: Any = data
        for part in path.split("."):
            if not isinstance(target, dict) or part not in target:
                raise TypeError(f"unsupported repair field path: character.{path}")
            target = target[part]
        return target
