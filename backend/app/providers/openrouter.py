import asyncio
import json
from collections.abc import AsyncIterator
from typing import Any

import httpx


class OpenRouterProviderError(RuntimeError):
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
        if max_output_tokens < 128:
            raise ValueError("max_output_tokens must be at least 128")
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

    async def stream(self, prompt: str) -> AsyncIterator[str]:
        """Stream assistant text from OpenRouter's chat-completions endpoint."""
        owns_client = self._client is None
        client = self._client or httpx.AsyncClient(timeout=self.timeout)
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
                        json={
                            "model": self.model,
                            "temperature": self.temperature,
                            "max_tokens": self.max_output_tokens,
                            "stream": True,
                            "messages": [{"role": "user", "content": prompt}],
                        },
                    ) as response:
                        if response.status_code >= 400:
                            await response.aread()
                            if self._retryable_status(response.status_code) and attempt < self.retries:
                                await self._backoff(attempt)
                                continue
                            raise OpenRouterProviderError(
                                f"OpenRouter returned HTTP {response.status_code}"
                            )
                        received_content = False
                        async for line in response.aiter_lines():
                            chunk = self._parse_sse_line(line)
                            if chunk is not None:
                                received_content = True
                                yield chunk
                        if not received_content:
                            raise OpenRouterProviderError("OpenRouter returned an empty stream")
                        return
                except (httpx.TimeoutException, httpx.NetworkError) as exc:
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
    def _parse_sse_line(line: str) -> str | None:
        if not line.startswith("data:"):
            return None
        payload = line[5:].strip()
        if payload == "[DONE]":
            return None
        try:
            data: dict[str, Any] = json.loads(payload)
            choices = data.get("choices", [])
            if not choices:
                return None
            delta = choices[0].get("delta", {})
            content = delta.get("content")
            return content if isinstance(content, str) else None
        except (json.JSONDecodeError, AttributeError, IndexError, TypeError) as exc:
            raise OpenRouterProviderError("OpenRouter returned invalid stream data") from exc
