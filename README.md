# Overview of the Basic AI Chatbot template

This app template is built on top of [Microsoft Teams SDK](https://aka.ms/teams-ai-library-v2).
This template showcases an agent app that responds to user questions like an AI assistant. This enables your users to talk with the AI assistant in Teams to find information.

## Get started with the template

> **Prerequisites**
>
> To run the template in your local dev machine, you will need:
>
> - [Python](https://www.python.org/) >=3.12,<3.14.
> - [Python extension](https://code.visualstudio.com/docs/languages/python), version v2024.0.1 or higher.
> - [Microsoft 365 Agents Toolkit Visual Studio Code Extension](https://aka.ms/teams-toolkit) latest version or [Microsoft 365 Agents Toolkit CLI](https://aka.ms/teams-toolkit-cli).
> - An account with [OpenAI](https://platform.openai.com/).
> - A [Microsoft 365 account for development](https://docs.microsoft.com/microsoftteams/platform/toolkit/accounts).

### Configurations
1. Open the command box and enter `Python: Create Environment` to create and activate your desired virtual environment. Remember to select `src/requirements.txt` as dependencies to install when creating the virtual environment.
1. In file *env/.env.local.user*, fill in your OpenAI key `SECRET_OPENAI_API_KEY`. 
1. In this template, default model name is `gpt-3.5-turbo`. If you want to use a different model from OpenAI, fill in your model name in [src/config.py](./src/config.py).

### Conversation with agent
1. Select the Microsoft 365 Agents Toolkit icon on the left in the VS Code toolbar.
1. In the Account section, sign in with your [Microsoft 365 account](https://docs.microsoft.com/microsoftteams/platform/toolkit/accounts) if you haven't already.
1. Press F5 to start debugging which launches your app in Teams using a web browser. Select `Debug in Teams (Edge)` or `Debug in Teams (Chrome)`.
1. When Teams launches in the browser, select the Add button in the dialog to install your app to Teams.
1. You will receive a welcome message from the agent, or send any message to get a response.

**Congratulations**! You are running an application that can now interact with users in Teams:

> For local debugging using Microsoft 365 Agents Toolkit CLI, you need to do some extra steps described in [Set up your Microsoft 365 Agents Toolkit CLI for local debugging](https://aka.ms/teamsfx-cli-debugging).

![ai chat agent](https://user-images.githubusercontent.com/7642967/258726187-8306610b-579e-4301-872b-1b5e85141eff.png)

## What's included in the template

| Folder       | Contents                                            |
| - | - |
| `.vscode`    | VSCode files for debugging                          |
| `appPackage` | Templates for the application manifest        |
| `env`        | Environment files                                   |
| `infra`      | Templates for provisioning Azure resources          |
| `src`        | The source code for the application                 |

The following files can be customized and demonstrate an example implementation to get you started.

| File                                 | Contents                                           |
| - | - |
|`src/app.py`| Handles business logics for the Basic AI Chatbot.|
|`src/config.py`| Defines the environment variables.|
|`src/instructions.txt`| Defines the prompt.|

The following are Microsoft 365 Agents Toolkit specific project files. You can [visit a complete guide on Github](https://github.com/OfficeDev/TeamsFx/wiki/Teams-Toolkit-Visual-Studio-Code-v5-Guide#overview) to understand how Microsoft 365 Agents Toolkit works.

| File                                 | Contents                                           |
| - | - |
|`m365agents.yml`|This is the main Microsoft 365 Agents Toolkit project file. The project file defines two primary things:  Properties and configuration Stage definitions. |
|`m365agents.local.yml`|This overrides `m365agents.yml` with actions that enable local execution and debugging.|
|`m365agents.playground.yml`|This overrides `m365agents.yml` with actions that enable local execution and debugging in Microsoft 365 Agents Playground.|

## Extend the template

To extend the Basic AI Chatbot template with more AI capabilities, explore [Microsoft Teams SDK documentation](https://aka.ms/m365-agents-toolkit/teams-agent-extend-ai-python).

## Additional information and references

- [Microsoft 365 Agents Toolkit Documentations](https://docs.microsoft.com/microsoftteams/platform/toolkit/teams-toolkit-fundamentals)
- [Microsoft 365 Agents Toolkit CLI](https://aka.ms/teamsfx-toolkit-cli)
- [Microsoft 365 Agents Toolkit Samples](https://github.com/OfficeDev/TeamsFx-Samples)

## Known issue
- If you use `Debug in Microsoft 365 Agents Playground` to local debug, you might get an error `InternalServiceError: connect ECONNREFUSED 127.0.0.1:3978` in Microsoft 365 Agents Playground console log or error message `Error: Cannot connect to your app,
please make sure your app is running or restart your app` in log panel of Microsoft 365 Agents Playground web page. You can wait for Python launch console ready and then refresh the front end web page.
- When you use `Launch Remote in Teams` to remote debug after deployment, you might loose interaction with your agent. This is because the remote service needs to restart. Please wait for several minutes to retry it.

## New: Run with OllaBridge (Ollama) instead of OpenAI

This template now supports running the Teams agent against **OllaBridge**, an **OpenAI-compatible gateway** for local/private Ollama models.

### What you need

- Your Teams bot (MyAgent) runs as usual (local debug or deployed).
- **OllaBridge must already be running and reachable** from MyAgent.
- OllaBridge must expose an OpenAI-compatible route:
  - `POST /v1/chat/completions`

### 1) Install dependencies

```bash
make install
```

### 2) Configure environment variables

Set these env vars (local dev: `env/.env.dev`, or your shell, or your CI/App Service settings):

```bash
# Select provider: openai | ollabridge
export LLM_PROVIDER=ollabridge

# OllaBridge (assumes it's running)
export OLLBRIDGE_BASE_URL=http://localhost:11435/v1
export OLLBRIDGE_MODEL=llama3.1
export OLLBRIDGE_API_KEY=YOUR_OLLBRIDGE_KEY
```

> If you want to use OpenAI instead:
> 
> ```bash
> export LLM_PROVIDER=openai
> export OPENAI_MODEL_NAME=gpt-3.5-turbo
> export OPENAI_API_KEY=YOUR_OPENAI_KEY
> ```

### 3) Start the bot locally

If you're using **Teams Toolkit**, use its **Debug** flow (recommended).  
Or run directly:

```bash
make run
```

### 4) How it works

- When `LLM_PROVIDER=openai`, MyAgent uses the Teams SDK `OpenAICompletionsAIModel` + `ChatPrompt`.
- When `LLM_PROVIDER=ollabridge`, MyAgent calls OllaBridge directly over HTTP using the OpenAI-compatible request/response schema, and preserves conversation state in memory.

Streaming note:
- If OllaBridge doesn't support true OpenAI streaming, MyAgent **simulates streaming** by chunking the final response and emitting chunks to Teams.

### 5) Production deployment notes

- In Azure, **do not use** `http://localhost:...` for OllaBridge unless it is deployed as a sidecar in the same environment.
- Prefer deploying OllaBridge as a separate service (Container Apps/AKS/VM) and set:
  - `OLLBRIDGE_BASE_URL=https://<your-ollabridge-host>/v1`
- If you scale MyAgent to multiple instances, move conversation state from in-memory to a shared store (Redis/Cosmos/SQL).

## Use other OpenAI-compatible gateways (MatrixLLM, OpenRouter, vLLM, etc.)

This project can talk to **any OpenAI-compatible** `/v1/chat/completions` endpoint via `LLM_PROVIDER=openai_compat`.

### A) MatrixLLM gateway

Assuming MatrixLLM is running and reachable (it exposes `/v1/chat/completions`):

1) Set environment variables:

```bash
export LLM_PROVIDER=matrixllm
export MATRIXLLM_BASE_URL=http://localhost:11436/v1
export MATRIXLLM_API_KEY=YOUR_MATRIXLLM_KEY
export MATRIXLLM_MODEL=openai/gpt-4o-mini
```

2) Start the bot (Teams Toolkit debug or `make run`).

### B) Generic OpenAI-compatible endpoint

1) Set environment variables:

```bash
export LLM_PROVIDER=openai_compat
export OPENAI_COMPAT_BASE_URL=https://your-gateway.example.com/v1
export OPENAI_COMPAT_API_KEY=YOUR_KEY
export OPENAI_COMPAT_MODEL=your-model-id
```

2) Start the bot.

Notes:
- If your gateway does not support true streaming, the bot will **simulate streaming** in Teams by chunking the final response.
- For production scale-out, move conversation memory from in-process maps to a shared store (Redis/Cosmos/SQL).

