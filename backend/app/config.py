from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "AzeRPG API"
    environment: str = "development"
    openrouter_api_key: str | None = None
    openrouter_base_url: str = "https://openrouter.ai/api/v1"
    openrouter_model: str = "openai/gpt-4o-mini"
    openrouter_temperature: float = 0.7
    openrouter_max_output_tokens: int = 2048
    openrouter_timeout: float = 30.0
    openrouter_retries: int = 2
    sx5_source_url: str | None = None
    sx5_sha256: str | None = None

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="AZERPG_",
        extra="ignore",
    )


@lru_cache
def get_settings() -> Settings:
    return Settings()
