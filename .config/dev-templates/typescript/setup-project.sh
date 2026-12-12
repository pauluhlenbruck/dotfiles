#!/usr/bin/env bash
# Run in the root of a TypeScript project (after `pnpm init`). Pins Node (.node-version) and
# pnpm (packageManager) if missing, installs the type checker,
# linter, formatter and test runner, copies the configs, the CI workflow, scripts/ and the
# Claude Code hooks,
# and sorts package.json the way oxfmt checks it. Never overwrites; safe to rerun.
# oxlint-tsgolint powers oxlint's type-aware rules (options.typeAware in .oxlintrc.json).
set -euo pipefail

typescript=$(readlink -f "${BASH_SOURCE[0]}")
typescript=${typescript%/*}
# shellcheck source=SCRIPTDIR/../common/setup-lib.sh
source "${typescript}/../common/setup-lib.sh"
[[ -f package.json ]] || {
  echo "setup-project: no package.json here; run pnpm init first" >&2
  exit 1
}

# Pin the runtime and package manager in the repo, where mise, CI and collaborators read them.
# pnpm init writes packageManager (its latest pnpm); a hand-written package.json may lack it.
if [[ ! -e .node-version ]]; then
  node --version | sed 's/^v//' >.node-version
fi
package_manager=$(pnpm pkg get packageManager | tr -d '{}"[:space:]')
if [[ -z ${package_manager} ]]; then
  pnpm_version=$(pnpm --version)
  pnpm pkg set "packageManager=pnpm@${pnpm_version}"
fi

pnpm add -D typescript@7 oxlint oxlint-tsgolint oxfmt vitest

copy_if_missing "${typescript}/oxlintrc.json" .oxlintrc.json
copy_if_missing "${typescript}/oxfmtrc.json" .oxfmtrc.json
copy_if_missing "${typescript}/tsconfig.json" tsconfig.json
node_modules/.bin/oxfmt package.json # pnpm init/add write keys in an order oxfmt --check rejects

copy_if_missing "${typescript}/github/workflows/typescript.yml" .github/workflows/typescript.yml

install_scripts typescript
install_claude typescript
