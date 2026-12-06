from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.domain.schemas import Campaign
from app.storage.repositories import CampaignRepository

router = APIRouter(prefix="/campaigns", tags=["campaigns"])


class CreateCampaignRequest(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    premise: str = ""
    user_character_id: UUID
    primary_npc_id: UUID


def get_repository(session: Session = Depends()) -> CampaignRepository:
    raise RuntimeError("repository dependency must be configured by the application")


def build_router(repository_factory: object) -> APIRouter:
    del repository_factory
    return router
