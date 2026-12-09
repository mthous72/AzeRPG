"""Dependencies shared by the API routers."""

import asyncio
from collections.abc import Generator
from typing import Annotated
from uuid import UUID

from fastapi import Depends, HTTPException, Request
from sqlalchemy.orm import Session

from app.config import Settings
from app.domain.schemas import Campaign, CampaignPromptSettings, OutlineDraft
from app.resources.sx5 import load_sx5
from app.storage.repositories import CampaignRepository, OutlineRepository


def get_session(request: Request) -> Generator[Session, None, None]:
    """A database session for one request, closed when the request ends."""
    yield from request.app.state.database.sessions()


SessionDep = Annotated[Session, Depends(get_session)]


def get_settings_for_app(request: Request) -> Settings:
    """The settings the app was created with."""
    settings: Settings = request.app.state.settings
    return settings


SettingsDep = Annotated[Settings, Depends(get_settings_for_app)]


def find_campaign(campaign_id: UUID, session: Session) -> Campaign:
    campaign = CampaignRepository(session).get(campaign_id)
    if campaign is None:
        raise HTTPException(status_code=404, detail="campaign not found")
    return campaign


def campaign_or_404(campaign_id: UUID, session: SessionDep) -> Campaign:
    return find_campaign(campaign_id, session)


# The campaign named in the path, or a 404 before the route body runs.
CampaignDep = Annotated[Campaign, Depends(campaign_or_404)]


def outline_or_404(session: Session, campaign_id: UUID, version: int) -> OutlineDraft:
    draft = OutlineRepository(session).get(campaign_id, version)
    if draft is None:
        raise HTTPException(status_code=404, detail="outline version not found")
    return draft


async def ensure_sx5(settings: Settings) -> None:
    """Load (and cache) the SX-5 framework, or answer 503.

    The first fetch of a remote source is blocking I/O, so it runs in a
    worker thread instead of stalling the event loop.
    """
    try:
        await asyncio.to_thread(load_sx5, settings.sx5_source_url, settings.sx5_sha256)
    except (OSError, ValueError) as exc:
        raise HTTPException(status_code=503, detail="SX-5 framework is unavailable") from exc


def bump_prompt_version(campaign: Campaign, settings_update: CampaignPromptSettings) -> Campaign:
    """Return the campaign with `settings_update` as its next prompt-settings version."""
    next_settings = settings_update.model_copy(
        update={"prompt_version": campaign.prompt_settings.prompt_version + 1}
    )
    return campaign.model_copy(update={"prompt_settings": next_settings})
