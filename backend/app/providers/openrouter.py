import asyncio
import json
import logging
import time
from collections.abc import AsyncIterator
from typing import Any

import httpx

from app.config import Settings
from app.observability import log_event
from app.providers.protocol import ProviderError, TurnPrompt

logger = logging.getLogger("azerpg.provider")


class OpenRouterProviderError(ProviderError):
    """Raised when OpenRouter cannot produce a complete response."""


class OpenRouterLLMProvider:
    def __init__(
        self,
        api_key: str,
        *,
        base_url: str = "https://openrouter.ai/api/v1",
        model: str = "openai/gpt-4o-mini",
        temperature: float = 0.7,
        max_output_tokens: int = 2048,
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
        attempt = 0
        http_status: int | None = None
        chunk_count = 0
        outcome = "cancelled"
        error_code: str | None = None
        owns_client = self._client is None
        client = self._client or httpx.AsyncClient(timeout=self.timeout)
        # Once text has been yielded the caller has shown it to the player, so
        # a retry would repeat it: only failures before the first chunk retry.
        sent_any = False
        try:
            for attempt in range(self.retries + 1):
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
                        http_status = response.status_code
                        if response.status_code >= 400:
                            await response.aread()
                            if self._retryable_status(response.status_code) and attempt < self.retries:
                                await self._backoff(attempt)
                                continue
                            raise OpenRouterProviderError(
                                self._status_message(response.status_code),
                                code=self._status_code(response.status_code),
                                http_status=response.status_code,
                            )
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
                                chunk_count += 1
                                yield content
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
                        outcome = "ok"
                        return
                except (httpx.TimeoutException, httpx.NetworkError, httpx.RemoteProtocolError) as exc:
                    if sent_any:
                        raise OpenRouterProviderError(
                            "The connection to OpenRouter was lost mid-reply. Try again.",
                            code="provider_disconnected",
                        ) from exc
                    if attempt >= self.retries:
                        timed_out = isinstance(exc, httpx.TimeoutException)
                        raise OpenRouterProviderError(
                            "OpenRouter did not respond in time. Try again shortly."
                            if timed_out
                            else "Could not reach OpenRouter. Check the server's connection "
                            "and try again.",
                            code="provider_timeout" if timed_out else "provider_network",
                        ) from exc
                    await self._backoff(attempt)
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
                http_status=http_status,
                retry_count=attempt,
                chunks=chunk_count,
                duration_ms=round((time.perf_counter() - started) * 1000, 1),
            )

    @staticmethod
    def _status_message(status_code: int) -> str:
        """What the player sees for an HTTP error status: what happened and what to do.

        Fixed text only: OpenRouter's response body can quote the key or prompt.
        """
        if status_code in {401, 403}:
            return "OpenRouter rejected the key. Check it in OpenRouter settings."
        if status_code == 402:
            return "Your OpenRouter account is out of credit. Add credit and try again."
        if status_code == 408:
            return "OpenRouter did not respond in time. Try again shortly."
        if status_code == 429:
            return "OpenRouter is limiting requests. Wait a moment and try again."
        if status_code >= 500:
            return "OpenRouter is unavailable. Try again shortly."
        return f"OpenRouter refused the request (HTTP {status_code}). Check the campaign's model settings."

    @staticmethod
    def _status_code(status_code: int) -> str:
        """The stable error code for an HTTP error status."""
        if status_code in {401, 403}:
            return "provider_auth"
        if status_code == 402:
            return "provider_payment_required"
        if status_code == 408:
            return "provider_timeout"
        if status_code == 429:
            return "provider_rate_limited"
        if status_code >= 500:
            return "provider_unavailable"
        return "provider_rejected"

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
