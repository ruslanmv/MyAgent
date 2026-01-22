import asyncio
import os
from typing import Dict, List

from azure.identity import ManagedIdentityCredential
from microsoft.teams.ai import ChatPrompt, ListMemory
from microsoft.teams.ai.ai_model import AIModel
from microsoft.teams.apps import App, ActivityContext
from microsoft.teams.openai import OpenAICompletionsAIModel
from microsoft.teams.api import MessageActivity, MessageActivityInput, MessageSubmitActionInvokeActivity

from config import Config
from openai_compat_client import OpenAICompatChatClient

config = Config()

# Load instructions from file
def load_instructions() -> str:
    """Load instructions from instructions.txt file"""
    try:
        with open(os.path.join(os.path.dirname(__file__), "instructions.txt"), "r", encoding="utf-8") as f:
            return f.read().strip()
    except FileNotFoundError:
        return "You are a helpful assistant."

INSTRUCTIONS = load_instructions()

def create_token_factory():
    def get_token(scopes, tenant_id=None):
        credential = ManagedIdentityCredential(client_id=config.APP_ID)
        if isinstance(scopes, str):
            scopes_list = [scopes]
        else:
            scopes_list = scopes
        token = credential.get_token(*scopes_list)
        return token.token
    return get_token

app = App(
    token=create_token_factory() if config.APP_TYPE == "UserAssignedMsi" else None
)

# --- Provider selection ---
def create_model():
    if config.LLM_PROVIDER == "ollabridge":
        if not config.OLLBRIDGE_API_KEY:
            raise ValueError("OLLBRIDGE_API_KEY is required when LLM_PROVIDER=ollabridge")
        return None  # we call OllaBridge directly (OpenAI-compatible REST)
    # default openai
    if not config.OPENAI_API_KEY:
        raise ValueError("OPENAI_API_KEY is required when LLM_PROVIDER=openai")
    return OpenAICompletionsAIModel(
        key=config.OPENAI_API_KEY,
        model=config.OPENAI_MODEL_NAME
    )


def get_openai_compat_settings():
    """Resolve base_url/api_key/model for HTTP-based OpenAI-compatible providers."""
    if config.LLM_PROVIDER == "ollabridge":
        return config.OLLBRIDGE_BASE_URL, config.OLLBRIDGE_API_KEY, config.OLLBRIDGE_MODEL
    if config.LLM_PROVIDER == "matrixllm":
        return config.MATRIXLLM_BASE_URL, config.MATRIXLLM_API_KEY, config.MATRIXLLM_MODEL
    # generic
    return config.OPENAI_COMPAT_BASE_URL, config.OPENAI_COMPAT_API_KEY, config.OPENAI_COMPAT_MODEL

model = create_model()

# In-memory stores (for production scale-out, move this to a shared store like Redis/Cosmos)
conversation_store_openai: Dict[str, ListMemory] = {}
conversation_store_compat: Dict[str, List[dict]] = {}


def get_or_create_conversation_memory(conversation_id: str) -> ListMemory:
    """Get or create conversation memory for a specific conversation (OpenAI/Teams model path)."""
    if conversation_id not in conversation_store_openai:
        conversation_store_openai[conversation_id] = ListMemory()
    return conversation_store_openai[conversation_id]


def get_or_create_ollabridge_history(conversation_id: str) -> List[dict]:
    """Get or create conversation history for OllaBridge path."""
    if conversation_id not in conversation_store_compat:
        conversation_store_compat[conversation_id] = []
    return conversation_store_compat[conversation_id]


async def handle_stateful_conversation_openai(model: AIModel, ctx: ActivityContext[MessageActivity]) -> None:
    """Stateful conversation using Teams ChatPrompt + OpenAICompletionsAIModel."""
    memory = get_or_create_conversation_memory(ctx.activity.conversation.id)
    existing_messages = await memory.get_all()
    print(f"Existing messages before sending to prompt: {len(existing_messages)} messages")

    chat_prompt = ChatPrompt(model)

    chat_result = await chat_prompt.send(
        input=ctx.activity.text,
        memory=memory,
        instructions=INSTRUCTIONS,
        on_chunk=lambda chunk: ctx.stream.emit(chunk),
    )

    if ctx.activity.conversation.is_group:
        await ctx.send(MessageActivityInput(text=chat_result.response.content).add_ai_generated().add_feedback())
    else:
        ctx.stream.emit(MessageActivityInput().add_ai_generated().add_feedback())


async def handle_stateful_conversation_ollabridge(ctx: ActivityContext[MessageActivity]) -> None:
    """Stateful conversation using OllaBridge (OpenAI-compatible gateway for Ollama).

    We call OllaBridge directly via HTTP so we can set a custom base URL reliably.
    """
    history = get_or_create_ollabridge_history(ctx.activity.conversation.id)

    # Build OpenAI-style messages: system + history + user
    messages: List[dict] = [{"role": "system", "content": INSTRUCTIONS}]
    messages.extend(history)
    messages.append({"role": "user", "content": ctx.activity.text or ""})

    base_url, api_key, model_name = get_openai_compat_settings()
    if not base_url or not api_key or not model_name:
        raise ValueError(f"HTTP provider not configured for LLM_PROVIDER={config.LLM_PROVIDER}. Set the appropriate *_BASE_URL, *_API_KEY, and *_MODEL env vars.")


    client = OpenAICompatChatClient(
        base_url=base_url,
        api_key=api_key,
        timeout_seconds=config.LLM_TIMEOUT_SECONDS,
        max_retries=config.LLM_MAX_RETRIES,
    )

    # Stream chunks to Teams (simulated if OllaBridge does not support true streaming)
    chunks: List[str] = []
    def _on_chunk(text: str):
        chunks.append(text)
        ctx.stream.emit(text)

    assistant_text = await client.chat(
        model=model_name,
        messages=messages,
        on_chunk=_on_chunk,
        simulated_stream_chunk_chars=config.LLM_STREAM_SIMULATED_CHUNK_CHARS,
    )

    # Persist to local history
    history.append({"role": "user", "content": ctx.activity.text or ""})
    history.append({"role": "assistant", "content": assistant_text})

    # In group chat, send final response as message activity
    if ctx.activity.conversation.is_group:
        await ctx.send(MessageActivityInput(text=assistant_text).add_ai_generated().add_feedback())
    else:
        ctx.stream.emit(MessageActivityInput().add_ai_generated().add_feedback())


@app.on_message
async def handle_message(ctx: ActivityContext[MessageActivity]):
    """Handle messages.

    Routes to appropriate handler based on LLM_PROVIDER:
    - openai: Uses Teams SDK OpenAICompletionsAIModel
    - ollabridge, matrixllm, openai_compat: Uses HTTP-based OpenAI-compatible client
    """
    # HTTP-based providers that use OpenAI-compatible API
    http_providers = ("ollabridge", "matrixllm", "openai_compat")

    if config.LLM_PROVIDER in http_providers:
        await handle_stateful_conversation_ollabridge(ctx)
    else:
        await handle_stateful_conversation_openai(model, ctx)


@app.on_message_submit_feedback
async def handle_message_feedback(ctx: ActivityContext[MessageSubmitActionInvokeActivity]):
    """Handle feedback submission events"""
    activity = ctx.activity
    print(f"your feedback is {activity.value.action_value}")


if __name__ == "__main__":
    asyncio.run(app.start())
