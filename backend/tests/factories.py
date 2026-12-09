"""Builders shared by the backend tests.

Import from here instead of repeating setup in each file:

- `campaign_api()` builds an app, seeds two characters and creates a campaign
  through the API, returning everything a route test needs.
- `ScriptedProvider` and `BarrierProvider` stand in for the LLM provider.
- `openrouter_delta()` / `openrouter_stream()` build OpenRouter SSE bodies.
- `parse_sse()` reads the backend's turn stream.
- `png_chunk()` / `png_file()` build PNG character cards.

The release smoke tools in `backend/tools/` run as standalone scripts, so they
keep their own small copies of the SSE helpers.
"""

import asyncio
import json
import struct
import threading
import zlib
from collections.abc import AsyncIterator
from dataclasses import dataclass
from typing import Any
from uuid import UUID

import httpx
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.domain.schemas import Campaign, Character, CharacterRole, Turn
from app.main import create_app
from app.providers.protocol import ChatMessage, TurnPrompt
from app.storage.characters import CharacterRepository
from app.storage.turns import TurnRepository

# --- App and campaign -------------------------------------------------------


def make_app(provider: object | None = None, database_url: str = "sqlite://") -> FastAPI:
    """A fresh app on its own database, optionally with a fake LLM provider."""
    app = create_app(database_url)
    if provider is not None:
        app.state.llm_provider = provider
    return app


def save_characters(
    app: FastAPI,
    user: Character | None = None,
    npc: Character | None = None,
) -> tuple[Character, Character]:
    """Store a player character and a primary NPC (Mara and Edrin by default)."""
    user = user or Character(name="Mara", role=CharacterRole.USER)
    npc = npc or Character(name="Edrin", role=CharacterRole.NPC)
    with app.state.database.session_factory() as session:
        characters = CharacterRepository(session)
        characters.save(user)
        characters.save(npc)
    return user, npc


def create_campaign(
    app: FastAPI,
    client: TestClient,
    *,
    user: Character | None = None,
    npc: Character | None = None,
    **fields: Any,
) -> str:
    """Seed the two characters, create a campaign through the API, return its ID.

    `fields` override or extend the request body (title defaults to "Ash Coast").
    """
    user, npc = save_characters(app, user, npc)
    response = client.post(
        "/api/v1/campaigns",
        json={
            "title": "Ash Coast",
            "user_character_id": str(user.id),
            "primary_npc_id": str(npc.id),
            **fields,
        },
    )
    assert response.status_code == 201, response.text
    campaign_id: str = response.json()["id"]
    return campaign_id


@dataclass
class ApiCampaign:
    """An app, a client for it, and one campaign created through the API."""

    app: FastAPI
    client: TestClient
    id: str

    def stream_turn(self, player_input: str = "look", **fields: Any) -> httpx.Response:
        """Play one turn and return the whole SSE response."""
        return self.client.post(
            f"/api/v1/campaigns/{self.id}/turns/stream",
            json={"player_input": player_input, **fields},
        )

    def saved_turns(self) -> list[Turn]:
        """The turns stored for this campaign, read straight from the database."""
        with self.app.state.database.session_factory() as session:
            return TurnRepository(session).list_for_campaign(UUID(self.id))


def campaign_api(
    provider: object | None = None,
    *,
    database_url: str = "sqlite://",
    raise_server_exceptions: bool = True,
    user: Character | None = None,
    npc: Character | None = None,
    **fields: Any,
) -> ApiCampaign:
    """Build an app with `provider`, then create a campaign through the API.

    Pass `raise_server_exceptions=False` to see an unhandled error as a 500
    response instead of an exception in the test.
    """
    app = make_app(provider, database_url)
    client = TestClient(app, raise_server_exceptions=raise_server_exceptions)
    campaign_id = create_campaign(app, client, user=user, npc=npc, **fields)
    return ApiCampaign(app, client, campaign_id)


# --- Prompts ----------------------------------------------------------------


def user_prompt(text: str) -> TurnPrompt:
    """A prompt of one user message, for calling a provider directly."""
    return TurnPrompt((ChatMessage("user", text),))


