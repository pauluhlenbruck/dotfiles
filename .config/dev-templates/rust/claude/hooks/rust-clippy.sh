#!/usr/bin/env bash
# Stop: cargo clippy over the whole workspace and all targets. CARGO_BUILD_WARNINGS=deny
# plus --keep-going reports every crate's warnings, then fails (`-- -D warnings` would stop
# at the first failing crate). Exit 2 blocks Claude from finishing and feeds the output
# back once; on the retry, remaining errors go to the user (systemMessage), not to Claude.
# No Cargo.toml in the project root = quiet skip. A missing clippy, clippy.toml or [lints]
# table is a loud failure: clippy never runs with its defaults.
# Not --locked: an agent adding a dependency legitimately updates Cargo.lock; scripts/lint
# (and CI) run --locked.
set -u
if ! command -v jq >/dev/null; then
  # Exit 1 (not 2): without jq the stop_hook_active loop guard can't be read.
  echo "rust-clippy: jq is not installed, so this hook cannot run. Install jq." >&2
  exit 1
fi
# Set when Claude is already continuing because this hook blocked once. Blocking again
# could loop, so the checks still run but remaining errors go to the user instead.
retried=$(jq -r '.stop_hook_active // false')
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ -f Cargo.toml ]] || exit 0
if [[ ! -f clippy.toml && ! -f .clippy.toml ]]; then
  out="rust-clippy: no clippy.toml in the project root, so lint did NOT run. Tell the user."
elif ! grep -qE '^\[(workspace\.)?lints' Cargo.toml; then
  out="rust-clippy: Cargo.toml has no [lints] table, so lint did NOT run. Tell the user."
elif cargo clippy --version >/dev/null 2>&1; then
  out=$(CARGO_BUILD_WARNINGS=deny cargo clippy --workspace --all-targets --keep-going \
    --quiet --color never 2>&1) && exit 0
  out=$'cargo clippy:\n'"${out}"
else
  out="rust-clippy: cargo clippy is not installed, so lint did NOT run. Tell the user."
fi
if [[ ${retried} == true ]]; then
  jq -n --arg m "rust-clippy: errors remain after Claude's retry; not blocking again:"$'\n'"${out}" \
    '{systemMessage: $m}'
  exit 0
fi
printf '%s\n' "${out}" >&2
exit 2
