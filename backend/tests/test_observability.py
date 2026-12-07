import logging
import json

from app.observability import StructuredFormatter, redact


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
