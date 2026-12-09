from functools import lru_cache

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

from app.domain.schemas import DEFAULT_MAX_OUTPUT_TOKENS, DEFAULT_MODEL, DEFAULT_TEMPERATURE


class Settings(BaseSettings):
    app_name: str = "AzeRPG API"
    environment: str = "development"
    log_level: str = "INFO"
    provider_mode: str = "direct"
    openrouter_api_key: str | None = None
    openrouter_base_url: str = "https://openrouter.ai/api/v1"
    openrouter_model: str = DEFAULT_MODEL
    openrouter_temperature: float = DEFAULT_TEMPERATURE
    openrouter_max_output_tokens: int = DEFAULT_MAX_OUTPUT_TOKENS
    openrouter_timeout: float = 30.0
    openrouter_retries: int = 2
    sx5_source_url: str | None = None
    sx5_sha256: str | None = None

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="AZERPG_",
        extra="ignore",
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
