#!/usr/bin/env bats
# Tests of spec/templates.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_*
# from bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is
# unset. The tests read the checkout's own templates, so a worktree tests its branch; the one
# live test looks at $HOME. Configs are read with yq (TOML, YAML) and jq (JSON), never grepped,
# except common/shellcheckrc, which only shellcheck parses (D-071).

load helpers

readonly TEMPLATES=.config/dev-templates
readonly LANGUAGES=(python rust typescript)

setup() {
  # Every workflow template; need_workflows fails the tests that read them when there is none.
  shopt -s nullglob
  WORKFLOWS=("${TEMPLATES}"/*/github/workflows/*.yml)
  shopt -u nullglob
}

# fail <message>: prints the message and fails.
fail() {
  echo "$1"
  return 1
}

need_workflows() {
  ((${#WORKFLOWS[@]} > 0)) || fail "no workflow template under ${TEMPLATES}"
}

# toml_is <want> <file> <yq expression>: fails, saying what it got, unless the expression on
# the TOML file prints <want> as compact JSON.
toml_is() {
  local got
  got="$(yq -p toml -o json -I 0 "$3" "$2")" || fail "$2: yq '$3' failed"
  [[ "${got}" == "$1" ]] || fail "$2: $3 is ${got}, want $1"
}

# jsonc_is <want> <file> <jq expression>: the same for a JSON file with whole-line // comments
# (tsconfig.json, oxlintrc.json). A comment after a value stays in, so jq fails on it loudly.
jsonc_is() {
  local got json="${BATS_TEST_TMPDIR:?}/jsonc.json"
  sed -E '/^[[:space:]]*\/\//d' "$2" >"${json}"
  got="$(jq -c "$3" "${json}")" || fail "$2: jq '$3' failed"
  [[ "${got}" == "$1" ]] || fail "$2: $3 is ${got}, want $1"
}

# bats test_tags=TMPL-001
@test "TMPL-001: each language folder holds setup-project.sh, scripts/ and claude/" {
  local l d
  [[ -d "${TEMPLATES}/common" ]] || fail "no common/"
  for l in "${LANGUAGES[@]}"; do
    d="${TEMPLATES}/${l}"
    [[ -f "${d}/setup-project.sh" && -x "${d}/setup-project.sh" ]] \
      || fail "${l}: setup-project.sh missing or not executable"
    [[ -d "${d}/scripts" ]] || fail "${l}: no scripts/"
    [[ -d "${d}/claude/hooks" ]] || fail "${l}: no claude/hooks/"
    jq -e 'type == "object"' "${d}/claude/settings.json" >/dev/null \
      || fail "${l}: claude/settings.json is not a JSON object"
  done
}

# bats test_tags=TMPL-005
@test "TMPL-005: no user-level lint or format config exists" {
  local d
  require_live
  for d in ruff ty oxfmt rustfmt; do
    [[ ! -e "${HOME}/.config/${d}" && ! -L "${HOME}/.config/${d}" ]] \
      || fail "${HOME}/.config/${d} exists"
  done
}

# bats test_tags=TMPL-009
@test "TMPL-009: each language's workflow template runs scripts/check" {
  local l f
  for l in "${LANGUAGES[@]}"; do
    f="${TEMPLATES}/${l}/github/workflows/${l}.yml"
    [[ -f "${f}" ]] || fail "${l}: no workflow template ${f}"
    yq -e '[.jobs[].steps[] | select(.run == "scripts/check")] | length == 1' "${f}" \
      >/dev/null || fail "${f}: no step runs scripts/check"
  done
}

# bats test_tags=TMPL-009
@test "TMPL-009: every action in the workflow templates is pinned by commit SHA" {
  local f bad
  need_workflows
  for f in "${WORKFLOWS[@]}"; do
    bad="$(yq '.jobs[].steps[].uses | select(.) | select(test("@[0-9a-f]{40}$") | not)' "${f}")"
    [[ -z "${bad}" ]] || fail "${f}: not pinned by SHA: ${bad}"
  done
}

# bats test_tags=TMPL-010
@test "TMPL-010: the workflow templates pass jactionlint's pedantic profile" {
  need_workflows
  jactionlint --no-online --profile pedantic --strict-exit "${WORKFLOWS[@]}"
}

# bats test_tags=TMPL-011
@test "TMPL-011: .shellcheckrc links to common/shellcheckrc" {
  local target
  target="$(readlink "${TEMPLATES}/.shellcheckrc")" || fail ".shellcheckrc is not a symlink"
  [[ "${target}" == common/shellcheckrc ]] || fail ".shellcheckrc points to ${target}"
}

# bats test_tags=TMPL-011
@test "TMPL-011: the templates' shell scripts pass shellcheck and shfmt" {
  local -a files
  # Relative to dev-templates/, so shellcheck follows `source` the way the projects do.
  cd "${TEMPLATES}"
  shopt -s nullglob
  files=(common/scripts/* common/*.sh */scripts/* */claude/hooks/* */setup-project.sh)
  shopt -u nullglob
  ((${#files[@]} > 0)) || fail "no shell script"
  shellcheck --rcfile common/shellcheckrc "${files[@]}"
  shfmt -i 2 -ci -bn -d "${files[@]}"
}

# bats test_tags=TMPL-013
@test "TMPL-013: rust-toolchain.toml pins an exact channel with clippy, rustfmt and rust-analyzer" {
  local f="${TEMPLATES}/rust/rust-toolchain.toml"
  toml_is true "${f}" '.toolchain.channel | test("^[0-9]+\.[0-9]+\.[0-9]+$")'
  toml_is '["clippy","rust-analyzer","rustfmt"]' "${f}" '.toolchain.components | sort'
}

# bats test_tags=TMPL-014
@test "TMPL-014: each workflow template pins the tools the scripts run from PATH" {
  local f t n
  need_workflows
  for f in "${WORKFLOWS[@]}"; do
    for t in cargo-nextest cargo-deny shellcheck shfmt; do
      n="$(t="${t}" yq '[.jobs.check.steps[] | select((.uses // "") | test("^taiki-e/install-action@"))
        | .with.tool | split(",")[] | select(test("^" + strenv(t) + "@[0-9]+\.[0-9]+\.[0-9]+$"))]
        | length' "${f}")"
      [[ "${n}" == 1 ]] || fail "${f}: ${t} pinned at an exact version ${n} times, want 1"
    done
    yq -e '.jobs.check.steps[] | select(.id == "jactionlint") | .with.version
      | test("^[0-9]+\.[0-9]+\.[0-9]+$")' "${f}" >/dev/null \
      || fail "${f}: jdx/jactionlint has no exact version"
  done
}

# bats test_tags=TMPL-016
@test "TMPL-016: the check job is the same in every workflow template" {
  local f want="${BATS_TEST_TMPDIR:?}/want.yml" got="${BATS_TEST_TMPDIR:?}/got.yml"
  need_workflows
  yq -e '.jobs.check' "${WORKFLOWS[0]}" >"${want}" || fail "${WORKFLOWS[0]}: no check job"
  for f in "${WORKFLOWS[@]:1}"; do
    yq '.jobs.check' "${f}" >"${got}"
    diff "${want}" "${got}" || fail "${f}: the check job differs from ${WORKFLOWS[0]}'s"
  done
}

# bats test_tags=TMPL-017
@test "TMPL-017: each action is pinned to the same commit in every workflow template" {
  local uses u
  local -A pin=()
  need_workflows
  uses="$(yq -N '.jobs[].steps[].uses | select(.)' "${WORKFLOWS[@]}")"
  while IFS= read -r u; do
    [[ -n "${u}" ]] || continue
    [[ -z "${pin[${u%%@*}]:-}" || "${pin[${u%%@*}]}" == "${u}" ]] \
      || fail "${u%%@*} is pinned to more than one commit: ${pin[${u%%@*}]}, ${u}"
    pin[${u%%@*}]="${u}"
  done <<<"${uses}"
}

# bats test_tags=TMPL-018
@test "TMPL-018: shellcheck enables every optional check" {
  local enables
  # The rc file is key=value lines; the last enable= line counts.
  enables="$(sed -n 's/^enable=//p' "${TEMPLATES}/common/shellcheckrc")"
  [[ "${enables##*$'\n'}" == all ]] || fail "common/shellcheckrc lacks enable=all"
}

# bats test_tags=TMPL-018
@test "TMPL-018: ruff selects every rule and its strictness options" {
  local f="${TEMPLATES}/python/ruff.toml"
  toml_is '["ALL"]' "${f}" '.lint.select'
  toml_is true "${f}" '.lint["flake8-bandit"]["check-typed-exception"]'
  toml_is true "${f}" '.lint["flake8-builtins"]["strict-checking"]'
  toml_is true "${f}" '.lint["flake8-type-checking"].strict'
}

# bats test_tags=TMPL-018
@test "TMPL-018: ty makes every rule an error and honors only its own ignores" {
  local f="${TEMPLATES}/python/ty.toml"
  toml_is '"error"' "${f}" '.rules.all'
  toml_is false "${f}" '.analysis["respect-type-ignore-comments"]'
}

# bats test_tags=TMPL-018
@test "TMPL-018: the Rust lint tables enable rustc's and clippy's stable groups" {
  local f="${TEMPLATES}/rust/Cargo-lints.toml" g
  local group='{"level":"warn","priority":-1}'
  for g in all pedantic cargo; do
    toml_is "${group}" "${f}" ".lints.clippy.${g}"
  done
  for g in rust_2018_idioms future_incompatible rust_2018_compatibility \
    rust_2021_compatibility rust_2024_compatibility; do
    toml_is "${group}" "${f}" ".lints.rust.${g}"
  done
}

# bats test_tags=TMPL-018
@test "TMPL-018: oxlint makes every stable category an error and denies warnings" {
  local f="${TEMPLATES}/typescript/oxlintrc.json" c
  for c in correctness suspicious pedantic perf style; do
    jsonc_is '"error"' "${f}" ".categories.${c}"
  done
  jsonc_is true "${f}" '.options.denyWarnings'
  jsonc_is true "${f}" '.plugins | index("jsdoc") != null'
}

# bats test_tags=TMPL-018
@test "TMPL-018: tsconfig.json turns on strict and the stricter options" {
  local f="${TEMPLATES}/typescript/tsconfig.json"
  jsonc_is true "${f}" '.compilerOptions.strict'
  jsonc_is false "${f}" '.compilerOptions.allowUnreachableCode'
  jsonc_is false "${f}" '.compilerOptions.allowUnusedLabels'
  jsonc_is true "${f}" '.compilerOptions.isolatedDeclarations'
  jsonc_is false "${f}" '.compilerOptions.skipLibCheck'
}

# bats test_tags=TMPL-019
@test "TMPL-019: the check job runs jdx/jactionlint online before scripts/check" {
  local f
  # The condition the PATH step and the scripts/check step share.
  # shellcheck disable=SC2016 # ${{ }} is GitHub's syntax, not the shell's
  local cond='${{ !cancelled() && steps.jactionlint.outputs.executable != '"''"' }}'
  need_workflows
  for f in "${WORKFLOWS[@]}"; do
    # yq's | binds tighter than and, hence the parentheses around the and chain (D-071).
    cond="${cond}" yq -e '.jobs.check.steps as $s
      | ($s | to_entries | map(select(.value.id == "jactionlint")) | .[0].key) as $j
      | ($s | to_entries | map(select(.value.run == "scripts/check")) | .[0].key) as $c
      | (($j != null) and ($c != null)
        and ($s[$j].uses | test("^jdx/jactionlint@"))
        and ($s[$j].with.online == "strict")
        and ($s[$j].with["strict-exit"] == true)
        and ($s[$j].with.version | test("^[0-9.]+$"))
        and ($j < $c)
        and ($s[$j + 1].run | test("GITHUB_PATH"))
        and ($s[$j + 1].if == strenv(cond))
        and ($s[$c].if == strenv(cond)))' "${f}" >/dev/null \
      || fail "${f}: the jactionlint step, its PATH step or the scripts/check step is wrong"
  done
}

# bats test_tags=TMPL-021
@test "TMPL-021: dev-templates/AGENTS.md exists and the global agent instructions point to it" {
  # shellcheck disable=SC2088 # the path as the instructions write it, not expanded
  local ref='~/.config/dev-templates/AGENTS.md'
  [[ -f "${TEMPLATES}/AGENTS.md" ]] || fail "no ${TEMPLATES}/AGENTS.md"
  grep -qF "${ref}" .config/agents/AGENTS.md || fail ".config/agents/AGENTS.md lacks ${ref}"
}

# bats test_tags=TMPL-022
@test "TMPL-022: common/jactionlint.yaml sets a 7-day cooldown and freezes updates" {
  yq -e '(.rules["action-release-cooldown"].days == 7) and (.update["cooldown-days"] == 7)
    and (.update.freeze == true)' "${TEMPLATES}/common/jactionlint.yaml" >/dev/null
}

# bats test_tags=TMPL-022
@test "TMPL-022: each jactionlint step selects action-release-cooldown and unused-ignore" {
  local f
  need_workflows
  for f in "${WORKFLOWS[@]}"; do
    yq -e '.jobs.check.steps[] | select(.id == "jactionlint") | .with.args
      | (test("--select=([a-z-]+,)*action-release-cooldown(,|$)")
        and test("--select=([a-z-]+,)*unused-ignore(,|$)"))' "${f}" >/dev/null \
      || fail "${f}: jactionlint's args do not select both rules"
  done
}

# The throwaway projects (D-074). The tests below set up a project per language with the real
# uv, pnpm and Rust toolchain, under $BATS_FILE_TMPDIR, and run its scripts/check. They need the
# network and take minutes, so they carry the tags network and slow, and `check` runs them only
# with --network --slow (REPO-010).

# Writes the throwaway project's own code for <language> into the current folder: the least
# that passes the strict linters, with one test, since a test runner without tests fails.
write_code() {
  case "$1" in
    python)
      cat >src/demo/__init__.py <<'PY'
"""A throwaway project set up from the dev-templates."""


def double(n: int) -> int:
    """Return twice n."""
    return 2 * n
PY
      mkdir -p tests
      cat >tests/test_demo.py <<'PY'
"""Tests of demo."""

from demo import double


def test_double() -> None:
    """Double doubles."""
    assert double(2) == 4
PY
      ;;
    rust)
      cat >src/lib.rs <<'RS'
//! A throwaway project set up from the dev-templates.

/// Returns twice `n`.
#[must_use]
pub const fn double(n: u32) -> u32 {
    2 * n
}

#[cfg(test)]
mod tests {
    use super::double;

    #[test]
    fn doubles() {
        assert_eq!(double(2), 4);
    }
}
RS
      ;;
    typescript)
      mkdir -p src
      cat >src/double.ts <<'TS'
