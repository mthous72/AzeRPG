import pytest
from pydantic import ValidationError

from app.config import Environment, ProviderMode, Settings


@pytest.fixture(autouse=True)
def _no_settings_environment(monkeypatch: pytest.MonkeyPatch) -> None:
    """These tests check the class defaults, not the test-wide mock settings."""
    for name in ("AZERPG_ENVIRONMENT", "AZERPG_PROVIDER_MODE", "AZERPG_OPENROUTER_API_KEY"):
        monkeypatch.delenv(name, raising=False)


def test_development_defaults_are_safe_for_local_testing() -> None:
    settings = Settings(_env_file=None)

    assert settings.environment == "development"
    assert settings.provider_mode == "direct"
    assert settings.openrouter_api_key is None


def test_invalid_provider_mode_is_rejected() -> None:
    with pytest.raises(ValidationError, match="AZERPG_PROVIDER_MODE"):
        Settings(_env_file=None, provider_mode="unknown")


def test_production_backend_requires_pinned_sx5_but_not_a_server_key() -> None:
    with pytest.raises(ValidationError, match="AZERPG_SX5_SOURCE_URL"):
        Settings(
            _env_file=None,
            environment="production", provider_mode="backend",
        )
    settings = Settings(
        _env_file=None,
        environment="production", provider_mode="backend",
        sx5_source_url="https://example.test/sx5.txt", sx5_sha256="a" * 64,
    )
    assert settings.openrouter_api_key is None


def test_production_direct_mode_accepts_user_supplied_keyless_backend() -> None:
    settings = Settings(
        _env_file=None,
        environment="production",
        provider_mode="direct",
        sx5_source_url="https://example.test/sx5.txt",
        sx5_sha256="a" * 64,
    )

    assert settings.openrouter_api_key is None


def test_prod_is_read_as_production() -> None:
    settings = Settings(
        _env_file=None,
        environment="prod",
        sx5_source_url="https://example.test/sx5.txt",
        sx5_sha256="a" * 64,
    )

    assert settings.environment is Environment.PRODUCTION
    assert settings.is_production


def test_unknown_environment_is_rejected() -> None:
    with pytest.raises(ValidationError, match="AZERPG_ENVIRONMENT"):
        Settings(_env_file=None, environment="producton")


def test_provider_mode_is_read_as_an_enum() -> None:
    settings = Settings(_env_file=None, provider_mode="backend")

    assert settings.provider_mode is ProviderMode.BACKEND
