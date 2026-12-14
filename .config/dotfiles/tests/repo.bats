#!/usr/bin/env bats
# Tests of spec/repo.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.

load helpers

# Prints a temporary worktree of HEAD that holds this checkout's `check` and helpers, whose
# git.md has no Check: lines, so that only the test planted by plant_test decides the result.
check_worktree() {
  local w
  w="$(temp_worktree)" || return 1
  mkdir -p "${w}/.config/dotfiles/tests"
  cp .config/dotfiles/check "${w}/.config/dotfiles/check"
  cp .config/dotfiles/tests/helpers.bash "${w}/.config/dotfiles/tests/helpers.bash"
  sed -i '/^ *Check/d' "${w}/.config/dotfiles/spec/git.md"
  printf '%s\n' "${w}"
}

# plant_test <worktree> <body>: writes tests/git.bats with one test GIT-001 of that body.
plant_test() {
  printf 'load helpers\n\n# bats test_tags=GIT-001\n@test "GIT-001: planted" {\n  %s\n}\n' \
    "$2" >"$1/.config/dotfiles/tests/git.bats"
}

# bats test_tags=REPO-042
@test "REPO-042: test files are named after spec files and tag and name the rules they test" {
  local f name base spec rules list tname tags id ids bad=0 ok
  for f in .config/dotfiles/tests/*; do
    name="${f##*/}"
    [[ "${name}" != helpers.bash ]] || continue
    base="${name%.bats}"
    spec=".config/dotfiles/spec/${base}.md"
    if [[ "${name}" != *.bats || "${base}" == README || ! -f "${spec}" ]]; then
      echo "${f}: not named after a spec file"
      bad=1
      continue
    fi
    rules="$(sed -nE 's/^- \*\*([A-Z]+-[0-9]{3})\*\*.*/\1/p' "${spec}")"
    rules=" ${rules//$'\n'/ } "
    list="$(awk '
      /^# bats test_tags=/ { t = t (t == "" ? "" : ",") substr($0, 18); next }
      /^@test / { n = $0; sub(/^@test "/, "", n); sub(/" *\{ *$/, "", n)
        print n "\t" t; t = ""; next }
      { t = "" }' "${f}")"
    while IFS=$'\t' read -r tname tags; do
      [[ -n "${tname}" ]] || continue
      ids=()
      IFS=, read -r -a tags <<<"${tags}"
      for id in "${tags[@]}"; do
        [[ "${id}" =~ ^[A-Z]+-[0-9]{3}$ ]] || continue
        ids+=("${id}")
        [[ "${rules}" == *" ${id} "* ]] || {
          echo "${f}: \"${tname}\": ${id} is no rule of ${spec}"
          bad=1
        }
      done
      if ((${#ids[@]} == 0)); then
        echo "${f}: \"${tname}\" has no rule-ID tag"
        bad=1
        continue
      fi
      ok=0
      for id in "${ids[@]}"; do
        [[ "${tname}" != "${id}: "* ]] || ok=1
      done
      ((ok)) || {
        echo "${f}: \"${tname}\" does not start with one of its rule IDs (${ids[*]})"
        bad=1
      }
    done <<<"${list}"
  done
  ((! bad))
}

# bats test_tags=REPO-010
@test "REPO-010: check runs the named spec's tests and passes when they pass" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" true
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"ok 1 GIT-001: planted"* ]]
}

# bats test_tags=REPO-010
@test "REPO-010: check fails when a test fails, and names it" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" false
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == *"not ok 1 GIT-001: planted"* ]]
}

# bats test_tags=REPO-010
@test "REPO-010: check exits 3 when a live test was not run outside \$HOME" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" require_live
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 3 ]]
}

# bats test_tags=REPO-010
@test "REPO-010: check exits 2 without bats, and --no-checks runs no test" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" false
  PATH=/usr/bin:/bin run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 2 ]]
  run "${w}/.config/dotfiles/check" --no-checks git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
}

# bats test_tags=REPO-043
@test "REPO-043: teardown removes the worktrees temp_worktree added" {
  local w made path
  w="$(check_worktree)"
  made="${BATS_TEST_TMPDIR:?}/made"
  plant_test "${w}" "temp_worktree >'${made}'; test -d \"\$(cat '${made}')\""
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  path="$(<"${made}")"
  [[ -n "${path}" ]]
  [[ ! -e "${path}" ]]
  run dotfiles_git worktree list --porcelain
  [[ "${output}" != *"${path}"* ]]
}

# bats test_tags=REPO-043
@test "REPO-043: tests start in the root, and helpers give the root and its git command" {
  local top
  [[ "${PWD}" == "${DOTFILES_ROOT:?}" ]]
  [[ -x "${DOTFILES_ROOT}/.config/dotfiles/check" ]]
  top="$(dotfiles_git rev-parse --show-toplevel)"
  [[ "${top}" == "${DOTFILES_ROOT}" ]]
  # $DOTFILES_GIT is the same command as a string, for bash -c like the Check: lines.
  top="$(bash -c "${DOTFILES_GIT:?} rev-parse --show-toplevel")"
  [[ "${top}" == "${DOTFILES_ROOT}" ]]
}
