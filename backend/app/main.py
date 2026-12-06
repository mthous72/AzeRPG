from collections.abc import Generator
from typing import Annotated
from uuid import UUID

from fastapi import Depends, FastAPI, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from .config import get_settings
from .domain.schemas import Campaign, CampaignPromptSettings
from .storage.database import Database
from .storage.repositories import CampaignRepository


class HealthResponse(BaseModel):
    status: str
    environment: str


class CreateCampaignRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    premise: str = ""
    user_character_id: UUID
    primary_npc_id: UUID


def create_app(database_url: str | None = None) -> FastAPI:
    settings = get_settings()
    database = Database(database_url or "sqlite:///./azerpg.db")
    database.create_schema()
    app = FastAPI(title=settings.app_name, version="0.1.0")
    app.state.database = database

    def get_session() -> Generator[Session, None, None]:
        session = database.session_factory()
        try:
            yield session
        finally:
            session.close()

    def find_campaign(campaign_id: UUID, session: Session) -> Campaign:
        campaign = CampaignRepository(session).get(campaign_id)
        if campaign is None:
            raise HTTPException(status_code=404, detail="campaign not found")
        return campaign

    @app.get("/api/v1/health", response_model=HealthResponse)
    async def health() -> HealthResponse:
        return HealthResponse(status="ok", environment=settings.environment)

    @app.post("/api/v1/campaigns", response_model=Campaign, status_code=201)
    async def create_campaign(
        request: CreateCampaignRequest,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        campaign = Campaign(
            title=request.title,
            premise=request.premise,
            user_character_id=request.user_character_id,
            primary_npc_id=request.primary_npc_id,
        )
        CampaignRepository(session).save(campaign)
        return campaign

    @app.get("/api/v1/campaigns/{campaign_id}", response_model=Campaign)
    async def get_campaign(
        campaign_id: UUID,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        return find_campaign(campaign_id, session)

    @app.patch("/api/v1/campaigns/{campaign_id}/prompt-settings", response_model=Campaign)
    async def update_prompt_settings(
        campaign_id: UUID,
        settings_update: CampaignPromptSettings,
        session: Annotated[Session, Depends(get_session)],
    ) -> Campaign:
        campaign = find_campaign(campaign_id, session)
        updated = campaign.model_copy(update={"prompt_settings": settings_update})
        CampaignRepository(session).save(updated)
        return updated

    return app


app = create_app()