/**
 * Doubles a number.
 * @param n - The number to double.
 * @returns Twice n.
 */
export function double(n: number): number {
  return 2 * n;
}
TS
      cat >src/double.test.ts <<'TS'
import { describe, expect, it } from "vitest";

import { double } from "./double.ts";

describe("double", () => {
  it("doubles", () => {
    expect(double(2)).toBe(4);
  });
});
TS
      ;;
    *) fail "write_code: unknown language $1" ;;
  esac
}

# The path of the code file write_code writes for <language>, from the project's root.
code_file() {
  case "$1" in
    python) echo src/demo/__init__.py ;;
    rust) echo src/lib.rs ;;
    typescript) echo src/double.ts ;;
    *) fail "code_file: unknown language $1" ;;
  esac
}

# new_project <language> <dir>: creates <dir> as a new project the way dev-templates/AGENTS.md
# says (uv init, cargo init, pnpm init), in a git repository (jactionlint needs one) with a
# .gitignore, as a real project has.
new_project() {
  mkdir -p "$2" || return 1
  (
    cd "$2" || exit 1
    git init -q
    printf '%s\n' .venv/ node_modules/ target/ >.gitignore
    case "$1" in
      python) uv init -q --lib --vcs none --name demo ;;
      rust) mise exec rust@stable -- cargo init -q --lib --vcs none --name demo ;;
      typescript) pnpm init >/dev/null ;;
      *) fail "new_project: unknown language $1" ;;
    esac
  )
}

