from uuid import uuid4

from app.domain.schemas import Campaign
from app.storage.database import Database
from app.storage.models import CampaignRecord
from app.storage.repositories import CampaignRepository


def test_campaign_round_trip() -> None:
    database = Database("sqlite://")
    database.create_schema()

    with next(database.sessions()) as session:
        repository = CampaignRepository(session)
        campaign = Campaign(
            title="Ash Coast",
            premise="A storm is coming.",
            user_character_id=uuid4(),
            primary_npc_id=uuid4(),
        )

        repository.save(campaign)
        restored = repository.get(campaign.id)

        assert restored == campaign
        assert session.query(CampaignRecord).count() == 1
