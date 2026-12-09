"""Backend turn prompts carry earlier turns within a budget (#237)."""

from factories import ScriptedProvider, campaign_api

from app.domain.schemas import Campaign, Turn
from app.engine.turn_history import HISTORY_TURN_LIMIT, TurnHistory
from app.providers.protocol import TurnPrompt, estimate_tokens


def _turns(campaign: Campaign, count: int, narration: str = "The tide rises.") -> list[Turn]:
    return [
        Turn(campaign_id=campaign.id, player_input=f"action {n}", narration=f"{narration} {n}")
        for n in range(count)
    ]


def test_no_turns_means_no_history(campaign: Campaign) -> None:
    history = TurnHistory.from_turns(campaign, [])
    assert history.text == ""


def test_latest_turns_are_quoted_oldest_first(campaign: Campaign) -> None:
    history = TurnHistory.from_turns(campaign, _turns(campaign, 3))

    assert history.recap == ""
    assert history.text == (
        "[Recent turns]\n"
        "Player: action 0\nNarrator: The tide rises. 0\n\n"
        "Player: action 1\nNarrator: The tide rises. 1\n\n"
        "Player: action 2\nNarrator: The tide rises. 2"
    )


def test_older_turns_fall_back_to_the_recap(campaign: Campaign) -> None:
    turns = _turns(campaign, HISTORY_TURN_LIMIT + 2)
    history = TurnHistory.from_turns(campaign, turns)

    assert len(history.recent) == HISTORY_TURN_LIMIT
    assert history.recent[0].startswith("Player: action 2\n")
    assert history.recap == "The tide rises. 0 The tide rises. 1"
    assert history.text.index("[Story so far]") < history.text.index("[Recent turns]")


def test_history_stays_within_the_token_budget(campaign: Campaign) -> None:
    long = "x" * 2000  # about 500 tokens a turn
    turns = _turns(campaign, 6, narration=long)
    history = TurnHistory.from_turns(campaign, turns, budget=1200)

    assert len(history.recent) == 2
    assert history.recap.startswith("…")
    assert estimate_tokens(history.recap) + sum(map(estimate_tokens, history.recent)) <= 1200


def test_a_latest_turn_over_budget_keeps_its_end(campaign: Campaign) -> None:
    turns = _turns(campaign, 2, narration="y" * 4000 + " the end")
    history = TurnHistory.from_turns(campaign, turns, budget=100)

    assert len(history.recent) == 1
    assert history.recent[0].startswith("…")
    assert history.recent[0].endswith("the end 1")
    assert history.recap == ""


def test_a_backend_turn_sees_the_previous_turn() -> None:
    provider = ScriptedProvider("The gate creaks open.")
    api = campaign_api(provider)
    for action in ("I open the sea gate.", "I step through it."):
        response = api.client.post(
            f"/api/v1/campaigns/{api.id}/turns/stream", json={"player_input": action}
        )
        assert "event: complete" in response.text

    first, second = provider.prompts[-2:]
    assert isinstance(first, TurnPrompt) and isinstance(second, TurnPrompt)
    assert not any("[Recent turns]" in message.content for message in first.messages)
    history = [m for m in second.messages if m.content.startswith("[Recent turns]")]
    assert len(history) == 1
    assert history[0].role == "user"
    assert "Player: I open the sea gate.\nNarrator: The gate creaks open." in history[0].content
    assert second.messages[-1].content == "Player action: I step through it."