# setup_project <language> <dir>: runs that language's setup-project.sh in <dir>.
setup_project() {
  (cd "$2" && "${DOTFILES_ROOT:?}/${TEMPLATES}/$1/setup-project.sh")
}

# commit_all <dir>: commits everything in the throwaway repository, without the user's hooks
# or signing.
commit_all() {
  git -C "$1" add -A
  git -C "$1" -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false \
    -c core.hooksPath=/dev/null commit -q -m "$2"
}

# project <language>: prints the path of that language's throwaway project, set up and
# committed, and resets it to that commit, so each test starts from it. It is set up once per
# run of this file; a failed setup is set up again by the next test that asks.
project() {
  local dir="${BATS_FILE_TMPDIR:?}/$1"
  if [[ ! -f "${dir}.done" ]]; then
    rm -rf "${dir}"
    new_project "$1" "${dir}" >&2 || fail "$1: creating the project failed"
    setup_project "$1" "${dir}" >&2 || fail "$1: setup-project.sh failed"
    (cd "${dir}" && write_code "$1") || return 1
    commit_all "${dir}" setup >&2 || fail "$1: committing the setup failed"
    touch "${dir}.done"
  fi
  git -C "${dir}" reset -q --hard
  git -C "${dir}" clean -q -f -d
  printf '%s\n' "${dir}"
}

