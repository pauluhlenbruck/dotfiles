#!/usr/bin/env bash
# PostToolUse (Edit|Write): rustfmt on the edited .rs file.
# No Cargo.toml above the file = not a Cargo project = quiet skip.
# A missing rustfmt or jq exits 2 (loud).
set -u
command -v jq >/dev/null || { echo "rust-format: jq is not installed, so this hook cannot run. Tell the user to install jq." >&2; exit 2; }
file=$(jq -r '.tool_input.file_path // empty')
[[ $file == *.rs && -f $file ]] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ $file == "$PWD"/* ]] || exit 0

dir=$(dirname "$file"); manifest=""
while [[ $dir == "$PWD"* ]]; do
  [[ -f $dir/Cargo.toml ]] && { manifest=$dir/Cargo.toml; break; }
  dir=$(dirname "$dir")
done
[[ -n $manifest ]] || exit 0

command -v rustfmt >/dev/null || { echo "rust-format: rustfmt is not installed; $file was NOT formatted. Tell the user." >&2; exit 2; }
edition=$(sed -nE 's/^edition *= *"([0-9]+)".*/\1/p' "$manifest" | head -1)
if ! out=$(rustfmt --edition "${edition:-2024}" "$file" 2>&1); then
  printf 'rustfmt failed:\n%s\n' "$out" >&2
  exit 2
fi
