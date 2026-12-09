import asyncio
import json
import logging
import time
from collections.abc import AsyncGenerator, AsyncIterator
from contextlib import aclosing
from dataclasses import dataclass
from typing import Any

import httpx

from app.config import Settings
from app.domain.schemas import DEFAULT_MAX_OUTPUT_TOKENS, DEFAULT_MODEL, DEFAULT_TEMPERATURE
from app.observability import log_event
from app.providers.protocol import ProviderError, TurnPrompt

logger = logging.getLogger("azerpg.provider")

# HTTP error statuses: (stable code, what the player sees and what to do).
# Fixed text only: OpenRouter's response body can quote the key or prompt.
_STATUS_ERRORS: dict[int, tuple[str, str]] = {
    401: ("provider_auth", "OpenRouter rejected the key. Check it in OpenRouter settings."),
    403: ("provider_auth", "OpenRouter rejected the key. Check it in OpenRouter settings."),
    402: (
        "provider_payment_required",
        "Your OpenRouter account is out of credit. Add credit and try again.",
    ),
    408: ("provider_timeout", "OpenRouter did not respond in time. Try again shortly."),
    429: (
        "provider_rate_limited",
        "OpenRouter is limiting requests. Wait a moment and try again.",
    ),
}
_SERVER_ERROR = ("provider_unavailable", "OpenRouter is unavailable. Try again shortly.")
_CONNECTION_ERRORS = (httpx.TimeoutException, httpx.NetworkError, httpx.RemoteProtocolError)


class OpenRouterProviderError(ProviderError):
    """Raised when OpenRouter cannot produce a complete response."""


class _Retryable(Exception):
    """An attempt failed before sending any text; `error` is raised if no retry is left."""

    def __init__(self, error: OpenRouterProviderError) -> None:
        super().__init__(error.code)
        self.error = error


@dataclass
class _RequestStats:
    """What the `provider_request` log event reports about one stream() call."""

    attempt: int = 0
    http_status: int | None = None
    chunks: int = 0