# record_jactionlint: puts a jactionlint first on PATH that appends its arguments, one call per
# line, to $BATS_TEST_TMPDIR/jactionlint.log and then runs the real one. Called once per test: a
# second call would find the recorder itself and wrap it in a loop.
record_jactionlint() {
  local real bin="${BATS_TEST_TMPDIR:?}/bin"
  [[ ! -e "${bin}/jactionlint" ]] || fail "record_jactionlint: called twice"
  real="$(command -v jactionlint)" || fail "jactionlint is missing"
  mkdir -p "${bin}"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >>%q\nexec %q "$@"\n' \
    "${BATS_TEST_TMPDIR}/jactionlint.log" "${real}" >"${bin}/jactionlint"
  chmod +x "${bin}/jactionlint"
  PATH="${bin}:${PATH}"
}

# bats test_tags=TMPL-004,TMPL-020,network,slow
@test "TMPL-004: a project set up from each language's template passes its scripts/check" {
  local l p
  record_jactionlint
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    run "${p}/scripts/check"
    ((status == 0)) || fail "${l}: scripts/check failed: ${output}"
  done
}

# bats test_tags=TMPL-020,TMPL-019,network,slow
@test "TMPL-020: scripts/check runs jactionlint offline with the pedantic profile, strict" {
  local l p call
  record_jactionlint
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    rm -f "${BATS_TEST_TMPDIR}/jactionlint.log"
    run "${p}/scripts/check"
    ((status == 0)) || fail "${l}: scripts/check failed: ${output}"
    [[ -s "${BATS_TEST_TMPDIR}/jactionlint.log" ]] || fail "${l}: jactionlint did not run"
    while IFS= read -r call; do
      [[ " ${call} " == *" --no-online "* && " ${call} " == *" --profile pedantic "*
        && " ${call} " == *" --strict-exit "* && " ${call} " != *" --online"[\ =]* ]] \
        || fail "${l}: jactionlint ${call}"
    done <"${BATS_TEST_TMPDIR}/jactionlint.log"
  done
}

