#!/usr/bin/env bash
# Run in the root of a Rust project (after `cargo new` / `cargo init`). Copies the config
# templates, the CI workflow, scripts/ and the Claude Code hooks if missing, appends the lint
# tables to Cargo.toml (as [workspace.lints.*] in a workspace root), adds `publish = false`
# and creates Cargo.lock. Never overwrites; safe to rerun.
set -euo pipefail

rust=$(readlink -f "${BASH_SOURCE[0]}")
rust=${rust%/*}
# shellcheck source=SCRIPTDIR/../common/setup-lib.sh
source "${rust}/../common/setup-lib.sh"
[[ -f Cargo.toml ]] || {
  echo "setup-project: no Cargo.toml here; run cargo new or cargo init first" >&2
  exit 1
}

copy_if_missing "${rust}/rust-toolchain.toml" rust-toolchain.toml
copy_if_missing "${rust}/rustfmt.toml" rustfmt.toml
copy_if_missing "${rust}/clippy.toml" clippy.toml
copy_if_missing "${rust}/deny.toml" deny.toml
copy_if_missing "${rust}/nextest.toml" .config/nextest.toml
copy_if_missing "${rust}/github/workflows/rust.yml" .github/workflows/rust.yml

if grep -qE '^\[(workspace\.)?lints' Cargo.toml; then
  echo "setup-project: Cargo.toml already has lints, left as is" >&2
elif grep -qx '\[workspace\]' Cargo.toml; then
  {
    echo
    sed 's/^\[lints\./[workspace.lints./' "${rust}/Cargo-lints.toml"
  } >>Cargo.toml
  echo "setup-project: members need [lints] workspace = true (cargo new adds it)" >&2
else
  {
    echo
    cat "${rust}/Cargo-lints.toml"
  } >>Cargo.toml
fi
if grep -qx '\[package\]' Cargo.toml && ! grep -qE '^publish *=' Cargo.toml; then
  # awk, not `sed -i … a`: that form is GNU's only (BSD sed on macOS needs other syntax).
  manifest=$(awk '{ print } $0 == "[package]" {
    print "publish = false # delete to publish on crates.io" }' Cargo.toml)
  printf '%s\n' "${manifest}" >Cargo.toml
fi
[[ -f Cargo.lock ]] || cargo generate-lockfile

install_scripts rust
install_claude rust
