.PHONY: install install-dev run fmt clean help check-python check-env validate test-connection setup-env

# Configuration
VENV ?= .venv
PY ?= $(VENV)/bin/python
PIP ?= $(VENV)/bin/pip
PYTHON_MIN_VERSION := 3.12
PORT ?= 3978

# Colors for output
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

# Default target
.DEFAULT_GOAL := help

# ============================================================================
# HELP
# ============================================================================

help: ## Show this help message
	@echo "MyAgent - Microsoft Teams AI Agent"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "Quick Start:"
	@echo "  1. make install      - Install all dependencies"
	@echo "  2. make setup-env    - Create environment file from template"
	@echo "  3. Edit env/.env.local with your settings"
	@echo "  4. make run          - Start the bot locally"
	@echo ""

# ============================================================================
# INSTALLATION
# ============================================================================

check-python: ## Check Python version
	@echo "Checking Python version..."
	@python3 --version | grep -qE "Python 3\.(1[2-9]|[2-9][0-9])" || \
		(echo "$(RED)Error: Python >= $(PYTHON_MIN_VERSION) required$(NC)" && exit 1)
	@echo "$(GREEN)Python version OK$(NC)"

install: check-python ## Create venv and install all dependencies
	@echo "$(GREEN)Creating virtual environment...$(NC)"
	@python3 -m venv $(VENV)
	@echo "$(GREEN)Upgrading pip...$(NC)"
	@$(PIP) install --upgrade pip
	@echo "$(GREEN)Installing dependencies...$(NC)"
	@$(PIP) install -r src/requirements.txt
	@echo ""
	@echo "$(GREEN)============================================$(NC)"
	@echo "$(GREEN)Installation complete!$(NC)"
	@echo "$(GREEN)============================================$(NC)"
	@echo ""
	@echo "Next steps:"
	@echo "  1. Run 'make setup-env' to create environment file"
	@echo "  2. Edit env/.env.local with your LLM provider settings"
	@echo "  3. Run 'make run' to start the bot"
	@echo ""

install-dev: install ## Install with development dependencies
	@$(PIP) install black pytest pytest-asyncio httpx
	@echo "$(GREEN)Development dependencies installed$(NC)"

# ============================================================================
# ENVIRONMENT SETUP
# ============================================================================

setup-env: ## Create local environment file from template
	@if [ ! -f env/.env.local ]; then \
		echo "$(GREEN)Creating env/.env.local from template...$(NC)"; \
		cp env/.env.dev env/.env.local; \
		echo "$(GREEN)Created env/.env.local$(NC)"; \
		echo "$(YELLOW)Please edit env/.env.local with your settings$(NC)"; \
	else \
		echo "$(YELLOW)env/.env.local already exists, skipping...$(NC)"; \
	fi

