#!/usr/bin/env bash
# Run in the root of a Python project (after `uv init`). Pins ruff, ty and pytest as dev
# dependencies (uv.lock fixes their versions for the editor, hooks, scripts and CI), writes
# ruff.toml and ty.toml into pyproject.toml as [tool.ruff] / [tool.ty] (there is no global
# fallback: the scripts and hooks fail without them), copies the CI workflow, scripts/ and the
# Claude Code hooks.
# Never overwrites; safe to rerun.
set -euo pipefail

python=$(readlink -f "${BASH_SOURCE[0]}")
python=${python%/*}
# shellcheck source=SCRIPTDIR/../common/setup-lib.sh
source "${python}/../common/setup-lib.sh"
[[ -f pyproject.toml ]] || {
  echo "setup-project: no pyproject.toml here; run uv init first" >&2
  exit 1
}

uv add --dev ruff ty pytest

add_tool_config() { # add_tool_config <template> <table>: append the template under [<table>]
  if grep -qE "^\[${2//./\\.}(\]|\.)" pyproject.toml; then
    echo "setup-project: pyproject.toml already has [$2], left as is" >&2
    return
  fi
  {
    printf '\n# From dev-templates/python/%s\n[%s]\n' "$1" "$2"
    # Drop the template's header comment; nest its tables: [lint] -> [tool.ruff.lint].
    awk 'body || (!/^#/ && !/^$/) { body = 1; print }' "${python}/$1" | sed "s/^\[/[$2./"
  } >>pyproject.toml
}
add_tool_config ruff.toml tool.ruff
add_tool_config ty.toml tool.ty

copy_if_missing "${python}/github/workflows/python.yml" .github/workflows/python.yml

install_scripts python
install_claude python
