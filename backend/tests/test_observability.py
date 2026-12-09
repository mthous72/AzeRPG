import json
import logging
from collections.abc import Iterator
from contextlib import AbstractContextManager
from typing import Any

import pytest

from app.observability import StructuredFormatter, logged_outcome, redact


def test_redact_removes_supported_credentials() -> None:
    message = "Authorization: Bearer sk-or-v1-secret api_key=another-secret"

    safe = redact(message)

    assert "sk-or-v1-secret" not in safe
    assert "another-secret" not in safe
    assert "[REDACTED]" in safe


def test_structured_formatter_emits_level_and_request_id_without_secret() -> None:
    record = logging.LogRecord(
        "test", logging.ERROR, __file__, 1, "failed Bearer sk-or-v1-secret", (), None
    )
    record.request_id = "request-123"

    payload = json.loads(StructuredFormatter().format(record))

    assert payload["level"] == "error"
    assert payload["request_id"] == "request-123"
    assert "sk-or-v1-secret" not in payload["message"]


class _CodedError(Exception):
    def __init__(self, code: str) -> None:
        super().__init__("failed")
        self.code = code


def _outcomes(caplog: pytest.LogCaptureFixture) -> list[dict[str, object]]:
    return [record.event_fields for record in caplog.records]  # type: ignore[attr-defined]


def test_logged_outcome_reports_ok_coded_unexpected_and_cancelled(
    caplog: pytest.LogCaptureFixture,
) -> None:
    logger = logging.getLogger("azerpg.test")
    caplog.set_level(logging.INFO, logger="azerpg.test")

    def track(**fields: Any) -> AbstractContextManager[None]:
        return logged_outcome(
            logger, "test_event", coded=_CodedError, unexpected_code="test_unexpected", **fields
        )

    with track(operation="x"):
        pass
    with pytest.raises(_CodedError), track():
        raise _CodedError("test_known")
    with pytest.raises(ValueError), track():
        raise ValueError("boom")

    def generator() -> Iterator[int]:
        with track(details=lambda: {"chunks": 1}):
            yield 1
            yield 2

    stream = generator()
    next(stream)
    stream.close()

    events = _outcomes(caplog)
    assert [(e["outcome"], e["error_code"]) for e in events] == [
        ("ok", None),
        ("error", "test_known"),
        ("error", "test_unexpected"),
        ("cancelled", None),
    ]
    assert events[0]["operation"] == "x"
    assert events[3]["chunks"] == 1
    assert [record.levelno for record in caplog.records] == [
        logging.INFO,
        logging.WARNING,
        logging.WARNING,
        logging.WARNING,
    ]
    assert all(isinstance(e["duration_ms"], float) for e in events)