# bats test_tags=TMPL-020,network,slow
@test "TMPL-020: scripts/check fails in a repository without workflows" {
  local l p
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    rm -r "${p}/.github/workflows"
    run "${p}/scripts/check"
    ((status != 0)) || fail "${l}: scripts/check passed without workflows: ${output}"
  done
}

# bats test_tags=TMPL-002,network,slow
@test "TMPL-002: a second run of setup-project.sh changes nothing" {
  local l p changed
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    setup_project "${l}" "${p}" >/dev/null 2>&1 || fail "${l}: the second setup failed"
    changed="$(git -C "${p}" status --porcelain)"
    [[ -z "${changed}" ]] || fail "${l}: the second setup changed: ${changed}"
  done
}

# bats test_tags=TMPL-002,network,slow
@test "TMPL-002: the Rust setup adds publish = false right under [package]" {
  local p next
  p="$(project rust)"
  next="$(awk 'found { print; exit } $0 == "[package]" { found = 1 }' "${p}/Cargo.toml")"
  [[ "${next}" == "publish = false # delete to publish on crates.io" ]] \
    || fail "the line after [package] is '${next}'"
}

# bats test_tags=TMPL-015,network,slow
@test "TMPL-015: setup-project.sh creates no mise.toml" {
  local l p found
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    found="$(find "${p}" \( -name .git -o -name node_modules -o -name .venv -o -name target \) \
      -prune -o \( -name 'mise.toml' -o -name '.mise.toml' -o -name 'mise.local.toml' \
      -o -name '.mise.local.toml' -o -path '*/.config/mise' \) -print)"
    [[ -z "${found}" ]] || fail "${l}: ${found}"
  done
}

