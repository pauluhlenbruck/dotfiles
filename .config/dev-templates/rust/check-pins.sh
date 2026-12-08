#!/usr/bin/env bash
# Fails if the Rust pins drift apart: the global mise config, the rust-toolchain.toml
# template and the CI workflow template must name the same versions. Run after bumping any.
set -euo pipefail
here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
mise_cfg=${MISE_GLOBAL_CONFIG_FILE:-$HOME/.config/mise/config.toml}
workflow=$here/github/workflows/rust.yml
fail=0

mise_pin() { # mise_pin <tool>: the exact version pinned in the global mise config
  sed -nE "s/^$1 = (\{ version = )?\"([^\"]+)\".*/\2/p" "$mise_cfg"
}
same() { # same <what> <mise version> <template version(s)>
  if [[ -z $2 || $2 != "$3" ]]; then
    echo "check-pins: $1: mise pins '$2', template has '${3//$'\n'/ }'" >&2
    fail=1
  fi
}

same "rust in rust-toolchain.toml" "$(mise_pin rust)" \
  "$(sed -nE 's/^channel = "([^"]+)".*/\1/p' "$here/rust-toolchain.toml")"
for tool in cargo-nextest cargo-deny shellcheck shfmt; do
  same "$tool in rust.yml" "$(mise_pin "$tool")" \
    "$(grep -oE "$tool@[0-9][^,\" ]*" "$workflow" | sed "s/^$tool@//" | sort -u)"
done
((fail)) && exit 1
echo "check-pins: all pins match"
