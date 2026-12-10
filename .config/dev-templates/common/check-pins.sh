#!/usr/bin/env bash
# Fails if the pins in the CI workflow templates drift: every tool@version they install, and
# setup-uv's version, must match the global mise lockfile, and each action must be pinned to
# the same commit in every template. The global mise config asks for "latest", so run this
# after every `mise up`. Toolchains are pinned only in each project (rust-toolchain.toml,
# .python-version, .node-version, packageManager).
set -euo pipefail
templates=$(dirname "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")")
mise_cfg=${MISE_GLOBAL_CONFIG_FILE:-$HOME/.config/mise/config.toml}
mise_lock=$(dirname "${mise_cfg}")/mise.lock
fail=0

[[ -f ${mise_lock} ]] || {
  echo "check-pins: ${mise_lock} not found; run mise lock -g" >&2
  exit 1
}
shopt -s nullglob
workflows=("$templates"/*/github/workflows/*.yml)
((${#workflows[@]})) || {
  echo "check-pins: no workflow templates under ${templates}" >&2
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

for wf in "${workflows[@]}"; do
  name=${wf#"$templates"/}
  # tool@version pairs installed by taiki-e/install-action
  while read -r tool; do
    same "$tool in $name" "$(mise_pin "$tool")" \
      "$(grep -oE "[,: ]$tool@[0-9][^,\" ]*" "$wf" | sed "s/^.$tool@//" | sort -u)"
  done < <(grep -E '^ *tool: ' "$wf" | sed 's/^ *tool: //' | tr ',' '\n' | sed 's/@.*//' | sort -u)
  if grep -q 'astral-sh/setup-uv@' "$wf"; then
    same "uv in $name" "$(mise_pin uv)" \
      "$(grep -A2 'astral-sh/setup-uv@' "$wf" | grep -oE 'version: "[^"]*"' | cut -d'"' -f2)"
  fi
done

# Each action at one commit across all templates.
while read -r action; do
  shas=$(grep -hoE "uses: $action@[0-9a-f]+" "${workflows[@]}" | sed 's/.*@//' | sort -u)
  if [[ $(wc -l <<<"$shas") -ne 1 ]]; then
    echo "check-pins: $action pinned to different commits: ${shas//$'\n'/ }" >&2
    fail=1
  fi
done < <(grep -hoE 'uses: [^@ ]+@' "${workflows[@]}" | sed 's/uses: //; s/@$//' | sort -u)

((fail)) && exit 1
echo "check-pins: all pins match"
