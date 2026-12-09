"""Every repository, importable from one place.

Character and turn repositories live in their own modules and are re-exported here.
"""
from uuid import UUID

from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.domain.errors import ConflictError
from app.domain.schemas import Campaign, OutlineDraft, Snapshot, Turn
from app.engine.snapshots import state_digest

from .characters import CharacterRepository
from .models import (
    CampaignRecord,
    OutlineRecord,
    RuleOutcomeRecord,
    SnapshotRecord,
    TurnRecord,
)
from .turns import TurnRepository

__all__ = [
    "CampaignRepository",
    "CharacterRepository",
    "OutlineRepository",
    "OutlineVersionConflict",
    "SnapshotRepository",
    "TurnRepository",
]


class CampaignRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    @staticmethod
    def record_for(campaign: Campaign) -> CampaignRecord:
        return CampaignRecord(
            id=str(campaign.id),
            schema_version=campaign.schema_version,
            title=campaign.title,
            payload=campaign.model_dump(mode="json"),
        )

    def save(self, campaign: Campaign, *, commit: bool = True) -> Campaign:
        self.session.merge(self.record_for(campaign))
        if commit:
            self.session.commit()
        return campaign

    def list_all(self) -> list[Campaign]:
        records = self.session.scalars(
            select(CampaignRecord).order_by(CampaignRecord.created_at.desc())
        ).all()
        return [Campaign.model_validate(record.payload) for record in records]

    def get(self, campaign_id: UUID) -> Campaign | None:
        record = self.session.scalar(
            select(CampaignRecord).where(CampaignRecord.id == str(campaign_id))
        )
        if record is None:
            return None
        return Campaign.model_validate(record.payload)


class OutlineVersionConflict(ConflictError):
    """Raised when a new outline version number is already taken."""

    def __init__(self, version: int) -> None:
        super().__init__(
            f"outline version {version} already exists; another outline was saved first. "
            "Reload and try again."
        )
        self.version = version


class OutlineRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    @staticmethod
    def record_for(draft: OutlineDraft) -> OutlineRecord:
        return OutlineRecord(
            id=f"{draft.campaign_id}:{draft.version}",
            campaign_id=str(draft.campaign_id),
            version=draft.version,
            payload=draft.model_dump(mode="json"),
        )

    def create(self, draft: OutlineDraft) -> OutlineDraft:
        """Store a new version; raise OutlineVersionConflict if it is taken.

        Two generations that start together both pick the same next version.
        The insert of the second one fails here instead of replacing the first.
        """

        self.session.add(self.record_for(draft))
        try:
            self.session.commit()
        except IntegrityError as exc:
            self.session.rollback()
            raise OutlineVersionConflict(draft.version) from exc
        return draft

    def create_next(self, draft: OutlineDraft, *, source: str, reason: str) -> OutlineDraft:
        """Store ``draft`` as the campaign's next outline version.

        The version follows the highest one stored, links back to it, and starts
        a fresh change history with this change. Raises OutlineVersionConflict
        when another outline took that version first.
        """
        latest = self.session.scalar(
            select(func.max(OutlineRecord.version)).where(
                OutlineRecord.campaign_id == str(draft.campaign_id)
            )
        )
        return self.create(
            draft.with_change(
                source=source,
                reason=reason,
                version=(latest or 0) + 1,
                previous_version=latest,
                change_history=[],
            )
        )

    def update(self, draft: OutlineDraft, *, commit: bool = True) -> OutlineDraft | None:
        """Replace a version that already exists, such as after a review.

        Returns None, like `get`, when that version does not exist.
        """

        record = self.session.get(OutlineRecord, f"{draft.campaign_id}:{draft.version}")
        if record is None:
            return None
        record.payload = draft.model_dump(mode="json")
        if commit:
            self.session.commit()
        return draft

    def get(self, campaign_id: UUID, version: int) -> OutlineDraft | None:
        record = self.session.scalar(
            select(OutlineRecord).where(
                OutlineRecord.campaign_id == str(campaign_id),
                OutlineRecord.version == version,
            )
        )
        if record is None:
            return None
        return OutlineDraft.model_validate(record.payload)

    def list_for_campaign(self, campaign_id: UUID) -> list[OutlineDraft]:
        records = self.session.scalars(
            select(OutlineRecord)
            .where(OutlineRecord.campaign_id == str(campaign_id))
            .order_by(OutlineRecord.version)
        ).all()
        return [OutlineDraft.model_validate(record.payload) for record in records]


class SnapshotRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, snapshot: Snapshot, *, commit: bool = True) -> Snapshot:
        record = SnapshotRecord(
            id=str(snapshot.id),
            campaign_id=str(snapshot.campaign_id),
            sequence=snapshot.sequence,
            payload=snapshot.model_dump(mode="json"),
        )
        self.session.add(record)
        if commit:
            self.session.commit()
        return snapshot

    def capture(self, campaign: Campaign) -> Snapshot:
        """Save a snapshot of the campaign, its turns and its outlines.

        The campaign record carries NPC state; outlines carry beat status.
        """
        turns = TurnRepository(self.session).list_for_campaign(campaign.id)
        outlines = OutlineRepository(self.session).list_for_campaign(campaign.id)
        state = {
            "campaign": campaign.model_dump(mode="json"),
            "turns": [turn.model_dump(mode="json") for turn in turns],
            "outlines": [draft.model_dump(mode="json") for draft in outlines],
        }
        return self.save(
            Snapshot(
                campaign_id=campaign.id,
                sequence=len(turns),
                state=state,
                integrity_sha256=state_digest(state),
            )
        )

    def get(self, snapshot_id: UUID) -> Snapshot | None:
        record = self.session.get(SnapshotRecord, str(snapshot_id))
        return Snapshot.model_validate(record.payload) if record else None

    def list_for_campaign(self, campaign_id: UUID) -> list[Snapshot]:
        records = self.session.scalars(
            select(SnapshotRecord)
            .where(SnapshotRecord.campaign_id == str(campaign_id))
            .order_by(SnapshotRecord.created_at.desc())
        ).all()
        return [Snapshot.model_validate(record.payload) for record in records]

    def restore(self, snapshot: Snapshot) -> tuple[Campaign, list[Turn]]:
        """Return the campaign to the snapshot's state in one transaction.

        Replaces the campaign record (including NPC state), its turns and their
        rule outcomes, and its outlines when the snapshot captured them, then
        removes snapshots taken after this one. Raises ValueError when the
        snapshot state is invalid; nothing is changed in that case.
        """
        campaign, turns, outlines = self._validated_state(snapshot)
        campaign_id = str(snapshot.campaign_id)
        try:
            self.session.merge(CampaignRepository.record_for(campaign))
            for model in (TurnRecord, RuleOutcomeRecord):
                self.session.query(model).filter(
                    model.campaign_id == campaign_id
                ).delete(synchronize_session=False)
            for turn in turns:
                self.session.add_all(TurnRepository.records_for(turn))
            if outlines is not None:
                self.session.query(OutlineRecord).filter(
                    OutlineRecord.campaign_id == campaign_id
                ).delete(synchronize_session=False)
                self.session.add_all(OutlineRepository.record_for(draft) for draft in outlines)
            # Later snapshots describe a future that no longer exists.
            self.session.query(SnapshotRecord).filter(
                SnapshotRecord.campaign_id == campaign_id,
                SnapshotRecord.sequence > snapshot.sequence,
            ).delete(synchronize_session=False)
            self.session.commit()
        except BaseException:
            self.session.rollback()
            raise
        self.session.expire_all()
        return campaign, turns

    @staticmethod
    def _validated_state(
        snapshot: Snapshot,
    ) -> tuple[Campaign, list[Turn], list[OutlineDraft] | None]:
        state = snapshot.state
        campaign_data = state.get("campaign")
        turns_data = state.get("turns")
        # Snapshots taken before outlines were captured have no "outlines" key;
        # restoring them leaves the current outlines unchanged.
        outlines_data = state.get("outlines")
        if (
            not isinstance(campaign_data, dict)
            or not isinstance(turns_data, list)
            or (outlines_data is not None and not isinstance(outlines_data, list))
        ):
            raise ConflictError("snapshot state is invalid")
        if state_digest(state) != snapshot.integrity_sha256:
            raise ConflictError("snapshot integrity check failed")
        try:
            campaign = Campaign.model_validate(campaign_data)
            turns = [Turn.model_validate(item) for item in turns_data]
            outlines = (
                None
                if outlines_data is None
                else [OutlineDraft.model_validate(item) for item in outlines_data]
            )
        except ValidationError as error:
            raise ConflictError("snapshot state is invalid") from error
        if (
            campaign.id != snapshot.campaign_id
            or any(turn.campaign_id != snapshot.campaign_id for turn in turns)
            or any(draft.campaign_id != snapshot.campaign_id for draft in outlines or [])
        ):
            raise ConflictError("snapshot belongs to a different campaign")
        return campaign, turns, outlines
