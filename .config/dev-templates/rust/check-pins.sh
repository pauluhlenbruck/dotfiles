#!/usr/bin/env bash
# Fails if the tool versions drift apart: the global mise lockfile and the CI workflow template
# must name the same cargo-nextest, cargo-deny, shellcheck and shfmt versions. The global mise
# config asks for "latest", so run this after every `mise up`. The Rust toolchain itself is
# pinned only in rust-toolchain.toml.
set -euo pipefail
here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
mise_cfg=${MISE_GLOBAL_CONFIG_FILE:-$HOME/.config/mise/config.toml}
mise_lock=$(dirname "${mise_cfg}")/mise.lock
workflow=$here/github/workflows/rust.yml
fail=0

[[ -f ${mise_lock} ]] || {
  echo "check-pins: ${mise_lock} not found; run mise lock -g" >&2
  exit 1
}

mise_pin() { # mise_pin <tool>: the version the global mise lockfile records
  awk -v t="[[tools.$1]]" '$0 == t { f = 1; next }
    f && /^version = / { gsub(/"/, "", $3); print $3; exit }
    /^\[/ { f = 0 }' "${mise_lock}"
}
same() { # same <what> <mise version> <template version(s)>
  if [[ -z $2 || $2 != "$3" ]]; then
    echo "check-pins: $1: mise has '$2', template has '${3//$'\n'/ }'" >&2
    fail=1
  fi
}

for tool in cargo-nextest cargo-deny shellcheck shfmt; do
  same "$tool in rust.yml" "$(mise_pin "$tool")" \
    "$(grep -oE "$tool@[0-9][^,\" ]*" "$workflow" | sed "s/^$tool@//" | sort -u)"
done
((fail)) && exit 1
echo "check-pins: all pins match"
