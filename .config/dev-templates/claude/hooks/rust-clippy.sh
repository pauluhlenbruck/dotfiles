#!/usr/bin/env bash
# Stop: cargo clippy over all targets, warnings treated as errors. Exit 2 blocks Claude
# from finishing and feeds the output back. No Cargo.toml in the project root = quiet
# skip. A missing clippy is a loud failure.
set -u
if ! command -v jq >/dev/null; then
  # Exit 1 (not 2): without jq the stop_hook_active loop guard can't be read.
  echo "rust-clippy: jq is not installed, so this hook cannot run. Install jq." >&2
  exit 1
fi
[[ $(jq -r '.stop_hook_active // false') == true ]] && exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ -f Cargo.toml ]] || exit 0
if ! cargo clippy --version >/dev/null 2>&1; then
  echo "rust-clippy: cargo clippy is not installed, so lint did NOT run. Tell the user." >&2
  exit 2
fi

if ! out=$(cargo clippy --all-targets --color never -- -D warnings 2>&1); then
  printf 'cargo clippy:\n%s\n' "$out" >&2
  exit 2
fi
