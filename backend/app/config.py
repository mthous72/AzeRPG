from enum import StrEnum
from functools import lru_cache
from typing import Annotated, Any

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    field_validator,
    model_validator,
)
from pydantic_settings import BaseSettings, SettingsConfigDict

from app.domain.schemas import DEFAULT_MAX_OUTPUT_TOKENS, DEFAULT_MODEL, DEFAULT_TEMPERATURE

# Constraints shared by the settings and the provider options built from them.
NonBlank = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]
Temperature = Annotated[float, Field(ge=0, le=2)]
PositiveInt = Annotated[int, Field(gt=0)]
PositiveFloat = Annotated[float, Field(gt=0)]
NonNegativeInt = Annotated[int, Field(ge=0)]


class ProviderMode(StrEnum):
    """Where turn text comes from (AZERPG_PROVIDER_MODE)."""

    DIRECT = "direct"  # the server's own OpenRouter key
    BACKEND = "backend"  # each player's key, sent with the request
    MOCK = "mock"  # canned text, for tests and demos


class Environment(StrEnum):
    """The deployment (AZERPG_ENVIRONMENT); "prod" is read as production."""

    DEVELOPMENT = "development"
    PRODUCTION = "production"


class OpenRouterOptions(BaseModel):
    """How the OpenRouter provider calls the API, checked when built."""

    model_config = ConfigDict(frozen=True)

    base_url: NonBlank = "https://openrouter.ai/api/v1"
    model: NonBlank = DEFAULT_MODEL
    temperature: Temperature = DEFAULT_TEMPERATURE
    max_output_tokens: PositiveInt = DEFAULT_MAX_OUTPUT_TOKENS
    timeout: PositiveFloat = 30.0
    retries: NonNegativeInt = 2


_OPENROUTER_DEFAULTS = OpenRouterOptions()


class Settings(BaseSettings):
    app_name: str = "AzeRPG API"
    environment: Environment = Environment.DEVELOPMENT
    log_level: str = "INFO"
    provider_mode: ProviderMode = ProviderMode.DIRECT
    openrouter_api_key: str | None = None
    # The defaults come from OpenRouterOptions, so they are written once.
    openrouter_base_url: NonBlank = _OPENROUTER_DEFAULTS.base_url
    openrouter_model: NonBlank = _OPENROUTER_DEFAULTS.model
    openrouter_temperature: Temperature = _OPENROUTER_DEFAULTS.temperature
    openrouter_max_output_tokens: PositiveInt = _OPENROUTER_DEFAULTS.max_output_tokens
    openrouter_timeout: PositiveFloat = _OPENROUTER_DEFAULTS.timeout
    openrouter_retries: NonNegativeInt = _OPENROUTER_DEFAULTS.retries
    sx5_source_url: str | None = None
    sx5_sha256: str | None = None

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="AZERPG_",
        extra="ignore",
    )

    @property
    def openrouter_options(self) -> OpenRouterOptions:
        return OpenRouterOptions(
            base_url=self.openrouter_base_url,
            model=self.openrouter_model,
            temperature=self.openrouter_temperature,
            max_output_tokens=self.openrouter_max_output_tokens,
            timeout=self.openrouter_timeout,
            retries=self.openrouter_retries,
        )

    @property
    def is_production(self) -> bool:
        return self.environment is Environment.PRODUCTION

    @field_validator("environment", mode="before")
    @classmethod
    def _read_environment(cls, value: Any) -> Any:
        if value == "prod":
            return Environment.PRODUCTION
        if value not in set(Environment):
            raise ValueError("AZERPG_ENVIRONMENT must be 'development' or 'production'")
        return value

    @field_validator("provider_mode", mode="before")
    @classmethod
    def _read_provider_mode(cls, value: Any) -> Any:
        if value not in set(ProviderMode):
            raise ValueError("AZERPG_PROVIDER_MODE must be 'direct', 'backend', or 'mock'")
        return value

    @model_validator(mode="after")
    def validate_runtime_configuration(self) -> "Settings":
        if self.is_production and (not self.sx5_source_url or not self.sx5_sha256):
            raise ValueError(
                "AZERPG_SX5_SOURCE_URL and AZERPG_SX5_SHA256 are required in production"
            )
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()
