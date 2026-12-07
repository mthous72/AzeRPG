from uuid import uuid4

from app.domain.schemas import Campaign, NarrativeCheckRequest, Turn
from app.engine.rules import NarrativeCheckEngine
from app.storage.database import Database
from app.storage.models import CampaignRecord
from app.storage.repositories import CampaignRepository
from app.storage.turns import TurnRepository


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


def test_rule_outcomes_are_persisted_separately_from_turn_narration() -> None:
    database = Database("sqlite://")
    database.create_schema()
    campaign = Campaign(
        title="Ash Coast",
        user_character_id=uuid4(),
        primary_npc_id=uuid4(),
    )
    result = NarrativeCheckEngine().resolve(
        NarrativeCheckRequest(
            check_kind="ability",
            ability="strength",
            ability_score=14,
            dc=10,
            seed=1,
        )
    )

    with next(database.sessions()) as session:
        CampaignRepository(session).save(campaign)
        TurnRepository(session).save(
            Turn(
                campaign_id=campaign.id,
                player_input="Lift the gate",
                narration="The gate rises.",
                rules_results=[result],
            )
        )

        outcomes = TurnRepository(session).list_rule_outcomes(campaign.id)
        assert outcomes == [result]
