"""Service health."""


from fastapi import APIRouter
from pydantic import BaseModel

from app.api.deps import (
    SettingsDep,
)


class HealthResponse(BaseModel):
    status: str
    environment: str


router = APIRouter(tags=["health"])


@router.get("/api/v1/health", response_model=HealthResponse)
async def health(settings: SettingsDep) -> HealthResponse:
    return HealthResponse(status="ok", environment=settings.environment)
