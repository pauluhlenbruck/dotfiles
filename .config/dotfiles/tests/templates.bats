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
