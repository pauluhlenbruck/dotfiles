#!/usr/bin/env bash
# Run in the root of a TypeScript project (after `pnpm init`). Installs the type checker,
# linter, formatter and test runner, copies the configs, scripts/ and the Claude Code hooks,
# and sorts package.json the way oxfmt checks it. Never overwrites; safe to rerun.
# oxlint-tsgolint powers oxlint's type-aware rules (options.typeAware in .oxlintrc.json).
set -euo pipefail

typescript=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=SCRIPTDIR/../common/setup-lib.sh
source "$typescript/../common/setup-lib.sh"
[[ -f package.json ]] || {
  echo "setup-project: no package.json here; run pnpm init first" >&2
  exit 1
}

pnpm add -D typescript@7 oxlint oxlint-tsgolint oxfmt vitest

copy_if_missing "$typescript/oxlintrc.json" .oxlintrc.json
copy_if_missing "$typescript/oxfmtrc.json" .oxfmtrc.json
copy_if_missing "$typescript/tsconfig.json" tsconfig.json
pnpm exec oxfmt package.json # pnpm init/add write keys in an order oxfmt --check rejects

install_scripts typescript
install_claude typescript
