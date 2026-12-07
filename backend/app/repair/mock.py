from app.domain.schemas import CardDiagnostic, CharacterCard, RepairProposal
from app.repair.character_repair import RepairProvider


class MockRepairProvider(RepairProvider):
    def __init__(self, proposals: list[RepairProposal] | None = None) -> None:
        self.proposals = proposals or []

    async def propose(
        self,
        card: CharacterCard,
        diagnostics: list[CardDiagnostic],
    ) -> list[RepairProposal]:
        del card, diagnostics
        return list(self.proposals)
