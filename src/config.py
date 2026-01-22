import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    """Bot Configuration"""

    PORT = int(os.environ.get("PORT", "3978"))
    APP_ID = os.environ.get("CLIENT_ID", "")
    APP_PASSWORD = os.environ.get("CLIENT_SECRET", "")
    APP_TYPE = os.environ.get("BOT_TYPE", "")
    APP_TENANTID = os.environ.get("TENANT_ID", "")

    # LLM selection
    # Supported:
    #   - "openai" (default): uses microsoft.teams.openai OpenAICompletionsAIModel
    #   - "ollabridge": calls an OpenAI-compatible gateway (OllaBridge) over HTTP
    #   - "matrixllm": calls a MatrixLLM gateway over HTTP (OpenAI-compatible surface)
    #   - "openai_compat": calls any OpenAI-compatible endpoint over HTTP (generic)
    LLM_PROVIDER = os.environ.get("LLM_PROVIDER", "openai").strip().lower()

    # OpenAI settings (required only if LLM_PROVIDER=openai)
    OPENAI_API_KEY = os.environ.get("OPENAI_API_KEY", "")
    OPENAI_MODEL_NAME = os.environ.get("OPENAI_MODEL_NAME", "gpt-3.5-turbo")

    # OllaBridge settings (required only if LLM_PROVIDER=ollabridge)
    OLLBRIDGE_BASE_URL = os.environ.get("OLLBRIDGE_BASE_URL", "http://localhost:11435/v1").rstrip("/")
    OLLBRIDGE_API_KEY = os.environ.get("OLLBRIDGE_API_KEY", "")
    OLLBRIDGE_MODEL = os.environ.get("OLLBRIDGE_MODEL", "llama3.1")

    # MatrixLLM gateway settings (required only if LLM_PROVIDER=matrixllm)
    # MatrixLLM exposes OpenAI-compatible endpoints under /v1 (e.g., /v1/chat/completions)
    MATRIXLLM_BASE_URL = os.environ.get("MATRIXLLM_BASE_URL", "http://localhost:11436/v1").rstrip("/")
    MATRIXLLM_API_KEY = os.environ.get("MATRIXLLM_API_KEY", "")
    MATRIXLLM_MODEL = os.environ.get("MATRIXLLM_MODEL", "openai/gpt-4o-mini")

    # Generic OpenAI-compatible endpoint settings (required only if LLM_PROVIDER=openai_compat)
    OPENAI_COMPAT_BASE_URL = os.environ.get("OPENAI_COMPAT_BASE_URL", "").rstrip("/")
    OPENAI_COMPAT_API_KEY = os.environ.get("OPENAI_COMPAT_API_KEY", "")
    OPENAI_COMPAT_MODEL = os.environ.get("OPENAI_COMPAT_MODEL", "")

    # Network behavior for HTTP-based providers (ollabridge/matrixllm/openai_compat)
    LLM_TIMEOUT_SECONDS = float(os.environ.get("LLM_TIMEOUT_SECONDS", "60"))
    LLM_MAX_RETRIES = int(os.environ.get("LLM_MAX_RETRIES", "2"))
    # If the upstream does not support true streaming, we'll simulate it by chunking the final response.
    LLM_STREAM_SIMULATED_CHUNK_CHARS = int(os.environ.get("LLM_STREAM_SIMULATED_CHUNK_CHARS", "120"))
