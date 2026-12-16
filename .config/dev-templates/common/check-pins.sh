#!/usr/bin/env bash
# Fails if the pins in the CI workflow templates drift: every tool@version they install, and
# setup-uv's and jdx/jactionlint's version, must match the global mise lockfile, and each
# action must be pinned to the same commit in every template. The global mise config asks for
# "latest", so run this after every `mise up`, and after updating the templates' actions with
# `jactionlint update --apply`. Toolchains are pinned only in each project
# (rust-toolchain.toml, .python-version, .node-version, packageManager).
set -euo pipefail
shopt -s inherit_errexit
templates=$(readlink -f "${BASH_SOURCE[0]}")
templates=${templates%/*/*}
mise_cfg=${MISE_GLOBAL_CONFIG_FILE:-${HOME}/.config/mise/config.toml}
mise_lock=$(dirname "${mise_cfg}")/mise.lock
fail=0

[[ -f ${mise_lock} ]] || {
  echo "check-pins: ${mise_lock} not found; run mise lock -g" >&2
  exit 1
}
shopt -s nullglob
workflows=("${templates}"/*/github/workflows/*.yml)
((${#workflows[@]})) || {
  echo "check-pins: no workflow templates under ${templates}" >&2
  exit 1
}

mise_pin() { # mise_pin <tool>: the version the global mise lockfile records
  awk -v t="[[tools.$1]]" '$0 == t { f = 1; next }
    f && /^version = / { gsub(/"/, "", $3); print $3; exit }
    /^\[/ { f = 0 }' "${mise_lock}"
}
search() { # grep that succeeds when nothing matches and still fails on an error
  grep "$@" || (($? == 1))
}
same() { # same <what> <mise version> <template version(s)>
  if [[ -z $2 || $2 != "$3" ]]; then
    echo "check-pins: $1: mise has '$2', template has '${3//$'\n'/ }'" >&2
    fail=1
  fi
}

for wf in "${workflows[@]}"; do
  name=${wf#"${templates}"/}
  # tool@version pairs installed by taiki-e/install-action
  tools=$(sed -n 's/^ *tool: //p' "${wf}" | tr ',' '\n' | sed 's/@.*//' | sort -u)
  for tool in ${tools}; do
    mise_version=$(mise_pin "${tool}")
    wf_versions=$(search -oE "[,: ]${tool}@[0-9][^,\" ]*" "${wf}" | sed "s/^.${tool}@//" | sort -u)
    same "${tool} in ${name}" "${mise_version}" "${wf_versions}"
  done
  if grep -q 'astral-sh/setup-uv@' "${wf}"; then
    mise_version=$(mise_pin uv)
    wf_versions=$(grep -A2 'astral-sh/setup-uv@' "${wf}" | search -oE 'version: "[^"]*"' | cut -d'"' -f2)
    same "uv in ${name}" "${mise_version}" "${wf_versions}"
  fi
  if grep -q 'jdx/jactionlint@' "${wf}"; then
    mise_version=$(mise_pin jactionlint)
    wf_versions=$(grep -A3 'jdx/jactionlint@' "${wf}" | search -oE 'version: "[^"]*"' | cut -d'"' -f2)
    same "jactionlint in ${name}" "${mise_version}" "${wf_versions}"
  fi
done

# Each action at one commit across all templates.
actions=$(search -hoE 'uses: [^@ ]+@' "${workflows[@]}" | sed 's/uses: //; s/@$//' | sort -u)
for action in ${actions}; do
  shas=$(grep -hoE "uses: ${action}@[0-9a-f]+" "${workflows[@]}" | sed 's/.*@//' | sort -u)
  if [[ ${shas} == *$'\n'* ]]; then
    echo "check-pins: ${action} pinned to different commits: ${shas//$'\n'/ }" >&2
    fail=1
  fi
done

((fail)) && exit 1
echo "check-pins: all pins match"