check-env: ## Validate environment configuration
	@echo "Checking environment configuration..."
	@if [ -f env/.env.local ]; then \
		. env/.env.local 2>/dev/null; \
		echo "LLM_PROVIDER: $${LLM_PROVIDER:-not set}"; \
		case "$${LLM_PROVIDER}" in \
			openai) \
				if [ -z "$${OPENAI_API_KEY}" ]; then \
					echo "$(RED)Error: OPENAI_API_KEY not set$(NC)"; \
					exit 1; \
				fi; \
				echo "$(GREEN)OpenAI configuration OK$(NC)"; \
				;; \
			ollabridge) \
				if [ -z "$${OLLBRIDGE_API_KEY}" ]; then \
					echo "$(RED)Error: OLLBRIDGE_API_KEY not set$(NC)"; \
					exit 1; \
				fi; \
				echo "OLLBRIDGE_BASE_URL: $${OLLBRIDGE_BASE_URL}"; \
				echo "OLLBRIDGE_MODEL: $${OLLBRIDGE_MODEL}"; \
				echo "$(GREEN)OllaBridge configuration OK$(NC)"; \
				;; \
			matrixllm) \
				if [ -z "$${MATRIXLLM_API_KEY}" ]; then \
					echo "$(RED)Error: MATRIXLLM_API_KEY not set$(NC)"; \
					exit 1; \
				fi; \
				echo "MATRIXLLM_BASE_URL: $${MATRIXLLM_BASE_URL}"; \
				echo "MATRIXLLM_MODEL: $${MATRIXLLM_MODEL}"; \
				if echo "$${MATRIXLLM_MODEL}" | grep -q "^ibm/"; then \
					echo "Provider: IBM watsonx.ai"; \
					if [ -z "$${WATSONX_API_KEY}" ]; then \
						echo "$(YELLOW)Warning: WATSONX_API_KEY not set (configure in MatrixLLM)$(NC)"; \
					fi; \
				fi; \
				echo "$(GREEN)MatrixLLM configuration OK$(NC)"; \
				;; \
			openai_compat) \
				if [ -z "$${OPENAI_COMPAT_API_KEY}" ] || [ -z "$${OPENAI_COMPAT_BASE_URL}" ]; then \
					echo "$(RED)Error: OPENAI_COMPAT_API_KEY and OPENAI_COMPAT_BASE_URL required$(NC)"; \
					exit 1; \
				fi; \
				echo "$(GREEN)OpenAI-compatible configuration OK$(NC)"; \
				;; \
			*) \
				echo "$(YELLOW)Warning: Unknown LLM_PROVIDER '$${LLM_PROVIDER}', defaulting to openai$(NC)"; \
				;; \
		esac; \
	else \
		echo "$(YELLOW)env/.env.local not found, using env/.env.dev$(NC)"; \
	fi
	@echo "$(GREEN)Environment check complete$(NC)"

# ============================================================================
# RUNNING
# ============================================================================

run: ## Run the bot locally
	@if [ -f env/.env.local ]; then \
		echo "$(GREEN)Loading env/.env.local...$(NC)"; \
		set -a && . env/.env.local && set +a && $(PY) src/app.py; \
	else \
		echo "$(YELLOW)env/.env.local not found, using defaults...$(NC)"; \
		$(PY) src/app.py; \
	fi

run-debug: ## Run with debug output
	@if [ -f env/.env.local ]; then \
		set -a && . env/.env.local && set +a && \
		PYTHONUNBUFFERED=1 $(PY) -u src/app.py; \
	else \
		PYTHONUNBUFFERED=1 $(PY) -u src/app.py; \
	fi

# ============================================================================
# TESTING & VALIDATION
# ============================================================================

test-connection: ## Test connection to LLM provider
	@echo "Testing LLM provider connection..."
	@if [ -f env/.env.local ]; then \
		. env/.env.local 2>/dev/null; \
	fi; \
	case "$${LLM_PROVIDER:-openai}" in \
		ollabridge) \
			echo "Testing OllaBridge at $${OLLBRIDGE_BASE_URL:-http://localhost:11435/v1}..."; \
			curl -s -X POST "$${OLLBRIDGE_BASE_URL:-http://localhost:11435/v1}/chat/completions" \
				-H "Authorization: Bearer $${OLLBRIDGE_API_KEY}" \
				-H "Content-Type: application/json" \
				-d '{"model":"'"$${OLLBRIDGE_MODEL:-llama3.1}"'","messages":[{"role":"user","content":"Hello"}],"max_tokens":10}' \
				| head -c 200 && echo ""; \
			;; \
		matrixllm) \
			echo "Testing MatrixLLM at $${MATRIXLLM_BASE_URL:-http://localhost:11435/v1}..."; \
			echo "Model: $${MATRIXLLM_MODEL:-llama3.1}"; \
			curl -s -X POST "$${MATRIXLLM_BASE_URL:-http://localhost:11435/v1}/chat/completions" \
				-H "Authorization: Bearer $${MATRIXLLM_API_KEY}" \
				-H "Content-Type: application/json" \
				-d '{"model":"'"$${MATRIXLLM_MODEL:-llama3.1}"'","messages":[{"role":"user","content":"Hello"}],"max_tokens":10}' \
				| head -c 200 && echo ""; \
			;; \
		openai_compat) \
			echo "Testing OpenAI-compatible endpoint at $${OPENAI_COMPAT_BASE_URL}..."; \
			curl -s -X POST "$${OPENAI_COMPAT_BASE_URL}/chat/completions" \
				-H "Authorization: Bearer $${OPENAI_COMPAT_API_KEY}" \
				-H "Content-Type: application/json" \
				-d '{"model":"'"$${OPENAI_COMPAT_MODEL}"'","messages":[{"role":"user","content":"Hello"}],"max_tokens":10}' \
				| head -c 200 && echo ""; \
			;; \
		*) \
			echo "Connection test not implemented for provider: $${LLM_PROVIDER:-openai}"; \
			;; \
	esac

