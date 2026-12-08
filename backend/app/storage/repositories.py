from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.domain.schemas import Campaign, OutlineDraft, Snapshot, Turn
from app.engine.snapshots import state_digest

from .models import CampaignRecord, OutlineRecord, SnapshotRecord, TurnRecord


class CampaignRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, campaign: Campaign, *, commit: bool = True) -> Campaign:
        record = CampaignRecord(
            id=str(campaign.id),
            schema_version=campaign.schema_version,
            title=campaign.title,
            payload=campaign.model_dump(mode="json"),
        )
        self.session.merge(record)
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


class OutlineRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, draft: OutlineDraft) -> OutlineDraft:
        record = OutlineRecord(
            id=f"{draft.campaign_id}:{draft.version}",
            campaign_id=str(draft.campaign_id),
            version=draft.version,
            payload=draft.model_dump(mode="json"),
        )
        self.session.merge(record)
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

    def save(self, snapshot: Snapshot) -> Snapshot:
        record = SnapshotRecord(
            id=str(snapshot.id),
            campaign_id=str(snapshot.campaign_id),
            sequence=snapshot.sequence,
            payload=snapshot.model_dump(mode="json"),
        )
        self.session.add(record)
        self.session.commit()
        return snapshot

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
        campaign_data = snapshot.state.get("campaign")
        turns_data = snapshot.state.get("turns")
        if not isinstance(campaign_data, dict) or not isinstance(turns_data, list):
            raise TypeError("snapshot state is invalid")
        campaign = Campaign.model_validate(campaign_data)
        turns = [Turn.model_validate(item) for item in turns_data]
        if campaign.id != snapshot.campaign_id or any(
            turn.campaign_id != snapshot.campaign_id for turn in turns
        ):
            raise ValueError("snapshot belongs to a different campaign")
        if state_digest(snapshot.state) != snapshot.integrity_sha256:
            raise ValueError("snapshot integrity check failed")
        self.session.merge(
            CampaignRecord(
                id=str(campaign.id),
                schema_version=campaign.schema_version,
                title=campaign.title,
                payload=campaign.model_dump(mode="json"),
            )
        )
        self.session.query(TurnRecord).filter(
            TurnRecord.campaign_id == str(snapshot.campaign_id)
        ).delete(synchronize_session=False)
        for turn in turns:
            self.session.add(
                TurnRecord(
                    id=str(turn.id),
                    campaign_id=str(turn.campaign_id),
                    player_input=turn.player_input,
                    narration=turn.narration,
                    payload=turn.model_dump(mode="json"),
                )
            )
        self.session.commit()
        return campaign, turns
