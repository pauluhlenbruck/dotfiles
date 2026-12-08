#!/usr/bin/env bash
# Run inside a Python project (after `uv init`). Pins the formatter, linter, type checker
# and test runner as dev dependencies, so uv.lock fixes their versions for the editor,
# hooks, scripts/check and CI alike. The global ruff/ty from mise are only a fallback
# for files outside any project.
set -euo pipefail

[[ -f pyproject.toml ]] || {
	echo "install-dev-deps: no pyproject.toml here; run uv init first" >&2
	exit 1
}

uv add --dev ruff ty pytest
