"""Only narration reaches the player; proposals are parsed separately (#107)."""

import json

import pytest
from factories import campaign_api, streamed_narration

from app.engine.turn_output import (
    STRUCTURED_OUTPUT_CONTRACT,
    NarrationStream,
    parse_provider_response,
)

STRUCTURED = json.dumps(
    {
        "narration": 'Edrin bows. "Welcome," he says.\nThe café is quiet 🌙.',
        "proposals": [
            {
                "type": "npc_state",
                "updates": {
                    "emotions": {"trust": 0.5},
                    "private_notes": ["Edrin secretly serves the smugglers"],
                },
                "reason": "The parley went well.",
            }
        ],
    },
    ensure_ascii=True,  # \uXXXX escapes, including a surrogate pair for the emoji
)
NARRATION = json.loads(STRUCTURED)["narration"]


def _stream(text: str, size: int) -> tuple[str, NarrationStream]:
    stream = NarrationStream()
    out = "".join(stream.feed(text[i : i + size]) for i in range(0, len(text), size))
    return out + stream.finish(), stream


@pytest.mark.parametrize("size", [1, 2, 3, 5, 7, 64, 10_000])
def test_structured_reply_streams_only_narration(size: int) -> None:
    out, stream = _stream(STRUCTURED, size)
    assert out == NARRATION
    assert stream.emitted == NARRATION
    assert stream.structured


@pytest.mark.parametrize("size", [1, 4, 10_000])
def test_plain_reply_passes_through_unchanged(size: int) -> None:
    text = "  The shrine glows.\nA door opens."
    out, stream = _stream(text, size)
    assert out == text
    assert not stream.structured


TRICKY_REPLIES = [
    '{"proposals": [], "narration": "Narration after proposals."}',
    '{"proposals": [{"reason": "narration", "updates": {"narration": "no"}}], "narration": "Yes."}',
    '{"note": "a \\"narration\\" key", "narration": "Escaped key text."}',
    '{"note": "x", "narration" : "Spaced colon.", "proposals": []}',
    r'{"narration":"Tight.\nTwo lines é \\ done","proposals":[]}',
    '{"list": [{"narration": "nested"}, "narration"], "narration": "Top level."}',
]


@pytest.mark.parametrize("reply", TRICKY_REPLIES)
@pytest.mark.parametrize("size", [1, 3, 10_000])
def test_streamed_narration_matches_the_parsed_reply(reply: str, size: int) -> None:
    out, stream = _stream(reply, size)
    narration, _ = parse_provider_response(reply)
    assert out == narration
    assert stream.emitted == narration


def test_json_string_reply_is_plain_text() -> None:
    out, stream = _stream('"Quoted narration."', 1)
    assert out == '"Quoted narration."'
    assert not stream.structured


def test_nested_narration_key_is_not_streamed() -> None:
    reply = json.dumps(
        {
            "proposals": [{"type": "npc_state", "updates": {"narration": "SECRET"}}],
            "narration": "Visible.",
        }
    )
    out, _ = _stream(reply, 1)
    assert out == "Visible."


def test_code_fenced_reply_is_structured() -> None:
    out, stream = _stream("```json\n" + STRUCTURED + "\n```", 3)
    assert out == NARRATION
    assert stream.structured


def test_reply_that_is_only_whitespace_is_flushed_at_the_end() -> None:
    out, stream = _stream("   ", 1)
    assert out == "   "
    assert not stream.structured


# --- Through the API ------------------------------------------------------


class _Provider:
    def __init__(self, reply: str, chunk_size: int = 4) -> None:
        self.reply = reply
        self.chunk_size = chunk_size
        self.prompts: list[str] = []

    async def stream(self, prompt: str):  # type: ignore[no-untyped-def]
        self.prompts.append(prompt)
        for i in range(0, len(self.reply), self.chunk_size):
            yield self.reply[i : i + self.chunk_size]


def test_api_streams_narration_and_applies_proposals_separately() -> None:
    provider = _Provider(STRUCTURED)
    api = campaign_api(provider)
    client, campaign_id = api.client, api.id

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "parley"}
    )

    assert response.status_code == 200
    assert "event: complete" in response.text
    assert streamed_narration(response.text) == NARRATION
    assert "proposals" not in response.text
    assert "smugglers" not in response.text
    [turn] = api.saved_turns()
    assert turn.narration == NARRATION
    assert len(turn.proposed_updates) == 1
    assert len(turn.applied_update_ids) == 1
    campaign = client.get(f"/api/v1/campaigns/{campaign_id}").json()
    assert campaign["primary_npc_state"]["emotions"] == {"trust": 0.5}


def test_api_plain_text_reply_is_saved_as_streamed() -> None:
    api = campaign_api(_Provider("The shrine glows. A door opens."))
    client, campaign_id = api.client, api.id

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )

    assert streamed_narration(response.text) == "The shrine glows. A door opens."
    [turn] = api.saved_turns()
    assert turn.narration == "The shrine glows. A door opens."
    assert turn.proposed_updates == []


@pytest.mark.parametrize(
    "reply",
    [
        '{"narration": "Cut off mid-sent',  # truncated object
        '{"narration": "One.", "narration": "Two."}',  # streamed text != parsed text
        '{"proposals": []}',  # no narration
    ],
)
def test_api_invalid_structured_reply_errors_and_saves_nothing(reply: str) -> None:
    api = campaign_api(_Provider(reply))
    client, campaign_id = api.client, api.id

    response = client.post(
        f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"}
    )

    assert "event: error" in response.text
    assert "event: complete" not in response.text
    assert client.get(f"/api/v1/campaigns/{campaign_id}/turns").json() == []


def test_prompt_states_the_output_contract() -> None:
    provider = _Provider("Plain.")
    api = campaign_api(provider)
    client, campaign_id = api.client, api.id
    client.post(f"/api/v1/campaigns/{campaign_id}/turns/stream", json={"player_input": "look"})
    assert STRUCTURED_OUTPUT_CONTRACT in provider.prompts[0].text
