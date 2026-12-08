#!/bin/sh
# Bootstrap a new machine: install mise if missing, then every tool pinned in
# ~/.config/mise/conf.d/dotfiles.toml at the versions in ~/.config/mise/mise.lock,
# then the default Python via uv (uv owns Python; pin in ~/.config/uv/.python-version).
# POSIX sh on purpose: it must run before anything else is installed.
# Idempotent; safe to re-run. Exits non-zero with a message on any failure.
set -eu

die() {
	printf 'bootstrap: %s\n' "$1" >&2
	exit 1
}

mise_bin="$HOME/.local/bin/mise"

if command -v mise >/dev/null 2>&1; then
	mise_bin=$(command -v mise)
elif [ ! -x "$mise_bin" ]; then
	command -v curl >/dev/null 2>&1 || die "curl is required to install mise"
	installer=$(mktemp) || die "mktemp failed"
	trap 'rm -f "$installer"' EXIT
	curl -fsSL https://mise.run -o "$installer" || die "downloading the mise installer failed"
	sh "$installer" || die "the mise installer failed"
fi

[ -x "$mise_bin" ] || die "mise not found at $mise_bin after install"
[ -f "$HOME/.config/mise/conf.d/dotfiles.toml" ] ||
	die "$HOME/.config/mise/conf.d/dotfiles.toml is missing; check out the dotfiles first"

cd "$HOME" || die "cannot cd to $HOME"
"$mise_bin" install || die "mise install failed"
"$mise_bin" doctor >/dev/null || die "mise doctor reported problems; run: $mise_bin doctor"

[ -f "$HOME/.config/uv/.python-version" ] ||
	die "$HOME/.config/uv/.python-version is missing; check out the dotfiles first"
# --default puts python/python3 in ~/.local/bin; it is a uv preview feature, opted into here.
"$mise_bin" exec -- uv python install --default --preview-features python-install-default ||
	die "uv python install failed"

printf 'bootstrap: done. ~/.bashrc activates mise if it is on PATH (%s).\n' "$mise_bin"
