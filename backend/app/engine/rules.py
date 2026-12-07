import random

from app.domain.schemas import (
    AdvantageState,
    NarrativeCheckRequest,
    RuleCheckResult,
    RollBreakdown,
)


class NarrativeCheckEngine:
    def resolve(self, request: NarrativeCheckRequest) -> RuleCheckResult:
        rng = random.Random(request.seed)
        roll_count = 2 if request.advantage != AdvantageState.NORMAL else 1
        rolls = [rng.randint(1, 20) for _ in range(roll_count)]
        selected = (
            max(rolls)
            if request.advantage == AdvantageState.ADVANTAGE
            else min(rolls)
            if request.advantage == AdvantageState.DISADVANTAGE
            else rolls[0]
        )
        ability_modifier = (request.ability_score - 10) // 2
        proficiency = request.proficiency_bonus if request.proficient else 0
        total = selected + ability_modifier + proficiency + request.other_modifier
        breakdown = RollBreakdown(
            rolls=rolls,
            selected_roll=selected,
            ability_modifier=ability_modifier,
            proficiency_bonus=proficiency,
            other_modifier=request.other_modifier,
            total=total,
            dc=request.dc,
            success=total >= request.dc,
            natural_one=selected == 1,
            natural_twenty=selected == 20,
        )
        parts = [
            f"d20 {selected}",
            f"ability {ability_modifier:+d}",
            f"proficiency {proficiency:+d}",
            f"other {request.other_modifier:+d}",
            f"total {total} vs DC {request.dc}",
        ]
        return RuleCheckResult(
            check_kind=request.check_kind,
            ability=request.ability,
            skill_or_save=request.skill_or_save,
            breakdown=breakdown,
            explanation="; ".join(parts),
        )
