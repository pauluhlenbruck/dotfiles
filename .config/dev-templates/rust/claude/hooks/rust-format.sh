#!/usr/bin/env bash
# PostToolUse (Edit|Write): rustfmt on the edited .rs file. The edition comes from
# `cargo metadata`, so `edition.workspace = true` resolves; rustfmt.toml is found as usual.
# No Cargo.toml above the file = not a Cargo project = quiet skip.
# No rustfmt.toml in the project root, or a missing rustfmt, cargo or jq, exits 2 (loud):
# rustfmt never runs with its defaults.
set -u
command -v jq >/dev/null || {
  echo "rust-format: jq is not installed, so this hook cannot run. Tell the user to install jq." >&2
  exit 2
}
file=$(jq -r '.tool_input.file_path // empty')
[[ ${file} == *.rs && -f ${file} ]] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ ${file} == "${PWD}"/* ]] || exit 0

dir=$(dirname "${file}")
manifest=""
while [[ ${dir} == "${PWD}" || ${dir} == "${PWD}"/* ]]; do
  if [[ -f ${dir}/Cargo.toml ]]; then
    manifest=$(realpath "${dir}/Cargo.toml") # cargo metadata reports canonical paths
    break
  fi
  dir=$(dirname "${dir}")
done
[[ -n ${manifest} ]] || exit 0
[[ -f rustfmt.toml || -f .rustfmt.toml ]] || {
  echo "rust-format: no rustfmt.toml in the project root; ${file} was NOT formatted. Tell the user." >&2
  exit 2
}

for bin in cargo rustfmt; do
  command -v "${bin}" >/dev/null || {
    echo "rust-format: ${bin} is not installed; ${file} was NOT formatted. Tell the user." >&2
    exit 2
  }
done
# The package owning this manifest; a virtual workspace root has none, then 2024 applies.
meta=$(cargo metadata --no-deps --format-version 1 --manifest-path "${manifest}" 2>&1) || {
  printf 'rust-format: cargo metadata failed, %s was NOT formatted:\n%s\n' "${file}" "${meta}" >&2
  exit 2
}
edition=$(jq -r --arg m "${manifest}" \
  'first(.packages[] | select(.manifest_path == $m) | .edition) // "2024"' <<<"${meta}")
if ! out=$(rustfmt --edition "${edition}" "${file}" 2>&1); then
  printf 'rustfmt failed:\n%s\n' "${out}" >&2
  exit 2
fi
