# MyAgent - Microsoft Teams AI Agent

A production-ready Microsoft Teams AI chatbot that supports multiple LLM providers including [OllaBridge](https://github.com/ruslanmv/ollabridge), [MatrixLLM](https://github.com/agent-matrix/matrix-llm) (with watsonx.ai support), OpenAI, and any OpenAI-compatible API.

Built with the [Microsoft Teams SDK](https://aka.ms/teams-ai-library-v2) and [Microsoft 365 Agents Toolkit](https://aka.ms/teams-toolkit).

## Features

- **Multiple LLM Providers**: Switch between OpenAI, OllaBridge, MatrixLLM, or any OpenAI-compatible endpoint
- **IBM watsonx.ai Support**: Enterprise AI via MatrixLLM with IBM Granite models
- **Serverless Ready**: Deploy as a serverless agent with MatrixLLM
- **Conversation Memory**: Stateful conversations with context retention
- **Streaming Responses**: Real-time streaming to Teams (simulated for non-streaming providers)
- **Production Ready**: Azure deployment templates, managed identity support, retry logic with exponential backoff
- **Easy Setup**: Simple `make install` workflow

## Quick Start

### Prerequisites

- **Python** >= 3.12, < 3.14
- **Microsoft 365 Account** for Teams development ([setup guide](https://docs.microsoft.com/microsoftteams/platform/toolkit/accounts))
- **VS Code** with [Microsoft 365 Agents Toolkit](https://aka.ms/teams-toolkit) extension (recommended)
- **LLM Provider** (choose one):
  - [OllaBridge](https://github.com/ruslanmv/ollabridge) for local Ollama models
  - [MatrixLLM](https://github.com/agent-matrix/matrix-llm) for multi-provider routing (OpenAI, Anthropic, watsonx.ai, etc.)
  - [OpenAI API key](https://platform.openai.com/) for direct OpenAI access
  - Any OpenAI-compatible API endpoint

### Step 1: Install Dependencies

```bash
# Clone the repository
git clone https://github.com/ruslanmv/MyAgent.git
cd MyAgent

# Install all dependencies
make install
```

This creates a Python virtual environment and installs all required packages.

### Step 2: Configure Environment

```bash
# Create local environment file from template
make setup-env
```

This creates `env/.env.local` from the template. Edit it with your settings:

```bash
# Edit env/.env.local with your preferred editor
nano env/.env.local
```

### Step 3: Choose Your LLM Provider

#### Option A: OllaBridge (Local Ollama)

[OllaBridge](https://github.com/ruslanmv/ollabridge) provides an OpenAI-compatible gateway to local Ollama models.

```bash
# Install and start OllaBridge
pip install ollabridge
ollabridge start
```

Configure `env/.env.local`:

```bash
LLM_PROVIDER=ollabridge
OLLBRIDGE_BASE_URL=http://localhost:11435/v1
OLLBRIDGE_API_KEY=your_ollabridge_api_key
OLLBRIDGE_MODEL=llama3.1
```

#### Option B: MatrixLLM (Multi-Provider / Serverless)

[MatrixLLM](https://github.com/agent-matrix/matrix-llm) is a multi-provider LLM router supporting local Ollama, OpenAI, Anthropic, Google, and **IBM watsonx.ai**.

```bash
# Install and start MatrixLLM
pip install matrixllm
matrixllm start
```

Configure `env/.env.local`:

```bash
LLM_PROVIDER=matrixllm
MATRIXLLM_BASE_URL=http://localhost:11435/v1
MATRIXLLM_API_KEY=your_matrixllm_api_key
MATRIXLLM_MODEL=llama3.1
```

**Using watsonx.ai with MatrixLLM:**

```bash
LLM_PROVIDER=matrixllm
MATRIXLLM_BASE_URL=http://localhost:11435/v1
MATRIXLLM_API_KEY=your_matrixllm_api_key
MATRIXLLM_MODEL=ibm/granite-3-8b-instruct

# watsonx.ai credentials (configure in MatrixLLM)
WATSONX_API_KEY=your_watsonx_api_key
WATSONX_PROJECT_ID=your_project_id
WATSONX_URL=https://us-south.ml.cloud.ibm.com
```

#### Option C: OpenAI (Direct)

```bash
LLM_PROVIDER=openai
OPENAI_API_KEY=sk-your-openai-api-key
OPENAI_MODEL_NAME=gpt-4o
```

#### Option D: Other OpenAI-Compatible Providers

For vLLM, OpenRouter, LiteLLM, LocalAI, etc.:

```bash
LLM_PROVIDER=openai_compat
OPENAI_COMPAT_BASE_URL=https://your-provider.com/v1
OPENAI_COMPAT_API_KEY=your_api_key
OPENAI_COMPAT_MODEL=model-name
```

### Step 4: Run the Bot

#### Method 1: VS Code with Teams Toolkit (Recommended)

1. Open the project in VS Code
2. Sign in with your Microsoft 365 account in the Teams Toolkit sidebar
3. Press **F5** or select **Debug in Teams (Edge)** / **Debug in Teams (Chrome)**
4. Teams will open in your browser with the bot installed

#### Method 2: Command Line

```bash
make run
```

### Step 5: Chat with Your Agent

Once installed in Teams:

1. Open a chat with **MyAgent**
2. Send a message like "Hello, how can you help me?"
3. The agent will respond using your configured LLM provider

## Project Structure

```
MyAgent/
├── src/
│   ├── app.py                 # Main bot application
│   ├── config.py              # Configuration management
│   ├── openai_compat_client.py # HTTP client for OpenAI-compatible APIs
│   ├── instructions.txt       # System prompt for the AI
│   └── requirements.txt       # Python dependencies
├── appPackage/
│   ├── manifest.json          # Teams app manifest
│   └── *.png                  # App icons
├── env/
│   ├── .env.dev               # Development environment template
│   └── .env.production        # Production environment template
├── infra/
│   └── azure.bicep            # Azure infrastructure templates
├── .vscode/                   # VS Code debug configurations
├── Makefile                   # Build automation
└── m365agents.yml             # Teams Toolkit configuration
```

## Make Commands

| Command | Description |
|---------|-------------|
| `make install` | Install all dependencies |
| `make setup-env` | Create local environment file |
| `make run` | Run the bot locally |
| `make check-env` | Validate environment configuration |
| `make test-connection` | Test LLM provider connection |
| `make info` | Show project information |
| `make clean` | Remove virtual environment |
| `make help` | Show all available commands |

## MatrixLLM Integration

[MatrixLLM](https://github.com/agent-matrix/matrix-llm) is an OpenAI-compatible multi-provider LLM router that enables:

- **Unified API**: Single endpoint for multiple LLM providers
- **Provider Routing**: Route requests via model prefixes
- **Serverless Deployment**: Scale-to-zero capable
- **Enterprise AI**: IBM watsonx.ai integration

### Installing MatrixLLM

```bash
# Install from PyPI
pip install matrixllm

# Start the gateway
matrixllm start

# The API will be available at http://localhost:11435/v1
```

### Supported Providers via MatrixLLM

| Provider | Prefix | Example Model |
|----------|--------|---------------|
| Local Ollama | (none) | `llama3.1` |
| OpenAI | `openai/` | `openai/gpt-4o` |
| Anthropic | `anthropic/` | `anthropic/claude-3-5-sonnet` |
| Google Gemini | `google/` | `google/gemini-1.5-pro` |
| IBM watsonx.ai | `ibm/` | `ibm/granite-3-8b-instruct` |

### Architecture with MatrixLLM

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Teams     │────▶│   MyAgent   │────▶│  MatrixLLM  │
│   Client    │     │   (Bot)     │     │   Router    │
└─────────────┘     └─────────────┘     └─────────────┘
                                               │
                    ┌──────────────────────────┼──────────────────────────┐
                    │                          │                          │
                    ▼                          ▼                          ▼
             ┌─────────────┐           ┌─────────────┐           ┌─────────────┐
             │   Ollama    │           │   OpenAI    │           │ watsonx.ai  │
             │  (Local)    │           │   (Cloud)   │           │   (IBM)     │
             └─────────────┘           └─────────────┘           └─────────────┘
```

## IBM watsonx.ai Integration

Use IBM watsonx.ai for enterprise-grade AI with IBM Granite models.

### Setup watsonx.ai

1. **Create IBM Cloud Account**: [IBM Cloud](https://cloud.ibm.com/)

2. **Create watsonx.ai Project**: Navigate to watsonx.ai and create a new project

3. **Generate API Key**: Go to [IBM Cloud IAM](https://cloud.ibm.com/iam/apikeys) and create an API key

4. **Get Project ID**: Copy your project ID from the watsonx.ai console

5. **Configure MatrixLLM** with watsonx credentials:

```bash
# In your MatrixLLM .env file
WATSONX_API_KEY=your_api_key
WATSONX_PROJECT_ID=your_project_id
WATSONX_URL=https://us-south.ml.cloud.ibm.com
```

6. **Configure MyAgent**:

```bash
LLM_PROVIDER=matrixllm
MATRIXLLM_BASE_URL=http://localhost:11435/v1
MATRIXLLM_API_KEY=your_matrixllm_key
MATRIXLLM_MODEL=ibm/granite-3-8b-instruct
```

### Available IBM Granite Models

| Model | Description | Use Case |
|-------|-------------|----------|
| `ibm/granite-3-8b-instruct` | 8B parameter, fast | General purpose |
| `ibm/granite-3-2b-instruct` | 2B parameter, lightweight | Edge/mobile |
| `ibm/granite-13b-chat-v2` | 13B parameter, balanced | Complex tasks |
| `ibm/granite-20b-multilingual` | 20B, multilingual | International |

### watsonx.ai Regions

| Region | URL |
|--------|-----|
| Dallas (US) | `https://us-south.ml.cloud.ibm.com` |
| Frankfurt (EU) | `https://eu-de.ml.cloud.ibm.com` |
| London (UK) | `https://eu-gb.ml.cloud.ibm.com` |
| Tokyo (JP) | `https://jp-tok.ml.cloud.ibm.com` |

## OllaBridge Integration

[OllaBridge](https://github.com/ruslanmv/ollabridge) provides a simpler gateway for local Ollama models.

### Installing OllaBridge

```bash
pip install ollabridge
ollabridge start
```

### Supported Models

| Model | Description | Size |
|-------|-------------|------|
| `llama3.1` | Meta's Llama 3.1 | 8B |
| `llama3.1:70b` | Llama 3.1 70B | 70B |
| `mistral` | Mistral 7B | 7B |
| `codellama` | Code-specialized Llama | 7B |
| `phi3` | Microsoft Phi-3 | 3.8B |

## Production Deployment

### Azure Deployment

1. **Configure production environment:**

   ```bash
   cp env/.env.production env/.env.local
   # Edit with your production values
   ```

2. **Using Teams Toolkit:**

   - Open VS Code
   - Teams Toolkit sidebar → Provision → Deploy

3. **Using CLI:**

   ```bash
   az login
   teamsfx provision
   teamsfx deploy
   ```

### Serverless Agent with MatrixLLM

For a true serverless Teams agent:

1. **Deploy MatrixLLM to Azure Container Apps:**

   ```bash
   # Create Container App with scale-to-zero
   az containerapp create \
     --name matrixllm \
     --resource-group rg-myagent \
     --image ghcr.io/agent-matrix/matrixllm:latest \
     --min-replicas 0 \
     --max-replicas 10 \
     --target-port 11435
   ```

2. **Configure MyAgent:**

   ```bash
   MATRIXLLM_BASE_URL=https://matrixllm.azurecontainerapps.io/v1
   ```

3. **Deploy MyAgent to Azure App Service**

### Production Considerations

#### Scaling Conversation State

For multi-instance deployments, move conversation state from in-memory to shared storage:

- Azure Redis Cache
- Azure Cosmos DB
- Azure SQL Database

#### Secrets Management

Store API keys in:
- Azure Key Vault (recommended)
- App Service Configuration secrets

## Troubleshooting

### Common Issues

#### "MATRIXLLM_API_KEY is required"

Ensure you've set the API key in `env/.env.local`:

```bash
MATRIXLLM_API_KEY=your_key_here
```

#### Connection refused to MatrixLLM

1. Verify MatrixLLM is running: `curl http://localhost:11435/health`
2. Check the URL: `curl http://localhost:11435/v1/models`
3. Verify firewall isn't blocking port 11435

#### watsonx.ai authentication errors

1. Verify WATSONX_API_KEY is correct
2. Check WATSONX_PROJECT_ID matches your project
3. Ensure the region URL matches your watsonx.ai instance

#### Bot not responding in Teams

1. Check the terminal for error messages
2. Verify environment variables are loaded: `make info`
3. Test LLM connection: `make test-connection`

### Debug Mode

Run with full debug output:

```bash
make run-debug
```

## Customization

### Modify the System Prompt

Edit `src/instructions.txt`:

```
You are a helpful assistant specialized in [your domain].
Always respond in a friendly and professional manner.
```

### Add Custom Commands

Edit `appPackage/manifest.json` to add bot commands:

```json
"commands": [
  {
    "title": "Your Command",
    "description": "What this command does"
  }
]
```

## Additional Resources

- [Microsoft 365 Agents Toolkit Documentation](https://docs.microsoft.com/microsoftteams/platform/toolkit/teams-toolkit-fundamentals)
- [Teams AI Library Documentation](https://aka.ms/teams-ai-library-v2)
- [MatrixLLM GitHub](https://github.com/agent-matrix/matrix-llm)
- [OllaBridge GitHub](https://github.com/ruslanmv/ollabridge)
- [IBM watsonx.ai Documentation](https://cloud.ibm.com/docs/watsonx-ai)
- [Ollama Model Library](https://ollama.ai/library)

## License

This project is licensed under the MIT License.
