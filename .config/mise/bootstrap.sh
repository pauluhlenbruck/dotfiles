#!/bin/sh
# Bootstrap a new machine: install mise if missing, then every tool listed in
# ~/.config/mise/config.toml at the versions in ~/.config/mise/mise.lock.
# No Python here: uv installs each project's pinned Python on first use.
# POSIX sh on purpose: it must run before anything else is installed.
# Idempotent; safe to re-run. Exits non-zero with a message on any failure.
set -eu

die() {
  printf 'bootstrap: %s\n' "${1}" >&2
  exit 1
}

mise_bin="${HOME}/.local/bin/mise"

if command -v mise >/dev/null 2>&1; then
  mise_bin=$(command -v mise)
elif [ ! -x "${mise_bin}" ]; then
  command -v curl >/dev/null 2>&1 || die "curl is required to install mise"
  installer=$(mktemp) || die "mktemp failed"
  trap 'rm -f "${installer}"' EXIT
  curl -fsSL https://mise.run -o "${installer}" || die "downloading the mise installer failed"
  sh "${installer}" || die "the mise installer failed"
fi

[ -x "${mise_bin}" ] || die "mise not found at ${mise_bin} after install"
[ -f "${HOME}/.config/mise/config.toml" ] \
  || die "${HOME}/.config/mise/config.toml is missing; check out the dotfiles first"

cd "${HOME}" || die "cannot cd to ${HOME}"
"${mise_bin}" install || die "mise install failed"

# This shell predates mise: doctor would report it as not activated, and fail to spawn
# `mise settings` with mise not on PATH. A non-interactive shell with mise and its shims on
# PATH is what doctor recommends (MISE-002, D-049).
shims="${MISE_DATA_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/mise}/shims"
PATH="${mise_bin%/*}:${shims}:${PATH}"
export PATH
"${mise_bin}" doctor >/dev/null || die "mise doctor reported problems; run: ${mise_bin} doctor"

printf 'bootstrap: done. ~/.bashrc activates mise if it is on PATH (%s).\n' "${mise_bin}"
