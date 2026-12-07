from app.domain.schemas import (
    NPCMemory,
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
)


class NPCStateEngine:
    _allowed_fields = frozenset(
        {
            "goals",
            "knowledge",
            "emotions",
            "relationships",
            "private_notes",
            "memory",
        }
    )

    def apply(
        self,
        state: NPCState,
        proposal: NPCStateUpdateProposal,
    ) -> NPCState:
        if proposal.status != NPCProposalStatus.APPROVED:
            raise ValueError("NPC proposal must be approved before application")
        unknown = set(proposal.updates) - self._allowed_fields
        if unknown:
            raise ValueError(f"unsupported NPC update fields: {sorted(unknown)}")

        values = state.model_dump()
        for field, value in proposal.updates.items():
            if field in {"goals", "knowledge", "private_notes"}:
                if not isinstance(value, list) or not all(
                    isinstance(item, str) and item.strip() for item in value
                ):
                    raise ValueError(f"{field} must contain non-empty strings")
                values[field] = [item.strip() for item in value]
            elif field in {"emotions", "relationships"}:
                if not isinstance(value, dict):
                    raise ValueError(f"{field} must be a mapping")
                if any(
                    not isinstance(key, str)
                    or not isinstance(item, (int, float))
                    or not -1 <= item <= 1
                    for key, item in value.items()
                ):
                    raise ValueError(
                        f"{field} values must be between -1.0 and 1.0"
                    )
                values[field] = {key: float(item) for key, item in value.items()}
            elif field == "memory":
                memory = NPCMemory.model_validate(value)
                values["memories"] = [*state.memories, memory]

        values["update_history"] = [*state.update_history, proposal]
        return NPCState.model_validate(values)
