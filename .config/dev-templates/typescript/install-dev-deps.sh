#!/usr/bin/env bash
# Run inside a TypeScript project (after `pnpm init`). Installs the type checker, linter,
# formatter and test runner, and copies the config templates in if the project has none yet.
# oxlint-tsgolint powers oxlint's type-aware rules (options.typeAware in .oxlintrc.json).
set -euo pipefail

templates=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
[[ -f package.json ]] || {
	echo "install-dev-deps: no package.json here; run pnpm init first" >&2
	exit 1
}

pnpm add -D typescript@7 oxlint oxlint-tsgolint oxfmt vitest

copy_if_missing() { # copy_if_missing <template> <target>
	if [[ -e $2 ]]; then
		echo "install-dev-deps: $2 exists, left as is" >&2
	else
		cp "$templates/$1" "$2"
	fi
}
copy_if_missing oxlintrc.json .oxlintrc.json
copy_if_missing oxfmtrc.json .oxfmtrc.json
copy_if_missing tsconfig.json tsconfig.json
