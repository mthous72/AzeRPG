from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.domain.schemas import Campaign, OutlineDraft

from .models import CampaignRecord, OutlineRecord


class CampaignRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, campaign: Campaign) -> Campaign:
        record = CampaignRecord(
            id=str(campaign.id),
            schema_version=campaign.schema_version,
            title=campaign.title,
            payload=campaign.model_dump(mode="json"),
        )
        self.session.merge(record)
        self.session.commit()
        return campaign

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
