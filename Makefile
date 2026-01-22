.PHONY: install install-dev run fmt clean

VENV ?= .venv
PY ?= $(VENV)/bin/python
PIP ?= $(VENV)/bin/pip

# Create venv + install runtime deps
install:
	python3 -m venv $(VENV)
	$(PIP) install --upgrade pip
	$(PIP) install -r src/requirements.txt

# Convenience target to run the bot locally (Teams Toolkit will usually run this for you)
run:
	$(PY) src/app.py

# Optional formatting (only runs if black is installed)
fmt:
	@$(PY) -m black src || true

clean:
	rm -rf $(VENV)
