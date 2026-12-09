from functools import lru_cache
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

from app.domain.schemas import DEFAULT_MAX_OUTPUT_TOKENS, DEFAULT_MODEL, DEFAULT_TEMPERATURE

# Constraints shared by the settings and the provider options built from them.
NonBlank = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1)]
Temperature = Annotated[float, Field(ge=0, le=2)]
PositiveInt = Annotated[int, Field(gt=0)]
PositiveFloat = Annotated[float, Field(gt=0)]
NonNegativeInt = Annotated[int, Field(ge=0)]


class OpenRouterOptions(BaseModel):
    """How the OpenRouter provider calls the API, checked when built."""

    model_config = ConfigDict(frozen=True)

    base_url: NonBlank = "https://openrouter.ai/api/v1"
    model: NonBlank = DEFAULT_MODEL
    temperature: Temperature = DEFAULT_TEMPERATURE
    max_output_tokens: PositiveInt = DEFAULT_MAX_OUTPUT_TOKENS
    timeout: PositiveFloat = 30.0
    retries: NonNegativeInt = 2


class Settings(BaseSettings):
    app_name: str = "AzeRPG API"
    environment: str = "development"
    log_level: str = "INFO"
    provider_mode: str = "direct"
    openrouter_api_key: str | None = None
    openrouter_base_url: NonBlank = "https://openrouter.ai/api/v1"
    openrouter_model: NonBlank = DEFAULT_MODEL
    openrouter_temperature: Temperature = DEFAULT_TEMPERATURE
    openrouter_max_output_tokens: PositiveInt = DEFAULT_MAX_OUTPUT_TOKENS
    openrouter_timeout: PositiveFloat = 30.0
    openrouter_retries: NonNegativeInt = 2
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
        return self.environment in {"production", "prod"}

    @model_validator(mode="after")
    def validate_runtime_configuration(self) -> "Settings":
        if self.provider_mode not in {"direct", "backend", "mock"}:
            raise ValueError("AZERPG_PROVIDER_MODE must be 'direct', 'backend', or 'mock'")
        if self.is_production and (not self.sx5_source_url or not self.sx5_sha256):
            raise ValueError(
                "AZERPG_SX5_SOURCE_URL and AZERPG_SX5_SHA256 are required in production"
            )
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()
