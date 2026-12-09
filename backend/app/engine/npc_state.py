from pydantic import ValidationError

from app.domain.errors import InvalidInputError
from app.domain.schemas import (
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
    NPCStateUpdates,
)


def _describe(error: ValidationError) -> str:
    """One readable line for every problem in an NPC update."""
    problems = []
    for item in error.errors():
        field = ".".join(str(part) for part in item["loc"]) or "updates"
        if item["type"] == "extra_forbidden":
            problems.append(f"unsupported NPC update field: {field}")
        else:
            problems.append(f"{field}: {item['msg']}")
    return "invalid NPC update: " + "; ".join(problems)


class NPCStateEngine:
    def apply(
        self,
        state: NPCState,
        proposal: NPCStateUpdateProposal,
    ) -> NPCState:
        """`state` with an approved proposal's updates applied and recorded.

        Raises InvalidInputError when the proposal is not approved or its updates
        are not valid `NPCStateUpdates`.
        """
        if proposal.status != NPCProposalStatus.APPROVED:
            raise InvalidInputError("NPC proposal must be approved before application")
        try:
            updates = NPCStateUpdates.model_validate(proposal.updates)
        except ValidationError as exc:
            raise InvalidInputError(_describe(exc)) from exc

        # Every field but memory replaces the state field of the same name.
        values = {
            **state.model_dump(),
            **updates.model_dump(exclude_none=True, exclude={"memory"}),
        }
        if updates.memory is not None:
            values["memories"] = [*state.memories, updates.memory]
        values["update_history"] = [*state.update_history, proposal]
        return NPCState.model_validate(values)