# bats test_tags=TMPL-022,network,slow
@test "TMPL-022: setup-project.sh copies common/jactionlint.yaml to .github/jactionlint.yaml" {
  local l p
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    cmp "${TEMPLATES}/common/jactionlint.yaml" "${p}/.github/jactionlint.yaml" \
      || fail "${l}: .github/jactionlint.yaml differs from common/jactionlint.yaml"
  done
}

# bats test_tags=TMPL-006,network,slow
@test "TMPL-006: scripts/check fails loudly, naming it, when a project config is missing" {
  local l p case what remove
  # <language>|<what the message names>|<command run in the project that removes it>
  local -a cases=(
    'python|ruff|awk "/^# From dev-templates\/python\/ruff.toml/{s=1} /^# From dev-templates\/python\/ty.toml/{s=0} !s" pyproject.toml >x && mv x pyproject.toml'
    'python|ty|awk "/^# From dev-templates\/python\/ty.toml/{s=1} !s" pyproject.toml >x && mv x pyproject.toml'
    'rust|rustfmt.toml|rm rustfmt.toml'
    'rust|clippy.toml|rm clippy.toml'
    'rust|deny.toml|rm deny.toml'
    'typescript|.oxfmtrc.json|rm .oxfmtrc.json'
    'typescript|.oxlintrc.json|rm .oxlintrc.json'
    'typescript|tsconfig.json|rm tsconfig.json'
    'any|.shellcheckrc|rm .shellcheckrc'
  )
  for case in "${cases[@]}"; do
    IFS='|' read -r l what remove <<<"${case}"
    [[ "${l}" != any ]] || l=python
    p="$(project "${l}")"
    (cd "${p}" && bash -c "${remove}") || fail "${l}: '${remove}' failed"
    run "${p}/scripts/check"
    ((status != 0)) || fail "${l}: scripts/check passed without ${what}"
    [[ "${output}" == *"${what}"* ]] || fail "${l}: no ${what} in: ${output}"
  done
}

# bats test_tags=TMPL-006,network,slow
@test "TMPL-006: scripts/check fails loudly when a pinned tool is missing from the project" {
  local p
  p="$(project python)"
  (cd "${p}" && uv remove -q --dev ty) || fail "python: uv remove failed"
  run "${p}/scripts/check"
  ((status != 0)) || fail "python: scripts/check passed without ty"
  [[ "${output}" == *"ty is not a dev dependency"* ]] || fail "python: ${output}"
  p="$(project typescript)"
  (cd "${p}" && pnpm remove --silent oxlint) || fail "typescript: pnpm remove failed"
  run "${p}/scripts/check"
  ((status != 0)) || fail "typescript: scripts/check passed without oxlint"
  [[ "${output}" == *"oxlint is not in node_modules/.bin"* ]] || fail "typescript: ${output}"
}