validate: check-python check-env ## Run all validation checks
	@echo "$(GREEN)All validation checks passed$(NC)"

# ============================================================================
# DEVELOPMENT
# ============================================================================

fmt: ## Format code with Black
	@$(PY) -m black src || echo "$(YELLOW)Black not installed, run 'make install-dev'$(NC)"

lint: ## Lint code (requires install-dev)
	@$(PY) -m flake8 src || echo "$(YELLOW)Flake8 not installed$(NC)"

# ============================================================================
# CLEANUP
# ============================================================================

clean: ## Remove virtual environment and cache files
	@echo "Cleaning up..."
	@rm -rf $(VENV)
	@rm -rf __pycache__ src/__pycache__
	@rm -rf .pytest_cache
	@rm -rf *.egg-info
	@find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name "*.pyc" -delete 2>/dev/null || true
	@echo "$(GREEN)Cleanup complete$(NC)"

clean-all: clean ## Remove all generated files including env
	@rm -rf appPackage/build
	@rm -f env/.env.local
	@echo "$(GREEN)Full cleanup complete$(NC)"

# ============================================================================
# PRODUCTION
# ============================================================================

build-package: ## Build Teams app package
	@echo "Building Teams app package..."
	@mkdir -p appPackage/build
	@cd appPackage && zip -r build/appPackage.zip manifest.json color.png outline.png
	@echo "$(GREEN)Package built: appPackage/build/appPackage.zip$(NC)"

info: ## Show project information
	@echo "MyAgent - Microsoft Teams AI Agent"
	@echo "=================================="
	@echo "Python: $(shell python3 --version 2>/dev/null || echo 'Not found')"
	@echo "Venv: $(VENV)"
	@echo "Port: $(PORT)"
	@echo ""
	@if [ -f env/.env.local ]; then \
		. env/.env.local 2>/dev/null; \
		echo "LLM Provider: $${LLM_PROVIDER:-openai}"; \
		case "$${LLM_PROVIDER}" in \
			ollabridge) echo "OllaBridge URL: $${OLLBRIDGE_BASE_URL}"; echo "Model: $${OLLBRIDGE_MODEL}";; \
			matrixllm) \
				echo "MatrixLLM URL: $${MATRIXLLM_BASE_URL}"; \
				echo "Model: $${MATRIXLLM_MODEL}"; \
				if echo "$${MATRIXLLM_MODEL}" | grep -q "^ibm/"; then echo "Backend: IBM watsonx.ai"; fi; \
				if echo "$${MATRIXLLM_MODEL}" | grep -q "^openai/"; then echo "Backend: OpenAI"; fi; \
				if echo "$${MATRIXLLM_MODEL}" | grep -q "^anthropic/"; then echo "Backend: Anthropic"; fi; \
				if echo "$${MATRIXLLM_MODEL}" | grep -q "^google/"; then echo "Backend: Google Gemini"; fi;; \
			openai_compat) echo "Compat URL: $${OPENAI_COMPAT_BASE_URL}"; echo "Model: $${OPENAI_COMPAT_MODEL}";; \
			*) echo "OpenAI Model: $${OPENAI_MODEL_NAME:-gpt-3.5-turbo}";; \
		esac; \
	else \
		echo "Environment: Not configured (run 'make setup-env')"; \
	fi
