#!/usr/bin/env bash
# PostToolUse (Edit|Write): ruff check --fix + ruff format on the edited .py file.
# Remaining violations go to stderr with exit 2 so Claude sees and fixes them.
# No pyproject.toml in the project root = quiet skip. No ruff config ([tool.ruff] or
# ruff.toml), or a missing ruff or jq, exits 2 (loud): ruff never runs with its defaults.
set -u
command -v jq >/dev/null || {
  echo "python-format-lint: jq is not installed, so this hook cannot run. Tell the user to install jq." >&2; exit 2
}
file=$(jq -r '.tool_input.file_path // empty')
[[ ${file} == *.py && -f ${file} ]] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ ${file} == "${PWD}"/* ]] || exit 0
[[ -f pyproject.toml ]] || exit 0
[[ -f ruff.toml || -f .ruff.toml ]] || grep -qE '^\[tool\.ruff(\]|\.)' pyproject.toml || {
  echo "python-format-lint: no ruff config ([tool.ruff] in pyproject.toml or ruff.toml); ${file} was NOT formatted or linted. Tell the user." >&2
  exit 2
}

# Only the version uv.lock pins: never a ruff from PATH.
if [[ -x .venv/bin/ruff ]]; then
  ruff=(.venv/bin/ruff)
else
  echo "python-format-lint: ruff is not in .venv/bin (run uv sync; uv add --dev ruff if missing); ${file} was NOT formatted or linted. Tell the user." >&2
  exit 2
fi

"${ruff[@]}" check --fix --quiet "${file}" >/dev/null 2>&1
"${ruff[@]}" format --quiet "${file}" >/dev/null 2>&1
if ! out=$("${ruff[@]}" check --output-format concise "${file}" 2>&1); then
  printf 'ruff violations remain:\n%s\n' "${out}" >&2
  exit 2
fi
