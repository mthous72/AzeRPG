from uuid import UUID, uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.domain.schemas import RuleCheckResult, Turn

from .models import RuleOutcomeRecord, TurnRecord


class TurnRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, turn: Turn, *, commit: bool = True) -> Turn:
        existing = self.session.get(TurnRecord, str(turn.id))
        if existing is not None:
            stored = Turn.model_validate(existing.payload)
            if stored.model_dump(mode="json") != turn.model_dump(mode="json"):
                raise ValueError("persisted turns are immutable")
            return stored
        record = TurnRecord(
            id=str(turn.id),
            campaign_id=str(turn.campaign_id),
            player_input=turn.player_input,
            narration=turn.narration,
            payload=turn.model_dump(mode="json"),
        )
        self.session.add(record)
        for result in turn.rules_results:
            self.session.add(
                RuleOutcomeRecord(
                    id=str(uuid4()),
                    campaign_id=str(turn.campaign_id),
                    turn_id=str(turn.id),
                    payload=result.model_dump(mode="json"),
                    created_at=turn.created_at,
                )
            )
        if commit:
            self.session.commit()
        return turn

    def list_for_campaign(self, campaign_id: UUID) -> list[Turn]:
        records = self.session.scalars(
            select(TurnRecord)
            .where(TurnRecord.campaign_id == str(campaign_id))
            .order_by(TurnRecord.created_at)
        ).all()
        return [Turn.model_validate(record.payload) for record in records]

    def list_rule_outcomes(self, campaign_id: UUID) -> list[RuleCheckResult]:
        records = self.session.scalars(
            select(RuleOutcomeRecord)
            .where(RuleOutcomeRecord.campaign_id == str(campaign_id))
            .order_by(RuleOutcomeRecord.created_at)
        ).all()
        return [RuleCheckResult.model_validate(record.payload) for record in records]
