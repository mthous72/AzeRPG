"""Structured, redacted logging for the backend.

Every log line is one JSON object. Request handling sets a request ID that is
added to every line logged while that request runs. Events written with
``log_event`` carry their fields at the top level of the JSON object, so they
can be filtered and charted. See docs/operations/observability.md for the
event names, fields and error codes.

What must never be logged: OpenRouter keys and other credentials, prompts,
generated text, player input, and campaign or character data. Provider and
turn events are built from fixed field names and numbers for that reason,
and ``redact`` is a second line of defence for anything that slips into a
message.
"""

import json
import logging
import re
import time
from collections.abc import Callable, Iterator
from contextlib import contextmanager
from contextvars import ContextVar
from typing import Any
from uuid import uuid4

from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint
from starlette.requests import Request
from starlette.responses import Response

request_id_var: ContextVar[str | None] = ContextVar("azerpg_request_id", default=None)

_REDACTED = "[REDACTED]"
_SECRET_PATTERNS = (
    # Authorization headers keep their scheme: "Authorization: Bearer [REDACTED]".
    re.compile(r"(?i)(authorization\s*[:=]\s*(?:bearer|basic|token)?\s*)[^\s,;\"']+"),
    re.compile(r"(?i)(bearer\s+)[^\s,;\"']+"),
    # Named credentials: api_key=..., "x-openrouter-key": "...", password: ...
    re.compile(
        r"(?i)((?:api[_-]?key|x-openrouter-key|openrouter[_-]?key|access[_-]?token|"
        r"refresh[_-]?token|secret|password)[\"']?\s*[:=]\s*[\"']?)[^\s,;\"']+"
    ),
    # Key-like values on their own: OpenRouter and similar "sk-" keys.
    re.compile(r"()\bsk-[A-Za-z0-9_-]{8,}"),
    # Long unbroken letters and digits look like keys. UUIDs are split by
    # hyphens into short groups, and snake_case names by underscores.
    re.compile(r"()\b[A-Za-z0-9]{32,}\b"),
)
_MAX_TEXT = 300
_SAFE_REQUEST_ID = re.compile(r"[A-Za-z0-9._-]{1,64}")


def redact(value: object) -> str:
    text = str(value)
    for pattern in _SECRET_PATTERNS:
        text = pattern.sub(lambda match: f"{match.group(1)}{_REDACTED}", text)
    return text


def _safe_value(value: object) -> object:
    if value is None or isinstance(value, bool | int | float):
        return value
    text = redact(value)
    return text if len(text) <= _MAX_TEXT else f"{text[:_MAX_TEXT]}..."


class StructuredFormatter(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, object] = {
            "level": record.levelname.lower(),
            "logger": record.name,
            "message": _safe_value(record.getMessage()),
        }
        request_id = getattr(record, "request_id", None) or request_id_var.get()
        if request_id:
            payload["request_id"] = request_id
        fields = getattr(record, "event_fields", None)
        if isinstance(fields, dict):
            for key, value in fields.items():
                if key not in payload:
                    payload[str(key)] = _safe_value(value)
        if record.exc_info and record.exc_info[0] is not None:
            # The exception type only: messages and tracebacks can quote
            # prompts, model output or request bodies.
            payload["error_type"] = record.exc_info[0].__name__
        return json.dumps(payload, ensure_ascii=True)


def log_event(
    logger: logging.Logger,
    event: str,
    *,
    level: int = logging.INFO,
    **fields: Any,
) -> None:
    """Log a structured event. Pass only numbers and fixed identifiers as fields."""

    logger.log(level, event, extra={"event_fields": {"event": event, **fields}})


@contextmanager
def logged_outcome(
    logger: logging.Logger,
    event: str,
    *,
    coded: type[Exception],
    unexpected_code: str,
    details: Callable[[], dict[str, Any]] | None = None,
    **fields: Any,
) -> Iterator[None]:
    """Log one `event` when the block ends, with its outcome, error code and duration.

    The outcome is "ok", "error" or, when the block is closed or cancelled
    before it finishes, "cancelled". An error of type `coded` reports its own
    ``code``; any other error reports `unexpected_code`. `details` is called
    at the end for fields that are only known then. Errors are re-raised.
    """
    started = time.perf_counter()
    outcome = "cancelled"
    error_code: str | None = None
    try:
        yield
        outcome = "ok"
    except Exception as exc:
        outcome = "error"
        error_code = getattr(exc, "code", None) if isinstance(exc, coded) else None
        error_code = error_code or unexpected_code
        raise
    finally:
        log_event(
            logger,
            event,
            level=logging.INFO if outcome == "ok" else logging.WARNING,
            **fields,
            **(details() if details else {}),
            outcome=outcome,
            error_code=error_code,
            duration_ms=round((time.perf_counter() - started) * 1000, 1),
        )


def configure_logging(level: str) -> None:
    handler = logging.StreamHandler()
    handler.setFormatter(StructuredFormatter())
    root = logging.getLogger()
    root.handlers.clear()
    root.addHandler(handler)
    root.setLevel(getattr(logging, level.upper(), logging.INFO))


def _request_id(request: Request) -> str:
    supplied = request.headers.get("X-Request-ID", "")
    # A caller-supplied ID is echoed into logs and headers, so only accept a
    # short, plain one.
    return supplied if _SAFE_REQUEST_ID.fullmatch(supplied) else str(uuid4())


class RequestLoggingMiddleware(BaseHTTPMiddleware):
    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        request_id = _request_id(request)
        token = request_id_var.set(request_id)
        logger = logging.getLogger("azerpg.request")
        started = time.perf_counter()
        try:
            response = await call_next(request)
        except Exception:
            logger.exception(
                "unhandled request error",
                extra={
                    "request_id": request_id,
                    "event_fields": {
                        "event": "request_failed",
                        **self._fields(request, started, 500),
                    },
                },
            )
            raise
        finally:
            request_id_var.reset(token)
        response.headers["X-Request-ID"] = request_id
        fields = self._fields(request, started, response.status_code)
        logger.info(
            "request_completed",
            extra={
                "request_id": request_id,
                "event_fields": {"event": "request_completed", **fields},
            },
        )
        return response

    @staticmethod
    def _fields(request: Request, started: float, status: int) -> dict[str, object]:
        # The route template, not the URL: paths carry campaign and turn IDs.
        route = request.scope.get("route")
        return {
            "method": request.method,
            "route": getattr(route, "path", "unmatched"),
            "status": status,
            "duration_ms": round((time.perf_counter() - started) * 1000, 1),
        }
