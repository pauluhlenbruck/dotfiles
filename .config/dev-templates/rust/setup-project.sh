#!/usr/bin/env bash
# Run in the root of a Rust project (after `cargo new` / `cargo init`). Copies the config
# templates and the CI workflow if missing, appends the lint tables to Cargo.toml (as
# [workspace.lints.*] in a workspace root), adds `publish = false` and creates Cargo.lock.
# Never overwrites. The scripts/ and .claude/ templates are copied by hand (see AGENTS.md).
set -euo pipefail

rust=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
[[ -f Cargo.toml ]] || {
	echo "setup-project: no Cargo.toml here; run cargo new or cargo init first" >&2
	exit 1
}

copy_if_missing() { # copy_if_missing <template> <target>
	if [[ -e $2 ]]; then
		echo "setup-project: $2 exists, left as is" >&2
	else
		mkdir -p "$(dirname "$2")"
		cp "$1" "$2"
	fi
}
copy_if_missing "$rust/rust-toolchain.toml" rust-toolchain.toml
copy_if_missing "$rust/clippy.toml" clippy.toml
copy_if_missing "$rust/deny.toml" deny.toml
copy_if_missing "$rust/nextest.toml" .config/nextest.toml
copy_if_missing "$rust/../github/workflows/rust.yml" .github/workflows/rust.yml

if grep -qE '^\[(workspace\.)?lints' Cargo.toml; then
	echo "setup-project: Cargo.toml already has lints, left as is" >&2
elif grep -qx '\[workspace\]' Cargo.toml; then
	printf '\n%s\n' "$(sed 's/^\[lints\./[workspace.lints./' "$rust/Cargo-lints.toml")" >>Cargo.toml
	echo "setup-project: members need [lints] workspace = true (cargo new adds it)" >&2
else
	printf '\n%s\n' "$(<"$rust/Cargo-lints.toml")" >>Cargo.toml
fi
if grep -qx '\[package\]' Cargo.toml && ! grep -qE '^publish *=' Cargo.toml; then
	sed -i '/^\[package\]$/a publish = false # delete to publish on crates.io' Cargo.toml
fi
[[ -f Cargo.lock ]] || cargo generate-lockfile
