"""Application factory: configuration, middleware and routers."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .api import campaigns, health, outlines, rules, turns
from .api.characters import character_router
from .api.deps import get_session
from .api.errors import register_error_handlers
from .config import Environment, ProviderMode, get_settings
from .observability import RequestLoggingMiddleware, configure_logging
from .providers.mock import MockLLMProvider
from .providers.openrouter import OpenRouterLLMProvider
from .storage.database import DEFAULT_DATABASE_URL, Database


def create_app(database_url: str | None = None) -> FastAPI:
    settings = get_settings()
    configure_logging(settings.log_level)
    database = Database(database_url or DEFAULT_DATABASE_URL)
    database.create_schema()

    @asynccontextmanager
    async def lifespan(_: FastAPI) -> AsyncIterator[None]:
        # Close the database's connections when the server shuts down.
        try:
            yield
        finally:
            database.close()

    app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
    register_error_handlers(app)
    app.add_middleware(RequestLoggingMiddleware)
    if settings.environment is Environment.DEVELOPMENT:
        app.add_middleware(
            CORSMiddleware,
            allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
            allow_methods=["*"],
            allow_headers=["*"],
            expose_headers=["X-Request-ID"],
        )
    app.state.database = database
    app.state.settings = settings
    app.state.llm_provider = (
        MockLLMProvider("The shrine glows.", chunk_size=12)
        if settings.provider_mode is ProviderMode.MOCK
        else OpenRouterLLMProvider.from_settings(settings, settings.openrouter_api_key)
        if settings.openrouter_api_key
        else None
    )

    app.include_router(health.router)
    app.include_router(character_router(get_session))
    app.include_router(campaigns.router)
    app.include_router(outlines.router)
    app.include_router(turns.router)
    app.include_router(rules.router)
    return app
