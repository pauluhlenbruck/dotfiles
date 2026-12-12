#!/usr/bin/env bash
# Stop: ruff check + ty check over the whole project. Exit 2 blocks Claude from
# finishing and feeds the errors back once; on the retry, remaining errors go to the user
# (systemMessage), not to Claude. No pyproject.toml = project doesn't use Python
# tooling = quiet skip. A missing ruff/ty, or a missing ruff/ty config ([tool.ruff] /
# [tool.ty] or ruff.toml / ty.toml), is a loud failure: neither runs with its defaults.
set -u
if ! command -v jq >/dev/null; then
  # Exit 1 (not 2): without jq the stop_hook_active loop guard can't be read.
  echo "python-typecheck: jq is not installed, so this hook cannot run. Install jq." >&2
  exit 1
fi
# Set when Claude is already continuing because this hook blocked once. Blocking again
# could loop, so the checks still run but remaining errors go to the user instead.
retried=$(jq -r '.stop_hook_active // false')
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ -f pyproject.toml ]] || exit 0

tool() { # tool <name>: the project's config is required; only the venv's (uv.lock) binary
  case $1 in
    ruff) [[ -f ruff.toml || -f .ruff.toml ]] ;;
    ty) [[ -f ty.toml ]] ;; # ty ignores .ty.toml
    *) false ;;
  esac || grep -qE "^\[tool\.$1(\]|\.)" pyproject.toml || {
    echo "no config ([tool.$1] in pyproject.toml or $1.toml)"
    return 1
  }
  if [[ -x .venv/bin/$1 ]]; then
    echo ".venv/bin/$1"
  else
    echo "not in .venv/bin (run uv sync; uv add --dev $1 if missing)"
    return 1
  fi
}
fail=0
report=""
if ruff=$(tool ruff); then
  out=$(${ruff} check --output-format concise . 2>&1) || {
    fail=1
    report+=$'ruff:\n'"${out}"$'\n'
  }
else
  fail=1
  report+="ruff: ${ruff:-not installed}"$', so lint did NOT run. Tell the user.\n'
fi
if ty=$(tool ty); then
  out=$(${ty} check --output-format concise --no-progress --color never 2>&1) || {
    fail=1
    report+=$'ty:\n'"${out}"$'\n'
  }
else
  fail=1
  report+="ty: ${ty:-not installed}"$', so type checking did NOT run. Tell the user.\n'
fi
((fail)) || exit 0
if [[ ${retried} == true ]]; then
  jq -n --arg m "python-typecheck: errors remain after Claude's retry; not blocking again:"$'\n'"${report}" \
    '{systemMessage: $m}'
  exit 0
fi
printf '%s' "${report}" >&2
exit 2