def player_prompt(campaign: Campaign, player_input: str) -> TurnPrompt:
    """A prompt builder for a `TurnGenerator` that needs no campaign context."""
    return user_prompt(f"Player action: {player_input}")


# --- Fake providers ---------------------------------------------------------


class ScriptedProvider:
    """Yields `chunks` in order, then raises `error` if one is given.

    Every prompt it receives is kept in `prompts`.
    """

    def __init__(self, *chunks: str, error: BaseException | None = None) -> None:
        self.chunks = chunks
        self.error = error
        self.prompts: list[Any] = []

    @property
    def last_prompt(self) -> Any:
        return self.prompts[-1] if self.prompts else None

    async def stream(self, prompt: Any) -> AsyncIterator[str]:
        self.prompts.append(prompt)
        for chunk in self.chunks:
            yield chunk
        if self.error is not None:
            raise self.error


class BarrierProvider:
    """Holds every call until `parties` calls are in flight, then replies.

    Use it to make concurrent requests overlap for certain.
    """

    def __init__(self, reply: str, parties: int = 2, timeout: float = 5) -> None:
        self.reply = reply
        self.timeout = timeout
        self.barrier = threading.Barrier(parties)

    async def stream(self, prompt: Any) -> AsyncIterator[str]:
        del prompt
        await asyncio.to_thread(self.barrier.wait, self.timeout)
        yield self.reply


# --- SSE --------------------------------------------------------------------


def openrouter_delta(text: str, finish_reason: str | None = None) -> bytes:
    """One OpenRouter streaming chunk, including its blank-line terminator."""
    choice: dict[str, Any] = {"delta": {"content": text}}
    if finish_reason is not None:
        choice["finish_reason"] = finish_reason
    return f"data: {json.dumps({'choices': [choice]})}\n\n".encode()


OPENROUTER_DONE = b"data: [DONE]\n\n"


def openrouter_stream(*texts: str, finish_reason: str | None = None) -> bytes:
    """A whole OpenRouter reply: one chunk per text, then `[DONE]`.

    `finish_reason` goes on the last chunk.
    """
    chunks = [
        openrouter_delta(text, finish_reason if index == len(texts) - 1 else None)
        for index, text in enumerate(texts)
    ]
    return b"".join(chunks) + OPENROUTER_DONE


def parse_sse(body: str) -> list[tuple[str, dict[str, Any]]]:
    """Split the backend's turn stream into (event name, JSON data) pairs."""
    events = []
    for block in body.replace("\r\n", "\n").split("\n\n"):
        name, data = "message", []
        for line in block.split("\n"):
            if line.startswith("event:"):
                name = line[6:].strip()
            elif line.startswith("data:"):
                data.append(line[5:].strip())
        if data:
            events.append((name, json.loads("\n".join(data))))
    return events


def streamed_narration(body: str) -> str:
    """The narration text a player sees, without the state marker event."""
    return "".join(
        str(data["text"])
        for name, data in parse_sse(body)
        if name == "message" and not str(data.get("text", "")).startswith("__AZERPG_STATE__:")
    )


def completed_turn_id(body: str) -> str | None:
    """The turn ID from the stream's `complete` event; fails if there is none."""
    completes = [data for name, data in parse_sse(body) if name == "complete"]
    assert completes, f"no complete event in {body!r}"
    turn_id: str | None = completes[-1].get("turn_id")
    return turn_id


# --- PNG cards --------------------------------------------------------------

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


def png_chunk(chunk_type: bytes, data: bytes, crc: int | None = None) -> bytes:
    """One PNG chunk; pass `crc` to store a wrong checksum on purpose."""
    if crc is None:
        crc = zlib.crc32(chunk_type + data)
    return struct.pack(">I", len(data)) + chunk_type + data + struct.pack(">I", crc)


def png_file(*chunks: bytes) -> bytes:
    """A PNG made of `chunks`, ending with IEND."""
    return PNG_SIGNATURE + b"".join(chunks) + png_chunk(b"IEND", b"")
