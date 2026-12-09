import asyncio
import json
from collections.abc import AsyncIterator
from typing import Any

import httpx

from app.providers.protocol import ProviderError, TurnPrompt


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
        """Stream assistant text from OpenRouter's chat-completions endpoint."""
        body = self.request_body(prompt)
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
                        if response.status_code >= 400:
                            await response.aread()
                            if self._retryable_status(response.status_code) and attempt < self.retries:
                                await self._backoff(attempt)
                                continue
                            raise OpenRouterProviderError(
                                f"OpenRouter returned HTTP {response.status_code}"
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
                                yield content
                        if not sent_any:
                            raise OpenRouterProviderError("OpenRouter returned an empty stream")
                        if finish_reason == "length":
                            raise OpenRouterProviderError(
                                "The reply was cut off at the output token limit"
                            )
                        if finish_reason == "error":
                            raise OpenRouterProviderError(
                                "OpenRouter reported an error during the stream"
                            )
                        return
                except (httpx.TimeoutException, httpx.NetworkError, httpx.RemoteProtocolError) as exc:
                    if sent_any:
                        raise OpenRouterProviderError(
                            "The connection to OpenRouter was lost mid-reply"
                        ) from exc
                    if attempt >= self.retries:
                        raise OpenRouterProviderError(
                            "OpenRouter request failed after retries"
                        ) from exc
                    await self._backoff(attempt)
        finally:
            if owns_client:
                await client.aclose()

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
                raise OpenRouterProviderError("OpenRouter reported an error during the stream")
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
            raise OpenRouterProviderError("OpenRouter returned invalid stream data") from exc
