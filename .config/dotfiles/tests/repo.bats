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

# header_items <file> <key>: prints the backticked items of the header line "<key>: `a`, `b`",
# one per line; nothing when the file has no such line.
header_items() {
  local line
  line="$(grep -m1 "^$2:" "$1")" || return 0
  while [[ "${line}" =~ \`([^\`]*)\`(.*) ]]; do
    printf '%s\n' "${BASH_REMATCH[1]}"
    line="${BASH_REMATCH[2]}"
  done
}

# Prints the tombstones of decisions.md as "<id> <successor>", the successor `-` for
# `Withdrawn.`. A tombstone is a heading followed only by `Superseded by D-NNN.` or
# `Withdrawn.`; an entry with more lines is live, whatever its first line says.
tombstones() {
  awk '
    function flush() { if (id != "" && n == 1 && t != "") print id, t }
    /^## D-[0-9][0-9][0-9] / { flush(); id = $2; n = 0; t = ""; next }
    id != "" && NF { n++; t = ""
      if ($0 ~ /^Superseded by D-[0-9][0-9][0-9]\.$/) t = substr($3, 1, 5)
      else if ($0 == "Withdrawn.") t = "-" }
    END { flush() }' .config/dotfiles/decisions.md
}

# bats test_tags=REPO-008
@test "REPO-008: every tracked file is in exactly one Scope, and every Scope glob matches" {
  local spec name glob path matched lines bad=0
  local -a tracked globs own
  local -A owners=()
  lines="$(dotfiles_git ls-files)"
  mapfile -t tracked <<<"${lines}"
  ((${#tracked[@]} > 1))
  for spec in .config/dotfiles/spec/*.md; do
    [[ "${spec##*/}" != README.md ]] || continue
    name="${spec##*/}"
    lines="$(header_items "${spec}" Scope)"
    globs=()
    [[ -z "${lines}" ]] || mapfile -t globs <<<"${lines}"
    if ((${#globs[@]} == 0)); then
      echo "scope: ${name} has no Scope line"
      bad=1
    fi
    for glob in "${globs[@]}"; do
      matched=0
      for path in "${tracked[@]}"; do
        # shellcheck disable=SC2053 # ${glob} is a pattern on purpose
        if [[ "${path}" == ${glob} ]]; then
          matched=1
          owners["${path}"]+="${name} "
        fi
      done
      if ((! matched)); then
        echo "scope: ${name}: ${glob} matches no tracked file"
        bad=1
      fi
    done
  done
  for path in "${tracked[@]}"; do
    read -r -a own <<<"${owners[${path}]:-}"
    if ((${#own[@]} == 0)); then
      echo "scope: ${path} is in no Scope"
      bad=1
    elif ((${#own[@]} > 1)); then
      echo "scope: ${path} is in several Scopes: ${own[*]}"
      bad=1
    fi
  done
  ((! bad))
}

# bats test_tags=REPO-009
@test "REPO-009: rule IDs are unique across the spec and use their file's Prefix" {
  local spec name prefix id lines bad=0
  local -a ids
  local -A seen=()
  for spec in .config/dotfiles/spec/*.md; do
    [[ "${spec##*/}" != README.md ]] || continue
    name="${spec##*/}"
    prefix="$(header_items "${spec}" Prefix)"
    if [[ -z "${prefix}" ]]; then
      echo "ids: ${name} has no Prefix line"
      bad=1
    fi
    lines="$(sed -nE 's/^- \*\*([A-Z]+-[0-9]{3})\*\*.*/\1/p' "${spec}")"
    ids=()
    [[ -z "${lines}" ]] || mapfile -t ids <<<"${lines}"
    for id in "${ids[@]}"; do
      if [[ "${id%-*}" != "${prefix}" ]]; then
        echo "ids: ${id} in ${name} does not use Prefix ${prefix}"
        bad=1
      fi
      if [[ -n "${seen[${id}]:-}" ]]; then
        echo "ids: ${id} in ${name} also in ${seen[${id}]}"
        bad=1
      fi
      seen["${id}"]="${name}"
    done
  done
  ((! bad))
}

# bats test_tags=REPO-009
@test "REPO-009: decision IDs are unique in decisions.md" {
  local lines
  local -a dups
  # Each ID that heads a second entry, once.
  lines="$(awk '/^## D-[0-9][0-9][0-9] / && n[$2]++ == 1 { print $2 }' \
    .config/dotfiles/decisions.md)"
  [[ -n "${lines}" ]] || return 0
  mapfile -t dups <<<"${lines}"
  printf 'ids: %s is in decisions.md more than once\n' "${dups[@]}"
  false
}

# bats test_tags=REPO-009
@test "REPO-009: every (→ D-NNN) names a live entry, and a tombstone a live successor" {
  local spec name id successor ref lines bad=0
  local -a refs
  local -A tombs=()
  local -r decisions=.config/dotfiles/decisions.md
  lines="$(tombstones)"
  [[ -z "${lines}" ]] || while read -r id successor; do
    tombs["${id}"]="${successor}"
  done <<<"${lines}"
  for id in "${!tombs[@]}"; do
    successor="${tombs[${id}]}"
    [[ "${successor}" != - ]] || continue
    if ! grep -q "^## ${successor} " "${decisions}"; then
      echo "decisions: ${id} is superseded by ${successor}, which is not in decisions.md"
      bad=1
    elif [[ -n "${tombs[${successor}]+set}" ]]; then
      echo "decisions: ${id} is superseded by ${successor}, which is a tombstone"
      bad=1
    fi
  done
  for spec in .config/dotfiles/spec/*.md; do
    [[ "${spec##*/}" != README.md ]] || continue
    name="${spec##*/}"
    # Every D-NNN on a line with an arrow, once.
    lines="$(awk '/→/ { while (match($0, /D-[0-9][0-9][0-9]/)) {
      d = substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH)
      if (!seen[d]++) print d } }' "${spec}")"
    refs=()
    [[ -z "${lines}" ]] || mapfile -t refs <<<"${lines}"
    for ref in "${refs[@]}"; do
      if ! grep -q "^## ${ref} " "${decisions}"; then
        echo "decisions: ${ref} (in ${name}) is not in decisions.md"
        bad=1
      elif [[ -n "${tombs[${ref}]+set}" ]]; then
        echo "decisions: ${ref} (in ${name}) is a tombstone; link the entry that holds"
        bad=1
      fi
    done
  done
  ((! bad))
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
@test "REPO-010: check exits 2 without bats, on an unknown spec and on an unknown option" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" false
  PATH=/usr/bin:/bin run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 2 ]]
  run "${w}/.config/dotfiles/check" no-such-spec
  echo "${output}"
  [[ "${status}" -eq 2 ]]
  run "${w}/.config/dotfiles/check" --no-checks git
  echo "${output}"
  [[ "${status}" -eq 2 ]]
}

# bats test_tags=REPO-010
@test "REPO-010: check <spec> runs no other spec's tests" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" true
  printf '# bats test_tags=MUX-002\n@test "MUX-002: planted" {\n  false\n}\n' \
    >"${w}/.config/dotfiles/tests/multiplexers.bats"
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" != *"MUX-002"* ]]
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

# bats test_tags=REPO-044
@test "REPO-044: no tracked text file has a conflict marker line" {
  # git grep reads the tracked files of the work tree; -I skips binary files. Exit 1 means no
  # match; any other exit fails the test, and bats prints the matching lines.
  run -1 dotfiles_git grep -I -n -E '^(<{7}|[|]{7}|>{7})( |$)|^={7}$'
}
