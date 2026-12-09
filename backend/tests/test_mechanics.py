import pytest

from app.domain.schemas import MechanicalChangeType, MechanicalState
from app.engine.mechanics import MechanicalChange, MechanicalStateEngine


def state() -> MechanicalState:
    return MechanicalState(hit_points_current=8, hit_points_maximum=10)


def test_damage_and_healing_are_bounded_and_audited() -> None:
    engine = MechanicalStateEngine()
    damaged = engine.damage(
        state(), 20, source="player_action", reason="A trap springs."
    )
    healed = engine.heal(
        damaged, 20, source="spell", reason="A healing spell lands."
    )

    assert damaged.hit_points_current == 0
    assert healed.hit_points_current == 10
    assert [item.change_type for item in healed.audit_history] == [
        MechanicalChangeType.DAMAGE,
        MechanicalChangeType.HEALING,
    ]
    assert healed.audit_history[0].source == "player_action"
    assert healed.audit_history[1].resulting_value == 10


def test_condition_changes_are_trimmed_idempotent_and_audited() -> None:
    engine = MechanicalStateEngine()
    added = engine.add_condition(
        state(), "  poisoned  ", source="npc", reason="The venom takes hold."
    )
    duplicate = engine.add_condition(
        added, "poisoned", source="npc", reason="Already poisoned."
    )
    removed = engine.remove_condition(
        duplicate, "poisoned", source="effect", reason="The antidote works."
    )
    absent = engine.remove_condition(
        removed, "poisoned", source="effect", reason="No condition remains."
    )

    assert added.conditions == ["poisoned"]
    assert duplicate == added
    assert removed.conditions == []
    assert len(removed.audit_history) == 2
    assert absent == removed


@pytest.mark.parametrize("method", ["damage", "heal"])
def test_negative_amounts_are_rejected(method: str) -> None:
    with pytest.raises(ValueError, match="cannot be negative"):
        getattr(MechanicalStateEngine(), method)(
            state(), -1, source="test", reason="Invalid change."
        )


def test_healing_requires_maximum_hp() -> None:
    with pytest.raises(ValueError, match="maximum"):
        MechanicalStateEngine().heal(
            MechanicalState(hit_points_current=4),
            1,
            source="spell",
            reason="Healing.",
        )


def test_empty_metadata_and_original_state_are_safe() -> None:
    original = state()
    with pytest.raises(ValueError, match="source"):
        MechanicalStateEngine().damage(
            original, 1, source=" ", reason="Damage."
        )
    updated = MechanicalStateEngine().damage(
        original, 1, source="combat", reason="Hit lands."
    )

    assert original.hit_points_current == 8
    assert not original.audit_history
    assert updated.hit_points_current == 7


@pytest.mark.parametrize(
    ("change", "hit_points", "conditions"),
    [
        (MechanicalChange(MechanicalChangeType.DAMAGE, "trap", "Spikes.", amount=3), 5, []),
        (MechanicalChange(MechanicalChangeType.HEALING, "spell", "Cure.", amount=5), 10, []),
        (
            MechanicalChange(
                MechanicalChangeType.CONDITION_ADDED, "npc", "Venom.", condition="poisoned"
            ),
            8,
            ["poisoned"],
        ),
    ],
)
def test_apply_handles_every_change_type(
    change: MechanicalChange, hit_points: int, conditions: list[str]
) -> None:
    result = MechanicalStateEngine().apply(state(), change)

    assert result.hit_points_current == hit_points
    assert result.conditions == conditions
    assert result.audit_history[-1].change_type == change.change_type


def test_apply_rejects_a_condition_change_without_a_condition() -> None:
    change = MechanicalChange(MechanicalChangeType.CONDITION_REMOVED, "npc", "Cured.")
    with pytest.raises(ValueError, match="condition is required"):
        MechanicalStateEngine().apply(state(), change)