# bats test_tags=TMPL-018,network,slow
@test "TMPL-018: scripts/check fails on a finding of a rule that is off by default" {
  local l p f code rule
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    f="${p}/$(code_file "${l}")"
    # ruff T201 (off by default), clippy print_stdout (restriction, picked; a warning) and
    # oxlint eqeqeq (pedantic, on through the categories).
    case "${l}" in
      python)
        rule=T201
        code=$'\n\ndef shout() -> None:\n    """Print."""\n    print("x")\n'
        ;;
      rust)
        rule=print_stdout
        code=$'\n/// Prints.\npub fn shout() {\n    println!("x");\n}\n'
        ;;
      typescript)
        rule=eqeqeq
        code=$'\n/**\n * Compares loosely.\n * @param a - A value.\n * @returns Whether a is one.\n */\n'
        code+=$'export function isOne(a: number): boolean {\n  return a == 1;\n}\n'
        ;;
      *) fail "unknown language ${l}" ;;
    esac
    printf '%s' "${code}" >>"${f}"
    run "${p}/scripts/check"
    ((status != 0)) || fail "${l}: scripts/check passed with a ${rule} finding: ${output}"
    [[ "${output}" == *"${rule}"* ]] || fail "${l}: ${rule} was not the finding: ${output}"
  done
}

# bats test_tags=TMPL-018,network,slow
@test "TMPL-018: scripts/check fails on unformatted code and leaves it as it is" {
  local l p f name
  local -r before="${BATS_TEST_TMPDIR:?}/before"
  for l in "${LANGUAGES[@]}"; do
    p="$(project "${l}")"
    f="${p}/$(code_file "${l}")"
    # Not `sed -i`, whose BSD form needs a suffix (D-086).
    sed 's/2 \* n/2*n/' "${f}" >"${before}"
    cp "${before}" "${f}"
    run "${p}/scripts/check"
    ((status != 0)) || fail "${l}: scripts/check passed unformatted code"
    name="$(code_file "${l}")"
    cmp -s "${before}" "${f}" || fail "${l}: scripts/check changed ${name}"
  done
}

# bats test_tags=TMPL-002,TMPL-004,network,slow
@test "TMPL-002: a mixed repository keeps its .claude/settings.json entries and passes its check" {
  local p="${BATS_TEST_TMPDIR}/mixed" own l settings changed
  own='{"type":"command","command":"echo own"}'
  new_project python "${p}" || fail "creating the project failed"
  (cd "${p}" && pnpm init >/dev/null) || fail "pnpm init failed"
  mkdir -p "${p}/.claude"
  jq -n --argjson own "${own}" \
    '{permissions: {deny: ["Read(./secret)"]}, hooks: {Stop: [{hooks: [$own]}]}}' \
    >"${p}/.claude/settings.json"
  for l in python typescript; do
    setup_project "${l}" "${p}" >/dev/null 2>&1 || fail "${l}: setup-project.sh failed"
    (cd "${p}" && write_code "${l}") || return 1
  done
  jq -e --argjson own "${own}" '.permissions.deny == ["Read(./secret)"]
    and any(.hooks.Stop[].hooks[]; . == $own)' "${p}/.claude/settings.json" >/dev/null \
    || {
      settings="$(cat "${p}/.claude/settings.json")"
      fail "the project's own settings are gone: ${settings}"
    }
  for l in python typescript; do
    jq -e -s '.[0].hooks as $have | .[1].hooks | to_entries
      | all(.key as $k | .value | all(. as $x | $have[$k] | any(. == $x)))' \
      "${p}/.claude/settings.json" "${TEMPLATES}/${l}/claude/settings.json" >/dev/null \
      || fail "${l}: a hook entry of the template is missing"
    [[ -d "${p}/scripts/${l}" ]] || fail "${l}: no scripts/${l}"
  done
  commit_all "${p}" setup >/dev/null || fail "committing the setup failed"
  for l in python typescript; do
    setup_project "${l}" "${p}" >/dev/null 2>&1 || fail "${l}: the second setup failed"
  done
  changed="$(git -C "${p}" status --porcelain)"
  [[ -z "${changed}" ]] || fail "the second setup changed: ${changed}"
  run "${p}/scripts/check"
  ((status == 0)) || fail "scripts/check failed: ${output}"
}
