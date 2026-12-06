from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.domain.schemas import Campaign

from .models import CampaignRecord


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