class OpenRouterLLMProvider:
    def __init__(
        self,
        api_key: str,
        *,
        base_url: str = "https://openrouter.ai/api/v1",
        model: str = DEFAULT_MODEL,
        temperature: float = DEFAULT_TEMPERATURE,
        max_output_tokens: int = DEFAULT_MAX_OUTPUT_TOKENS,
        timeout: float = 30.0,
        retries: int = 2,
        client: httpx.AsyncClient | None = None,
        mode: str = "direct",
    ) -> None:
        if not api_key.strip():
            raise ValueError("OpenRouter API key is required")
        if not base_url.strip():
            raise ValueError("OpenRouter base URL is required")
        if not model.strip():
            raise ValueError("OpenRouter model is required")
        if not 0 <= temperature <= 2:
            raise ValueError("temperature must be between 0 and 2")
        if max_output_tokens <= 0:
            raise ValueError("max_output_tokens must be positive")
        if timeout <= 0:
            raise ValueError("timeout must be positive")
        if retries < 0:
            raise ValueError("retries cannot be negative")
        self.api_key = api_key
        self.base_url = base_url.rstrip("/")
        self.model = model
        self.temperature = temperature
        self.max_output_tokens = max_output_tokens
        self.timeout = timeout
        self.retries = retries
        self._client = client
        # How the key reached the server, for logs: "direct" (server key) or
        # "backend" (the player's key, sent with the request).
        self.mode = mode

    @classmethod
    def from_settings(cls, settings: Settings, api_key: str) -> "OpenRouterLLMProvider":
        """A provider configured from the server settings, using `api_key`."""
        return cls(
            api_key,
            base_url=settings.openrouter_base_url,
            model=settings.openrouter_model,
            temperature=settings.openrouter_temperature,
            max_output_tokens=settings.openrouter_max_output_tokens,
            timeout=settings.openrouter_timeout,
            retries=settings.openrouter_retries,
            mode=settings.provider_mode,
        )

    def request_body(self, prompt: str | TurnPrompt) -> dict[str, Any]:
        """Build the chat-completions body: role-separated messages and model settings."""
        if isinstance(prompt, TurnPrompt):
            messages = [
                {"role": message.role, "content": message.content}
                for message in prompt.messages
            ]
            overrides = prompt.model
        else:
            messages = [{"role": "user", "content": prompt}]
            overrides = None
        return {
            "model": overrides.model if overrides else self.model,
            "temperature": overrides.temperature if overrides else self.temperature,
            "max_tokens": overrides.max_output_tokens if overrides else self.max_output_tokens,
            "stream": True,
            "messages": messages,
        }

    async def stream(self, prompt: str | TurnPrompt) -> AsyncIterator[str]:
        """Stream assistant text from OpenRouter's chat-completions endpoint.

        Logs one ``provider_request`` event when the request ends, whatever the
        outcome. The event holds numbers and fixed codes only: no prompt, no
        reply and no key.
        """
        body = self.request_body(prompt)
        started = time.perf_counter()
        stats = _RequestStats()
        outcome = "cancelled"
        error_code: str | None = None
        owns_client = self._client is None
        client = self._client or httpx.AsyncClient(timeout=self.timeout)
        try:
            for attempt in range(self.retries + 1):
                stats.attempt = attempt
                try:
                    async with aclosing(self._attempt(client, body, stats)) as chunks:
                        async for chunk in chunks:
                            yield chunk
                except _Retryable as retry:
                    if attempt >= self.retries:
                        raise retry.error from retry.__cause__
                    await self._backoff(attempt)
                    continue
                outcome = "ok"
                return
        except ProviderError as exc:
            outcome = "error"
            error_code = exc.code
            raise
        except Exception as exc:
            outcome = "error"
            error_code = "provider_unexpected"
            raise OpenRouterProviderError(
                "OpenRouter request failed", code="provider_unexpected"
            ) from exc
        finally:
            if owns_client:
                await client.aclose()
            log_event(
                logger,
                "provider_request",
                level=logging.INFO if outcome == "ok" else logging.WARNING,
                operation="chat_stream",
                provider="openrouter",
                provider_mode=self.mode,
                model=str(body.get("model", "")),
                outcome=outcome,
                error_code=error_code,
                http_status=stats.http_status,
                retry_count=stats.attempt,
                chunks=stats.chunks,
                duration_ms=round((time.perf_counter() - started) * 1000, 1),
            )

    async def _attempt(
        self, client: httpx.AsyncClient, body: dict[str, Any], stats: _RequestStats
    ) -> AsyncGenerator[str, None]:
        """One request: yield its text, or raise.

        Raises _Retryable for a failure before any text was sent. Once text has
        been yielded the caller has shown it to the player, so a retry would
        repeat it: later failures raise OpenRouterProviderError directly.
        """
        sent_any = False
        try:
            async with client.stream(
                "POST",
                f"{self.base_url}/chat/completions",
                headers={
                    "Authorization": f"Bearer {self.api_key}",
                    "Content-Type": "application/json",
                },
                json=body,
            ) as response:
                stats.http_status = response.status_code
                if response.status_code >= 400:
                    await response.aread()
                    error = self._status_error(response.status_code)
                    if self._retryable_status(response.status_code):
                        raise _Retryable(error)
                    raise error
                finish_reason: str | None = None
                async for line in response.aiter_lines():
                    event = self._parse_sse_line(line)
                    if event is None:
                        continue
                    content, reason = event
                    if reason is not None:
                        finish_reason = reason
                    if content:
                        sent_any = True
                        stats.chunks += 1
                        yield content
        except _CONNECTION_ERRORS as exc:
            if sent_any:
                raise OpenRouterProviderError(
                    "The connection to OpenRouter was lost mid-reply. Try again.",
                    code="provider_disconnected",
                ) from exc
            timed_out = isinstance(exc, httpx.TimeoutException)
            raise _Retryable(
                OpenRouterProviderError(
                    "OpenRouter did not respond in time. Try again shortly."
                    if timed_out
                    else "Could not reach OpenRouter. Check the server's connection "
                    "and try again.",
                    code="provider_timeout" if timed_out else "provider_network",
                )
            ) from exc
        self._check_finish(sent_any, finish_reason)

    @staticmethod
    def _check_finish(sent_any: bool, finish_reason: str | None) -> None:
        """Raise if a stream that ended normally did not give a complete reply."""
        if not sent_any:
            raise OpenRouterProviderError(
                "OpenRouter returned an empty reply. Try again.",
                code="provider_empty_stream",
            )
        if finish_reason == "length":
            raise OpenRouterProviderError(
                "The reply was cut off at the output token limit. "
                "Raise the campaign's max output tokens, or try again.",
                code="provider_truncated",
            )
        if finish_reason == "error":
            raise OpenRouterProviderError(
                "OpenRouter reported an error during the stream. Try again.",
                code="provider_stream_error",
            )

    @staticmethod
    def _status_error(status_code: int) -> OpenRouterProviderError:
        """The error for an HTTP error status: a stable code and what the player should do."""
        if status_code in _STATUS_ERRORS:
            code, message = _STATUS_ERRORS[status_code]
        elif status_code >= 500:
            code, message = _SERVER_ERROR
        else:
            code = "provider_rejected"
            message = (
                f"OpenRouter refused the request (HTTP {status_code}). "
                "Check the campaign's model settings."
            )
        return OpenRouterProviderError(message, code=code, http_status=status_code)

    @staticmethod
    def _retryable_status(status_code: int) -> bool:
        return status_code == 429 or 500 <= status_code <= 599

    @staticmethod
    async def _backoff(attempt: int) -> None:
        await asyncio.sleep(0.05 * (2**attempt))

    @staticmethod
    def _parse_sse_line(line: str) -> tuple[str | None, str | None] | None:
        """Return (content, finish_reason) for a data line, or None to skip it."""
        if not line.startswith("data:"):
            return None
        payload = line[5:].strip()
        if payload == "[DONE]":
            return None
        try:
            data: dict[str, Any] = json.loads(payload)
            if "error" in data:
                # Upstream error text is not echoed: it can quote the request.
                raise OpenRouterProviderError(
                    "OpenRouter reported an error during the stream. Try again.",
                    code="provider_stream_error",
                )
            choices = data.get("choices", [])
            if not choices:
                return None
            choice = choices[0]
            delta = choice.get("delta") or {}
            content = delta.get("content")
            reason = choice.get("finish_reason")
            return (
                content if isinstance(content, str) else None,
                reason if isinstance(reason, str) else None,
            )
        except (json.JSONDecodeError, AttributeError, IndexError, TypeError) as exc:
            raise OpenRouterProviderError(
                "OpenRouter returned invalid stream data. Try again.", code="provider_malformed_stream"
            ) from exc
