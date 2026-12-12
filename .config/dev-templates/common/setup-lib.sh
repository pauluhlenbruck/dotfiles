# shellcheck shell=bash
# Sourced by dev-templates/<language>/setup-project.sh, run from a project's root. Never
# overwrites a file the project already has; safe to rerun.

common=$(readlink -f "${BASH_SOURCE[0]}")
common=${common%/*}
templates=$(dirname "${common}")

copy_if_missing() { # copy_if_missing <template> <target>
  if [[ -e $2 ]]; then
    echo "setup-project: $2 exists, left as is" >&2
  else
    mkdir -p "$(dirname "$2")"
    cp "$1" "$2"
  fi
}

install_scripts() { # install_scripts <language>: scripts/{check,fmt,lint,test} + scripts/<language>/,
  # .shellcheckrc and .github/jactionlint.yaml
  local f
  copy_if_missing "${common}/shellcheckrc" .shellcheckrc
  copy_if_missing "${common}/jactionlint.yaml" .github/jactionlint.yaml
  for f in "${common}"/scripts/*; do
    copy_if_missing "${f}" "scripts/$(basename "${f}")"
  done
  for f in "${templates}/$1"/scripts/*; do
    copy_if_missing "${f}" "scripts/$1/$(basename "${f}")"
  done
}

install_claude() { # install_claude <language>: hooks into .claude/hooks/, merged into settings
  local f tpl=${templates}/$1/claude/settings.json
  for f in "${templates}/$1"/claude/hooks/*; do
    copy_if_missing "${f}" ".claude/hooks/$(basename "${f}")"
  done
  command -v jq >/dev/null || {
    echo "setup-project: jq is required to write .claude/settings.json" >&2
    return 1
  }
  if [[ ! -e .claude/settings.json ]]; then
    cp "${tpl}" .claude/settings.json
    return
  fi
  # Add the language's hook entries to each event, skipping entries already present.
  local merged
  merged=$(jq -s '
		.[1].hooks as $new
		| .[0] | .hooks //= {}
		| reduce ($new | to_entries[]) as $e (.;
			.hooks[$e.key] = reduce $e.value[] as $x (.hooks[$e.key] // [];
				if any(.[]; . == $x) then . else . + [$x] end))
	' .claude/settings.json "${tpl}")
  printf '%s\n' "${merged}" >.claude/settings.json
}
