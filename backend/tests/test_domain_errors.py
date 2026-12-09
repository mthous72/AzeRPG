"""Domain errors are answered the same way by every route (#189)."""

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.domain.errors import (
    ConflictError,
    DomainError,
    InvalidInputError,
    NotFoundError,
    UnavailableError,
)
from app.domain.schemas import (
    Character,
    CharacterCard,
    CharacterRole,
    RepairProposal,
    RepairProposalStatus,
)
from app.engine.turn_errors import TurnContextError
from app.repair.character_repair import CharacterRepairService
from app.repair.mock import MockRepairProvider


@pytest.mark.parametrize(
    ("error", "status"),
    [
        (NotFoundError("beat not found"), 404),
        (ConflictError("beat not found"), 409),
        (InvalidInputError("beat not found"), 422),
        (UnavailableError("beat not found"), 503),
        (DomainError("beat not found"), 400),
    ],
)
def test_each_error_has_its_status_and_message(
    app: FastAPI, client: TestClient, error: DomainError, status: int
) -> None:
    def fail() -> None:
        raise error

    app.add_api_route("/fail", fail)
    response = client.get("/fail")
    assert response.status_code == status
    assert response.json() == {"detail": "beat not found"}


def test_a_code_is_sent_with_the_message(app: FastAPI, client: TestClient) -> None:
    def fail() -> None:
        raise ConflictError("This turn ID was already used.", code="turn_id_conflict")

    app.add_api_route("/fail", fail)
    response = client.get("/fail")
    assert response.status_code == 409
    assert response.json() == {
        "detail": "This turn ID was already used.",
        "code": "turn_id_conflict",
    }


def test_a_turn_context_error_answers_by_its_cause() -> None:
    missing = TurnContextError("missing", code=TurnContextError.CHARACTER_MISSING)
    unavailable = TurnContextError("down", code=TurnContextError.SX5_UNAVAILABLE)
    assert missing.status_code == 409
    assert unavailable.status_code == 503


def test_invalid_input_is_still_a_value_error() -> None:
    assert issubclass(InvalidInputError, ValueError)
    assert not issubclass(ConflictError, ValueError)


@pytest.mark.asyncio
async def test_a_repair_with_an_invalid_result_is_invalid_input_not_a_crash() -> None:
    card = CharacterCard(character=Character(name="Ari", role=CharacterRole.USER))
    proposal = RepairProposal(
        field_path="character.name",
        original_value="Ari",
        proposed_value="A" * 201,
        reason="A name longer than a character's name may be.",
        confidence=1,
    )
    service = CharacterRepairService(MockRepairProvider([proposal]))
    proposed = await service.propose(card)

    with pytest.raises(InvalidInputError, match="the repaired character is invalid: name"):
        service.apply(proposed, {str(proposal.id): RepairProposalStatus.APPROVED})


def test_a_repair_error_is_answered_not_raised(
    app: FastAPI, client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    def stale(*_: object) -> CharacterCard:
        raise ConflictError("stale repair proposal for character.name")

    monkeypatch.setattr(CharacterRepairService, "apply", stale)
    card = CharacterCard(character=Character(name="Ari", role=CharacterRole.USER))
    response = client.post(
        "/api/v1/characters/repair",
        json={"card": card.model_dump(mode="json"), "name": "Aria", "description": ""},
    )
    assert response.status_code == 409
    assert response.json() == {"detail": "stale repair proposal for character.name"}
