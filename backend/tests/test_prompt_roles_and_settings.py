"""Protected layers are system messages, campaign model settings are used,
and the prompt preview is the real prompt (#108)."""

import json
from collections.abc import Iterator
from pathlib import Path
from uuid import UUID

import httpx
import pytest
from factories import ScriptedProvider, campaign_api
from fastapi.testclient import TestClient

from app.config import OpenRouterOptions, get_settings
from app.domain.schemas import Character, CharacterRole, NPCState
from app.providers.openrouter import OpenRouterLLMProvider
from app.providers.protocol import ChatMessage, ModelOverrides, TurnPrompt
from app.resources.sx5 import clear_sx5_cache
from app.storage.repositories import CampaignRepository

CUSTOM = "Always speak in rhyming couplets."
ACTION = "I open the sea gate."


@pytest.fixture(autouse=True)
def _fresh_caches() -> Iterator[None]:
    get_settings.cache_clear()
    clear_sx5_cache()
    yield
    get_settings.cache_clear()
    clear_sx5_cache()


def _setup(
    model_settings: dict[str, object] | None = None,
) -> tuple[TestClient, str, ScriptedProvider]:
    provider = ScriptedProvider("The gate creaks.")
    npc = Character(name="Edrin", role=CharacterRole.NPC, description="The harbor master.")
    api = campaign_api(
        provider,
        user=Character(name="Ari", role=CharacterRole.USER, description="A tide-reader."),
        npc=npc,
    )
    app, client, campaign_id = api.app, api.client, api.id
    patch: dict[str, object] = {"custom_instructions": CUSTOM, "content_boundaries": "No gore."}
    if model_settings is not None:
        patch["model_settings"] = model_settings
    response = client.patch(f"/api/v1/campaigns/{campaign_id}/prompt-settings", json=patch)
    assert response.status_code == 200
    with app.state.database.session_factory() as session:
        repository = CampaignRepository(session)
        campaign = repository.get(UUID(campaign_id))
        assert campaign is not None
        state = NPCState(character_id=npc.id, goals=["Keep the harbor open"])
        repository.save(campaign.model_copy(update={"primary_npc_state": state}))
    return client, campaign_id, provider


def _turn_prompt(client: TestClient, campaign_id: str, provider: ScriptedProvider) -> TurnPrompt:
    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": ACTION}
    )
    assert "event: complete" in response.text
    prompt = provider.prompts[-1]
    assert isinstance(prompt, TurnPrompt)
    return prompt


def test_protected_layers_are_system_and_user_content_is_separate() -> None:
    client, campaign_id, provider = _setup()
    prompt = _turn_prompt(client, campaign_id, provider)

    assert [message.role for message in prompt.messages] == ["system", "user", "user"]
    system, context, action = (message.content for message in prompt.messages)
    for label in ("[engine]", "[sx5]", "[rules]", "[safety]"):
        assert label in system
    assert '"narration"' in system  # the output contract is protected
    assert "No gore." in system
    assert CUSTOM not in system
    assert ACTION not in system
    assert CUSTOM in context
    assert "[campaign]" in context
    assert "Keep the harbor open" in context
    assert ACTION not in context
    assert action == f"Player action: {ACTION}"


def test_campaign_model_settings_are_used() -> None:
    client, campaign_id, provider = _setup(
        {"model": "test/campaign-model", "temperature": 0.2, "max_output_tokens": 4000}
    )
    prompt = _turn_prompt(client, campaign_id, provider)

    assert prompt.model == ModelOverrides("test/campaign-model", 0.2, 4000)


def test_unset_campaign_model_settings_fall_back_to_server_settings(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("AZERPG_OPENROUTER_MODEL", "server/model")
    monkeypatch.setenv("AZERPG_OPENROUTER_MAX_OUTPUT_TOKENS", "3000")
    get_settings.cache_clear()
    client, campaign_id, provider = _setup(
        {"model": None, "temperature": 0.9, "max_output_tokens": None}
    )
    prompt = _turn_prompt(client, campaign_id, provider)

    # Unset fields use the server's; set fields use the campaign's.
    assert prompt.model == ModelOverrides("server/model", 0.9, 3000)


def test_a_campaign_can_choose_the_default_values_explicitly(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    # #159: a value equal to the built-in default is still the player's choice.
    monkeypatch.setenv("AZERPG_OPENROUTER_MODEL", "server/model")
    monkeypatch.setenv("AZERPG_OPENROUTER_TEMPERATURE", "1.2")
    monkeypatch.setenv("AZERPG_OPENROUTER_MAX_OUTPUT_TOKENS", "3000")
    get_settings.cache_clear()
    client, campaign_id, provider = _setup(
        {"model": "openai/gpt-4o-mini", "temperature": 0.7, "max_output_tokens": 2048}
    )
    prompt = _turn_prompt(client, campaign_id, provider)

    assert prompt.model == ModelOverrides("openai/gpt-4o-mini", 0.7, 2048)


def test_preview_is_the_real_prompt(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    source = tmp_path / "sx5.txt"
    source.write_text("Configured SX-5 framework text.", encoding="utf-8")
    monkeypatch.setenv("AZERPG_SX5_SOURCE_URL", source.as_uri())
    get_settings.cache_clear()
    client, campaign_id, provider = _setup(
        {"model": "test/preview-model", "temperature": 0.3, "max_output_tokens": 1500}
    )
    _turn_prompt(client, campaign_id, provider)  # so the preview has history

    preview = client.post(
        f"/api/v1/campaigns/{campaign_id}/prompt-preview", json={"player_input": ACTION}
    ).json()
    prompt = _turn_prompt(client, campaign_id, provider)

    assert "[Recent turns]\nPlayer: I open the sea gate." in preview["text"]

    assert [(item["role"], item["content"]) for item in preview["messages"]] == [
        (message.role, message.content) for message in prompt.messages
    ]
    assert preview["text"] == prompt.text
    assert "Configured SX-5 framework text." in preview["text"]
    assert "User character: Ari" in preview["text"]
    assert "Keep the harbor open" in preview["text"]
    assert preview["model_settings"] == {
        "model": "test/preview-model",
        "temperature": 0.3,
        "max_output_tokens": 1500,
    }


@pytest.mark.asyncio
async def test_openrouter_sends_roles_and_prompt_model_settings() -> None:
    bodies: list[dict[str, object]] = []

    async def handler(request: httpx.Request) -> httpx.Response:
        bodies.append(json.loads(request.content))
        return httpx.Response(
            200, content=b'data: {"choices":[{"delta":{"content":"Hi"}}]}\n\n'
        )

    prompt = TurnPrompt(
        (ChatMessage("system", "protected"), ChatMessage("user", "Player action: wave")),
        ModelOverrides("campaign/model", 0.1, 777),
    )
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = OpenRouterLLMProvider(
            "key", OpenRouterOptions(base_url="https://router.test"), client=client
        )
        assert [chunk async for chunk in provider.stream(prompt)] == ["Hi"]
        # Without model overrides, the provider's own settings are used.
        plain = TurnPrompt((ChatMessage("user", "plain"),))
        assert [chunk async for chunk in provider.stream(plain)] == ["Hi"]

    assert bodies[0]["messages"] == [
        {"role": "system", "content": "protected"},
        {"role": "user", "content": "Player action: wave"},
    ]
    assert (bodies[0]["model"], bodies[0]["temperature"], bodies[0]["max_tokens"]) == (
        "campaign/model",
        0.1,
        777,
    )
    assert bodies[1]["messages"] == [{"role": "user", "content": "plain"}]
    assert bodies[1]["model"] == "openai/gpt-4o-mini"
