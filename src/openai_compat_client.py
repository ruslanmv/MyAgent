from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Dict, List, Optional, Callable

import asyncio

import httpx
from tenacity import retry, stop_after_attempt, wait_exponential_jitter, retry_if_exception_type


ChunkCallback = Optional[Callable[[str], Any]]


@dataclass
class OpenAICompatChatClient:
    """Minimal OpenAI-compatible chat client.

    Assumes OpenAI-compatible provider exposes:
      POST {base_url}/chat/completions  (OpenAI compatible)
    """

    base_url: str  # e.g. http://localhost:11435/v1
    api_key: str
    timeout_seconds: float = 60.0
    max_retries: int = 2

    def _headers(self) -> Dict[str, str]:
        # OpenAI-compatible provider commonly supports Bearer and/or X-API-Key; we send both defensively.
        return {
            "Authorization": f"Bearer {self.api_key}",
            "X-API-Key": self.api_key,
            "Content-Type": "application/json",
        }

    def _endpoint(self) -> str:
        return f"{self.base_url.rstrip('/')}/chat/completions"

    async def chat(
        self,
        *,
        model: str,
        messages: List[Dict[str, str]],
        temperature: Optional[float] = None,
        on_chunk: ChunkCallback = None,
        simulated_stream_chunk_chars: int = 120,
    ) -> str:
        """Send a chat completion request.

        If OpenAI-compatible provider doesn't stream, we simulate streaming by chunking the final text.
        """
        payload: Dict[str, Any] = {
            "model": model,
            "messages": messages,
        }
        if temperature is not None:
            payload["temperature"] = temperature

        # Tenacity supports async functions directly.
        @retry(
            reraise=True,
            stop=stop_after_attempt(max(1, self.max_retries + 1)),
            wait=wait_exponential_jitter(initial=0.5, max=6.0),
            retry=retry_if_exception_type((httpx.TimeoutException, httpx.TransportError)),
        )
        async def _do_call() -> str:
            async with httpx.AsyncClient(timeout=self.timeout_seconds) as client:
                resp = await client.post(self._endpoint(), headers=self._headers(), json=payload)
                resp.raise_for_status()
                data = resp.json()
                content = (
                    data.get("choices", [{}])[0]
                    .get("message", {})
                    .get("content", "")
                )
                if not isinstance(content, str):
                    content = str(content)
                return content

        text = await _do_call()

        if on_chunk:
            n = max(1, int(simulated_stream_chunk_chars))
            for i in range(0, len(text), n):
                on_chunk(text[i:i+n])
                await asyncio.sleep(0)

        return text
