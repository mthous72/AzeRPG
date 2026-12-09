from uuid import UUID, uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.domain.errors import ConflictError
from app.domain.schemas import RuleCheckResult, Turn

from .models import RuleOutcomeRecord, TurnRecord


class TurnImmutableError(ConflictError):
    """A different turn is already saved under this ID."""

    def __init__(self) -> None:
        super().__init__("persisted turns are immutable", code="turn_immutable")


class TurnRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, turn: Turn, *, commit: bool = True) -> Turn:
        existing = self.session.get(TurnRecord, str(turn.id))
        if existing is not None:
            stored = Turn.model_validate(existing.payload)
            if stored.model_dump(mode="json") != turn.model_dump(mode="json"):
                raise TurnImmutableError()
            return stored
        self.session.add_all(self.records_for(turn))
        if commit:
            self.session.commit()
        return turn

    def get(self, turn_id: UUID) -> Turn | None:
        record = self.session.get(TurnRecord, str(turn_id))
        return None if record is None else Turn.model_validate(record.payload)

    @staticmethod
    def records_for(turn: Turn) -> list[TurnRecord | RuleOutcomeRecord]:
        """Build the turn row and one rule-outcome row per rules result."""
        records: list[TurnRecord | RuleOutcomeRecord] = [
            TurnRecord(
                id=str(turn.id),
                campaign_id=str(turn.campaign_id),
                player_input=turn.player_input,
                narration=turn.narration,
                payload=turn.model_dump(mode="json"),
            )
        ]
        for result in turn.rules_results:
            records.append(
                RuleOutcomeRecord(
                    id=str(uuid4()),
                    campaign_id=str(turn.campaign_id),
                    turn_id=str(turn.id),
                    payload=result.model_dump(mode="json"),
                    created_at=turn.created_at,
                )
            )
        return records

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
