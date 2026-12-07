from uuid import UUID

import pytest
from pydantic import ValidationError

from app.domain.schemas import FactStatus, Memory, Relationship, Visibility, WorldFact


def test_memory_records_provenance_visibility_and_confidence() -> None:
    turn_id = UUID(int=3)
    memory = Memory(
        content="The player kept their promise.",
        visibility=Visibility.PLAYER,
        confidence=0.8,
        source_turn_id=turn_id,
    )

    assert memory.source_turn_id == turn_id
    assert memory.visibility is Visibility.PLAYER
    assert memory.confidence == 0.8


def test_relationship_is_continuous_and_bounded() -> None:
    relationship = Relationship(
        subject_id=UUID(int=1),
        object_id=UUID(int=2),
        value=-0.35,
        label="distrust",
    )

    assert relationship.value == -0.35
    with pytest.raises(ValidationError):
        Relationship(subject_id=UUID(int=1), object_id=UUID(int=2), value=1.1)


def test_world_fact_separates_status_from_visibility() -> None:
    fact = WorldFact(
        statement="The eastern bridge is compromised.",
        status=FactStatus.KNOWN,
        visibility=Visibility.DIRECTOR,
        confidence=0.6,
    )

    assert fact.status is FactStatus.KNOWN
    assert fact.visibility is Visibility.DIRECTOR
    assert fact.confidence == 0.6
