import pytest

from app.domain.schemas import (
    AdvantageState,
    CheckKind,
    NarrativeCheckRequest,
)
from app.engine.rules import NarrativeCheckEngine


def request(**overrides: object) -> NarrativeCheckRequest:
    values: dict[str, object] = {
        "check_kind": CheckKind.SKILL,
        "ability": "dexterity",
        "skill_or_save": "stealth",
        "ability_score": 16,
        "dc": 15,
        "proficiency_bonus": 3,
        "proficient": True,
        "seed": 7,
    }
    values.update(overrides)
    return NarrativeCheckRequest(**values)


def test_seeded_roll_is_reproducible_and_explainable() -> None:
    engine = NarrativeCheckEngine()
    first = engine.resolve(request())
    second = engine.resolve(request())

    assert first == second
    assert first.breakdown.rolls == [11]
    assert first.breakdown.ability_modifier == 3
    assert first.breakdown.proficiency_bonus == 3
    assert first.breakdown.total == 17
    assert first.breakdown.success is True
    assert "total 17 vs DC 15" in first.explanation


def test_advantage_and_disadvantage_select_expected_rolls() -> None:
    engine = NarrativeCheckEngine()
    advantage = engine.resolve(
        request(advantage=AdvantageState.ADVANTAGE, seed=1)
    )
    disadvantage = engine.resolve(
        request(advantage=AdvantageState.DISADVANTAGE, seed=1)
    )

    assert advantage.breakdown.rolls == [5, 19]
    assert advantage.breakdown.selected_roll == 19
    assert disadvantage.breakdown.selected_roll == 5


@pytest.mark.parametrize(
    ("score", "modifier"),
    [(1, -5), (9, -1), (10, 0), (11, 0), (30, 10)],
)
def test_ability_modifier_boundaries(score: int, modifier: int) -> None:
    result = NarrativeCheckEngine().resolve(request(ability_score=score))
    assert result.breakdown.ability_modifier == modifier


def test_natural_one_and_twenty_are_recorded() -> None:
    one = NarrativeCheckEngine().resolve(request(seed=5))
    twenty = NarrativeCheckEngine().resolve(request(seed=20))

    assert one.breakdown.natural_one is True
    assert one.breakdown.selected_roll == 1
    assert twenty.breakdown.natural_twenty is True
    assert twenty.breakdown.selected_roll == 20


def test_unproficient_check_omits_proficiency() -> None:
    result = NarrativeCheckEngine().resolve(request(proficient=False))
    assert result.breakdown.proficiency_bonus == 0
