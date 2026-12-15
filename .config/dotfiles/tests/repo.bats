#!/usr/bin/env bats
# Tests of spec/repo.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# A test without require_live reads the checkout's own tracked files, so a worktree tests its
# branch. A live test reads the bare repo's config, $HOME's checkout or GitHub's settings.
# Workflows are read with yq, never grepped (D-071).

load helpers

readonly CHECK_YML=.github/workflows/check.yml
readonly FRESH_YML=.github/workflows/fresh.yml
readonly GITHUB_REPO=repos/pauluhlenbruck/dotfiles
# The status checks REPO-030's ruleset requires, all from GitHub Actions (integration 15368).
# REPO-035's test checks that every install job of fresh.yml is among them.
readonly REQUIRED_CHECKS=(check templates 'install (archlinux:latest)' 'install (debian:latest)'
  'install (fedora:latest)' 'install (macos-latest)' 'install (ubuntu:latest)')
readonly ACTIONS_INTEGRATION=15368

# fail <message>: prints the message and fails.
fail() {
  echo "$1"
  return 1
}

# none_tracked [-v] <ERE> [<pathspec>...]: fails, naming them, when tracked paths match the ERE
# (with -v: do not match it).
none_tracked() {
  local -a invert=()
  local ere lines found rc=0
  [[ "$1" != -v ]] || {
    invert=(-v)
    shift
  }
  ere="$1"
  shift
  lines="$(dotfiles_git ls-files -- "$@")"
  found="$(grep "${invert[@]}" -E "${ere}" <<<"${lines}")" || rc=$?
  case "${rc}" in
    0) fail "tracked: ${found//$'\n'/, }" ;;
    1) ;;
    *) fail "grep exited ${rc}" ;;
  esac
}

# step_script <job> <step id> [<workflow>]: prints the run script of that step of the workflow,
# check.yml by default.
step_script() {
  local script wf="${3:-${CHECK_YML}}"
  script="$(yq -e ".jobs.$1.steps[] | select(.id == \"$2\") | .run" "${wf}")" \
    || fail "${wf}: job $1 has no step $2 with a run script"
  printf '%s\n' "${script}"
}

# stand_in_check <root> <exit code> <line>...: writes a stand-in <root>/.config/dotfiles/check
# that records its arguments in <root>/args, prints the lines and exits with that code.
stand_in_check() {
  local -r root="$1" rc="$2"
  shift 2
  mkdir -p "${root}/.config/dotfiles"
  {
    printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >%q\n' "${root}/args"
    printf 'printf "%%s\\n"'
    printf ' %q' "$@"
    printf '\nexit %d\n' "${rc}"
  } >"${root}/.config/dotfiles/check"
  chmod +x "${root}/.config/dotfiles/check"
}

# commit_in <repo> <message>: commits everything in a throwaway repository, without the user's
# hooks or signing.
commit_in() {
  git -C "$1" add -A
  git -C "$1" -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false \
    -c core.hooksPath=/dev/null commit -q -m "$2"
}

# has_line <line>: true when $output has that whole line.
has_line() {
  [[ $'\n'"${output}"$'\n' == *$'\n'"$1"$'\n'* ]]
}

# Prints every call of shfmt, stylua and jactionlint in the bats tests and their helpers, one per
# line, from the name to the end of the command: a name in command
# position (line start, after ; & | ( ! or a backtick, after run [-N|!], then or do). Comment
# lines are skipped; a call continued on the next line shows only its first line. The names
# are written with a [] class so that this function's own source holds none of them. Word
# boundaries are classes too: BSD grep and sed have no \< or \> (D-086). A match takes in the
# character before run, then or do, and the separator that ends the command; sed drops both.
linter_calls() {
  local src found rc=0
  # The backticks are characters of the pattern.
  # shellcheck disable=SC2016
  local -r w='[^[:alnum:]_]' end='[;&|)`]' rest='[^;&|)`]'
  local -r call="(^|[;&|(!\`]|(^|${w})(run( -[0-9]+| !)?|then|do))[[:space:]]*(shf[m]t|styl[u]a|jactionlin[t])([^[:alnum:]_;&|)\`]${rest}*)?(${end}|\$)"
  src="$(grep -hvE '^[[:space:]]*#' .config/dotfiles/tests/*.bats .config/dotfiles/tests/helpers.bash)"
  found="$(grep -oE "${call}" <<<"${src}")" || rc=$?
  ((rc <= 1)) || return 1
  [[ -z "${found}" ]] \
    || sed -E "s/^(.*${w})?(shf[m]t|styl[u]a|jactionlin[t])(${w}|\$)/\2\3/; s/${end}\$//" <<<"${found}"
}

# Prints a temporary worktree of HEAD that holds this checkout's `check` and helpers, so that
# only the test planted by plant_test decides the result.
check_worktree() {
  local w
  w="$(temp_worktree)" || return 1
  mkdir -p "${w}/.config/dotfiles/tests"
  cp .config/dotfiles/check "${w}/.config/dotfiles/check"
  cp .config/dotfiles/tests/helpers.bash "${w}/.config/dotfiles/tests/helpers.bash"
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

# bats test_tags=REPO-001
@test "REPO-001: ~/.dotfiles is a bare repository" {
  require_live
  run -0 command git --git-dir="${HOME}/.dotfiles" config --get core.bare
  [[ "${output}" == true ]]
}

# bats test_tags=REPO-002
@test "REPO-002: the bare repo's excludesFile is the allowlist" {
  require_live
  run -0 dotfiles_git config --local --get core.excludesFile
  # shellcheck disable=SC2088 # the literal ~ is the value, expanded by git
  [[ "${output}" == '~/.config/dotfiles/gitignore' ]]
}

# bats test_tags=REPO-002
@test "REPO-002: status shows untracked files in what the allowlist opens" {
  require_live
  run dotfiles_git config --get status.showUntrackedFiles
  echo "${output}"
  [[ "${status}" -eq 1 || "${output}" == normal ]]
}

# bats test_tags=REPO-003
@test "REPO-003: no desktop or OS config is tracked" {
  none_tracked '^\.config/(hypr|omarchy|gtk-[0-9.]+|systemd|uwsm|walker|waybar)/'
}

# bats test_tags=REPO-004
@test "REPO-004: no *.local file is tracked" {
  none_tracked '\.local(\.[a-z]+)?$'
}

# bats test_tags=REPO-004
@test "REPO-004: each machine-local file exists, is ignored and is untracked" {
  require_live
  local f
  for f in .bashrc.local .config/git/config.local .config/claude/AGENTS.local.md \
    .config/mise/config.local.toml; do
    echo "${f}"
    [[ -f "${f}" ]]
    dotfiles_git check-ignore -q --no-index -- "${f}"
    run dotfiles_git ls-files --error-unmatch -- "${f}"
    [[ "${status}" -ne 0 ]]
  done
}

# bats test_tags=REPO-005
@test "REPO-005: gitleaks finds no secret in the history" {
  GIT_DIR="${DOTFILES_GIT_DIR:?}" GIT_WORK_TREE=. \
    gitleaks git --redact --no-banner --log-level warn .
}

# bats test_tags=REPO-006
@test "REPO-006: tracked Markdown is documentation or agent input" {
  none_tracked -v '^\.github/README\.md$|^\.config/dotfiles/|(^|/)(AGENTS|CLAUDE|SKILL)\.md$' \
    '*.md'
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

# bats test_tags=REPO-042
@test "REPO-042: every test that calls the GitHub API is tagged network" {
  # A test's tags are the test_tags lines right above it; its body ends at the first line `}`.
  # The pattern is written [ ] so that this test does not match itself.
  # shellcheck disable=SC2016 # the $0 belongs to awk
  run -0 awk '
    /^# bats test_tags=/ { t = t "," substr($0, 18); next }
    /^@test / { n = $0; tags = t ","; t = ""; net = 0; next }
    { t = "" }
    n != "" && /(^|[^[:alnum:]_-])gh[ ]+api /  { net = 1 }
    n != "" && /^}/ {
      if (net && tags !~ /,network,/) print FILENAME ": " n
      n = ""
    }' .config/dotfiles/tests/*.bats
  [[ -z "${output}" ]] || fail "not tagged network: ${output}"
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
@test "REPO-010: check fails when bats prints a warning, and names it" {
  local w
  w="$(check_worktree)"
  # Without `load helpers`, so no bats_require_minimum_version: `run -0` warns BW02.
  printf '# bats test_tags=GIT-001\n@test "GIT-001: planted" {\n  run -0 true\n}\n' \
    >"${w}/.config/dotfiles/tests/git.bats"
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == *"ok 1 GIT-001: planted"* ]]
  [[ "${output}" == *"FAIL  bats: 1 warning(s): BW02"* ]]
  [[ "${output}" == *"BW02: Using flags on \`run\`"* ]]
}

# bats test_tags=REPO-010
@test "REPO-010: check exits 0 when a live test skips outside \$HOME" {
  local w
  w="$(check_worktree)"
  plant_test "${w}" require_live
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  has_line 'ok 1 GIT-001: planted # skip live'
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
  run "${w}/.config/dotfiles/check" --no-such-option git
  echo "${output}"
  [[ "${status}" -eq 2 ]]
  run "${w}/.config/dotfiles/check" git --exclude
  echo "${output}"
  [[ "${status}" -eq 2 ]]
}

# bats test_tags=REPO-010
@test "REPO-010: check leaves out network and slow tests, counts them, and runs them on request" {
  local w
  w="$(check_worktree)"
  {
    printf 'load helpers\n\n'
    printf '# bats test_tags=GIT-001\n@test "GIT-001: plain" {\n  true\n}\n\n'
    printf '# bats test_tags=GIT-001,slow\n@test "GIT-001: slow" {\n  true\n}\n\n'
    printf '# bats test_tags=GIT-001,network\n@test "GIT-001: network" {\n  true\n}\n\n'
    printf '# bats test_tags=GIT-001,network,slow\n@test "GIT-001: both" {\n  false\n}\n'
  } >"${w}/.config/dotfiles/tests/git.bats"
  run "${w}/.config/dotfiles/check" git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"ok 1 GIT-001: plain"* && "${output}" != *"GIT-001: slow"* ]]
  [[ "${output}" == *"left out 3 test(s) tagged network or slow"* ]]
  run "${w}/.config/dotfiles/check" --slow git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"GIT-001: slow"* && "${output}" != *"GIT-001: network"* ]]
  [[ "${output}" == *"left out 2 test(s)"* ]]
  run "${w}/.config/dotfiles/check" --network git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"GIT-001: network"* && "${output}" != *"GIT-001: slow"* ]]
  run "${w}/.config/dotfiles/check" --network --slow git
  echo "${output}"
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == *"not ok 4 GIT-001: both"* && "${output}" != *"left out"* ]]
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

# bats test_tags=REPO-010
@test "REPO-010: check --exclude leaves out the tests with that tag and counts them" {
  local w
  w="$(check_worktree)"
  {
    printf 'load helpers\n\n'
    printf '# bats test_tags=GIT-001\n@test "GIT-001: kept" {\n  true\n}\n\n'
    printf '# bats test_tags=GIT-002\n@test "GIT-002: left out" {\n  false\n}\n\n'
    printf '# bats test_tags=GIT-003\n@test "GIT-003: also left out" {\n  false\n}\n'
  } >"${w}/.config/dotfiles/tests/git.bats"
  run "${w}/.config/dotfiles/check" --exclude GIT-002 git
  echo "${output}"
  [[ "${status}" -eq 1 ]]
  [[ "${output}" != *"GIT-002"* && "${output}" == *"not ok 2 GIT-003: also left out"* ]]
  [[ "${output}" == *"left out 1 test(s)"* ]]
  run "${w}/.config/dotfiles/check" --exclude GIT-002 --exclude GIT-003 git
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"ok 1 GIT-001: kept"* && "${output}" == *"left out 2 test(s)"* ]]
}

# signal_check <worktree> <signal>: starts the worktree's `check git` in a process group of its
# own, as a terminal runs a foreground job, waits until its planted test has added a worktree,
# sends <signal> to the whole group, and fails unless, once check has ended, the worktree is
# gone from disk and from the git dir. Job control (`set -m`) gives the job a process group of
# its own and keeps the SIGINT that a background job of a non-interactive shell would ignore;
# macOS has neither setsid nor `env --default-signal` (D-086).
signal_check() {
  local -r w="$1" sig="$2" made="${BATS_TEST_TMPDIR:?}/made.$2"
  local pid i path
  plant_test "${w}" "temp_worktree >'${made}.tmp'; mv '${made}.tmp' '${made}'; sleep 60"
  set -m
  "${w}/.config/dotfiles/check" git >"${BATS_TEST_TMPDIR:?}/out.${sig}" 2>&1 &
  pid=$!
  set +m
  for ((i = 0; i < 300; i++)); do
    [[ ! -s "${made}" ]] || break
    sleep 0.1
  done
  [[ -s "${made}" ]] || {
    kill -KILL -- "-${pid}"
    fail "${sig}: the planted test added no worktree"
  }
  kill "-${sig}" -- "-${pid}"
  wait "${pid}" || true
  cat "${BATS_TEST_TMPDIR:?}/out.${sig}"
  path="$(<"${made}")"
  [[ ! -e "${path}" ]] || fail "${sig}: ${path} is still there"
  run dotfiles_git worktree list --porcelain
  [[ "${output}" != *"${path}"* ]] || fail "${sig}: ${path} is still registered"
}

# bats test_tags=REPO-010
@test "REPO-010: check removes its run's worktrees when it gets SIGINT, SIGHUP or SIGTERM" {
  local w
  w="$(check_worktree)"
  signal_check "${w}" INT
  signal_check "${w}" HUP
  signal_check "${w}" TERM
}

# bats test_tags=REPO-012
@test "REPO-012: the bare repo's hooksPath is the dotfiles' hooks, the global config sets none" {
  require_live
  run -0 dotfiles_git config --local --get core.hooksPath
  # shellcheck disable=SC2088 # the literal ~ is the value, expanded by git
  [[ "${output}" == '~/.config/dotfiles/hooks' ]]
  run -1 git config --file .config/git/config --get core.hooksPath
}

# bats test_tags=REPO-014
@test "REPO-014: the dotfiles' scripts pass shellcheck and shfmt" {
  local -a files=(.config/dotfiles/hooks/* .config/dotfiles/check .config/dotfiles/try
    .config/dotfiles/worktree .config/dotfiles/worktree-test .config/dotfiles/upgrade
    .config/dotfiles/tests/*.bats .config/dotfiles/tests/helpers.bash)
  shellcheck --rcfile .config/dotfiles/.shellcheckrc "${files[@]}"
  shfmt -i 2 -ci -bn -d "${files[@]}"
}

# bats test_tags=REPO-015
@test "REPO-015: there is no diagram folder and no diagram file is tracked" {
  [[ ! -e .config/dotfiles/diagrams ]]
  none_tracked '\.([dD]2|[sS][vV][gG]|[pP][nN][gG]|[mM][mM][dD]|[dD][oO][tT])$'
}

# bats test_tags=REPO-016
@test "REPO-016: the allowlist ignores *.local and *.local.* everywhere" {
  grep -qxF '*.local' .config/dotfiles/gitignore
  grep -qxF '*.local.*' .config/dotfiles/gitignore
}

# bats test_tags=REPO-016
@test "REPO-016: the first rule of every tracked .gitignore is *" {
  local f first lines bad=0
  local -a files
  lines="$(dotfiles_git ls-files -- '.gitignore' '*/.gitignore')"
  [[ -n "${lines}" ]] || return 0
  mapfile -t files <<<"${lines}"
  for f in "${files[@]}"; do
    first="$(grep -m 1 -vE '^[[:space:]]*(#|$)' "${f}")" || first=""
    [[ "${first}" == '*' ]] || {
      echo "${f}: first rule is not *"
      bad=1
    }
  done
  ((! bad))
}

# bats test_tags=REPO-017
@test "REPO-017: no tracked file is ignored, and status lists no untracked file" {
  require_live
  run -0 dotfiles_git ls-files -ci --exclude-standard
  [[ -z "${output}" ]]
  run -0 dotfiles_git status --porcelain --untracked-files=normal
  [[ $'\n'"${output}" != *$'\n?? '* ]] || fail "untracked: ${output}"
}

# bats test_tags=REPO-018
@test "REPO-018: every block of the allowlist starts with a comment" {
  awk 'NF && !seen && !/^#/ { print FILENAME ":" FNR ": block does not start with a comment: " $0
      bad = 1 }
    { seen = NF > 0 }
    END { exit bad }' .config/dotfiles/gitignore
}

# bats test_tags=REPO-021
@test "REPO-021: the commit-msg hook rejects a message without an issue line and says what to add" {
  local -r hook=.config/dotfiles/hooks/commit-msg msg="${BATS_TEST_TMPDIR:?}/msg"
  printf 'x\n' >"${msg}"
  DOTFILES_NO_ISSUE='' run -1 "${hook}" "${msg}"
  echo "${output}"
  [[ "${output}" == *'"Closes DEV-N"'* && "${output}" == *'"Part of DEV-N"'* ]]
  DOTFILES_NO_ISSUE=1 run -0 "${hook}" "${msg}"
  printf 'x\n\nPart of DEV-1\n' >"${msg}"
  run -0 "${hook}" "${msg}"
  printf 'x\n\nCloses DEV-1\n' >"${msg}"
  run -0 "${hook}" "${msg}"
}

# bats test_tags=REPO-023
@test "REPO-023: \$HOME has main checked out" {
  require_live
  run -0 dotfiles_git symbolic-ref --short HEAD
  [[ "${output}" == main ]]
}

# bats test_tags=REPO-026
@test "REPO-026: try exits 2 in \$HOME" {
  HOME="${DOTFILES_ROOT:?}" run -2 .config/dotfiles/try bash -c true
}

# bats test_tags=REPO-026
@test "REPO-026: try bash runs a login shell with HOME set to the checkout" {
  local root mise_data
  root="$(pwd -P)"
  # Any $HOME but the checkout; the shell keeps the live mise's data.
  mise_data="${MISE_DATA_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/mise}"
  # shellcheck disable=SC2016 # $HOME is the started shell's
  HOME="${BATS_TEST_TMPDIR:?}" MISE_DATA_DIR="${mise_data}" \
    run --separate-stderr .config/dotfiles/try bash -c 'echo "$HOME"; shopt -q login_shell'
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${lines[-1]}" == "${root}" ]]
}

# bats test_tags=REPO-028
@test "REPO-028: worktree exits 2 on a usage error" {
  local -r w=.config/dotfiles/worktree
  [[ -x "${w}" ]]
  run -2 "${w}"
  run -2 "${w}" start
  run -2 "${w}" finish
  run -2 "${w}" start --no-agent
  run -2 "${w}" start --no-agent DEV-1
}

# bats test_tags=REPO-028
@test "REPO-028: worktree start and finish leave the state the rule names" {
  .config/dotfiles/worktree-test
}

# bats test_tags=REPO-029
@test "REPO-029: check.yml passes jactionlint's pedantic profile" {
  jactionlint --no-online --profile pedantic --strict-exit "${CHECK_YML}"
}

# bats test_tags=REPO-029
@test "REPO-029: check.yml runs on pull requests and pushes to main" {
  run -0 yq '.on | keys | sort | join(" ")' "${CHECK_YML}"
  [[ "${output}" == 'pull_request push' ]]
  run -0 yq '[.on[].branches[]] | join(" ")' "${CHECK_YML}"
  [[ "${output}" == 'main main' ]]
}

# bats test_tags=REPO-029
@test "REPO-029: the job check runs as check on Linux and as check (macos-26) on macOS" {
  run -0 yq '.jobs.check | [.name, .["runs-on"]] | join(" ")' "${CHECK_YML}"
  # shellcheck disable=SC2016 # ${{ }} is GitHub's syntax, not the shell's
  [[ "${output}" == '${{ matrix.name }} ${{ matrix.runner }}' ]]
  run -0 yq '.jobs.check.strategy.matrix.include[] | .name + "=" + .runner' "${CHECK_YML}"
  [[ "${output}" == $'check=ubuntu-26.04\ncheck (macos-26)=macos-26' ]]
  run -0 yq '.jobs.check.strategy["fail-fast"]' "${CHECK_YML}"
  [[ "${output}" == false ]]
  # On macOS, Homebrew installs the install's BREW_PACKAGES before mise runs: the step brew
  # passes those packages to brew install, and only there.
  local script stubs="${BATS_TEST_TMPDIR:?}/stubs"
  run -0 yq '.jobs.check.steps[] | select(.id == "brew") | .if' "${CHECK_YML}"
  [[ "${output}" == *"runner.os == 'macOS'"* ]]
  run -0 yq '[.jobs.check.steps[].id | select(.)] | join(" ")' "${CHECK_YML}"
  [[ "${output}" == 'core brew mise run jactionlint-online' ]]
  script="$(step_script check brew)"
  mkdir -p "${stubs}"
  printf '#!/bin/sh\nprintf "%%s\\n" "$*"\n' >"${stubs}/brew"
  chmod +x "${stubs}/brew"
  run -0 env PATH="${stubs}:${PATH}" bash --noprofile --norc -eo pipefail -c "${script}"
  local want
  sed '$d' .config/dotfiles/install >"${stubs}/install.sh"
  # shellcheck disable=SC2016 # expanded by sh, not here
  want="$(sh -c '. "$1" && printf "%s" "${BREW_PACKAGES}"' _ "${stubs}/install.sh")"
  [[ -n "${want}" && "${output}" == "install ${want}" ]]
  # The online jactionlint step runs in the Linux job only.
  run -0 yq '.jobs.check.steps[] | select(.id == "jactionlint-online") | .if' "${CHECK_YML}"
  [[ "${output}" == *"matrix.runner == 'ubuntu-26.04'"* ]]
}

# mise_from_config <job>: fails, saying why, unless the job's step core, run on the checkout's
# config.toml, gives its min_version and its core tools (MISE-017), and the job's step mise
# installs those tools from the lock file with that mise.
mise_from_config() {
  local out="${BATS_TEST_TMPDIR:?}/core.out" script want tools
  # shellcheck disable=SC2016 # ${{ }} is GitHub's syntax, not the shell's
  local version='${{ steps.core.outputs.version }}' \
    args='--locked ${{ steps.core.outputs.tools }}'
  script="$(JOB="$1" yq -e '.jobs[strenv(JOB)].steps[] | select(.id == "core") | .run' \
    "${CHECK_YML}")" || return 1
  : >"${out}"
  GITHUB_OUTPUT="${out}" MISE_GLOBAL_CONFIG_FILE=.config/mise/config.toml bash -c "${script}" \
    || return 1
  want="$(yq -p toml -oy '.min_version' .config/mise/config.toml)"
  [[ -n "${want}" && "${want}" != null ]] || return 1
  tools="$(core_tools)" || return 1
  [[ -n "${tools}" ]] || return 1
  tools="${tools//$'\n'/ }"
  printf 'version=%s\ntools=%s\n' "${want}" "${tools}" | diff - "${out}" || {
    echo "$1: the step core does not give config.toml's min_version and core tools"
    return 1
  }
  JOB="$1" version="${version}" args="${args}" yq -e '.jobs[strenv(JOB)].steps[]
    | select(.id == "mise") | (.with.version == strenv(version)
      and .with.install_args == strenv(args))' "${CHECK_YML}" >/dev/null || {
    echo "$1: the step mise does not install '${args}' with mise '${version}'"
    return 1
  }
}

# bats test_tags=REPO-029
@test "REPO-029: mise installs the core tools from the lock file at the config's min_version" {
  mise_from_config check
}

# bats test_tags=REPO-029
@test "REPO-029: the online jactionlint step uses the job's token and fails on a skipped lookup" {
  # shellcheck disable=SC2016 # ${{ }} is GitHub's syntax, not the shell's
  local token='${{ github.token }}'
  # yq's | binds tighter than and, hence the parentheses around the and chain (D-071).
  token="${token}" yq -e '.jobs.check.steps[] | select(.id == "jactionlint-online")
    | ((.env.GITHUB_TOKEN == strenv(token))
      and (.run | (test("--online=strict") and test("--online-token-env=GITHUB_TOKEN")
        and test("--strict-exit"))))' "${CHECK_YML}" >/dev/null
}

# bats test_tags=REPO-029
@test "REPO-029: the check step runs check, then its editor tests, and lists failed and live tests" {
  local script
  local -r root="${BATS_TEST_TMPDIR:?}/root" summary="${BATS_TEST_TMPDIR:?}/summary"
  script="$(step_script check run)"
  # A stand-in check that logs its arguments to <root>/args and answers the plain call (plain)
  # and the editor call (editor) with the lines of <root>/<call>.out and the code in
  # <root>/<call>.rc; any other call exits 99.
  mkdir -p "${root}/.config/dotfiles"
  cat >"${root}/.config/dotfiles/check" <<'STANDIN'
#!/usr/bin/env bash
root="$(cd "$(dirname "$0")/../.." && pwd)"
printf '%s\n' "$*" >>"${root}/args"
case "$*" in
  '') call=plain ;;
  '--network --slow editor') call=editor ;;
  *) exit 99 ;;
esac
cat "${root}/${call}.out"
exit "$(<"${root}/${call}.rc")"
STANDIN
  chmod +x "${root}/.config/dotfiles/check"
  # answer <call> <exit code> <line>...: sets what the stand-in answers to <call>.
  answer() {
    printf '%s\n' "$2" >"${root}/$1.rc"
    printf '%s\n' "${@:3}" >"${root}/$1.out"
  }
  # run_step <exit code>: runs the step, which must exit with that code after both calls.
  run_step() {
    : >"${summary}"
    : >"${root}/args"
    run -"$1" bash -c "cd '${root}' && RUNNER_TEMP='${BATS_TEST_TMPDIR:?}' \
      GITHUB_STEP_SUMMARY='${summary}' bash --noprofile --norc -eo pipefail -c \"\$1\"" _ \
      "${script}"
    [[ "$(<"${root}/args")" == $'\n--network --slow editor' ]]
  }
  answer plain 0 'ok 1 REPO-001: plain' 'ok 2 REPO-012: live # skip live' 'check: all clear'
  answer editor 0 'ok 1 NVIM-007: install' 'check: all clear'
  run_step 0
  grep -qx -- '- test: REPO-012: live' "${summary}"
  # shellcheck disable=SC2016 # the backticks are Markdown in the summary, not a command
  grep -qx -- '`check --network --slow editor` exited 0: check: all clear' "${summary}"
  run ! grep -qE 'REPO-001|NVIM-007' "${summary}"
  answer editor 1 'not ok 1 NVIM-007: broken' 'check: failed (exit 1)'
  run_step 1
  grep -qx -- '- test: NVIM-007: broken' "${summary}"
  answer plain 1 'not ok 1 REPO-001: broken' 'FAIL  bats: 1 warning(s): BW02' \
    'check: failed (exit 1)'
  answer editor 0 'check: all clear'
  run_step 1
  grep -qx -- '- test: REPO-001: broken' "${summary}"
  grep -qx -- '- bats: 1 warning(s): BW02' "${summary}"
  answer plain 3 'check: all clear'
  answer editor 1 'check: failed (exit 1)'
  run_step 3
}

# require_admin: fails, naming what is missing, unless gh is logged in and admin of the repository
# (REPO-030): GitHub shows a ruleset's fields only to admins.
require_admin() {
  gh auth status >/dev/null 2>&1 || fail "gh is not logged in: run gh auth login"
  local admin
  admin="$(gh api "${GITHUB_REPO}" --jq .permissions.admin)" \
    || fail "gh api ${GITHUB_REPO} failed: no network, or no access to the repository"
  [[ "${admin}" == true ]] || fail "gh's user is not an admin of ${GITHUB_REPO#repos/}"
}

# bats test_tags=REPO-030,network
@test "REPO-030: the ruleset main requires squash merges and the status checks, admins bypass" {
  require_live
  require_admin
  local id want ruleset
  id="$(gh api "${GITHUB_REPO}/rulesets" --jq '[.[] | select(.target == "branch")]
    | if length == 1 and .[0].name == "main" then .[0].id else empty end')"
  [[ -n "${id}" ]] || fail "not exactly one branch ruleset, named main"
  want="$(jq -nc --argjson app "${ACTIONS_INTEGRATION}" \
    '$ARGS.positional | map({context: ., integration_id: $app}) | sort_by(.context)' \
    --args "${REQUIRED_CHECKS[@]}")"
  ruleset="$(gh api "${GITHUB_REPO}/rulesets/${id}")"
  jq -e --argjson want "${want}" '
    .enforcement == "active"
    and .conditions.ref_name.include == ["~DEFAULT_BRANCH"]
    and .bypass_actors == [{"actor_id": 5, "actor_type": "RepositoryRole",
      "bypass_mode": "always"}]
    and any(.rules[]; .type == "pull_request"
      and .parameters.allowed_merge_methods == ["squash"])
    and any(.rules[]; .type == "required_status_checks"
      and .parameters.strict_required_status_checks_policy
      and (.parameters.required_status_checks | sort_by(.context)) == $want)' \
    <<<"${ruleset}" >/dev/null
}

# bats test_tags=REPO-030,network
@test "REPO-030: the repository offers Update branch on pull requests" {
  require_live
  require_admin
  run -0 gh api "${GITHUB_REPO}" --jq .allow_update_branch
  [[ "${output}" == true ]]
}

# bats test_tags=REPO-031
@test "REPO-031: shellcheck's config enables every optional check" {
  # The file only shellcheck parses (D-071).
  grep -qx 'enable=all' .config/dotfiles/.shellcheckrc
}

# bats test_tags=REPO-031
@test "REPO-031: every shfmt and stylua call in the tests only checks" {
  local calls call bad=0
  calls="$(linter_calls)"
  [[ "${calls}" =~ (^|$'\n')shf[m]t ]] || fail "no shfmt call found; is linter_calls broken?"
  while IFS= read -r call; do
    case "${call%% *}" in
      shf[m]t) [[ " ${call} " == *" -d "* ]] || {
        echo "not in check mode: ${call}"
        bad=1
      } ;;
      styl[u]a) [[ " ${call} " == *" --check "* ]] || {
        echo "not in check mode: ${call}"
        bad=1
      } ;;
      *) ;;
    esac
  done <<<"${calls}"
  ((! bad))
}

# bats test_tags=REPO-032
@test "REPO-032: every jactionlint call in the tests passes --no-online" {
  local calls call bad=0 n=0
  calls="$(linter_calls)"
  while IFS= read -r call; do
    [[ "${call%% *}" == jactionlin[t] ]] || continue
    n=$((n + 1))
    [[ " ${call} " == *" --no-online "* ]] || {
      echo "online: ${call}"
      bad=1
    }
  done <<<"${calls}"
  ((n > 0)) || fail "no jactionlint call found; is linter_calls broken?"
  ((! bad))
}

# bats test_tags=REPO-033
@test "REPO-033: .github/jactionlint.yaml links the template's config" {
  run -0 readlink .github/jactionlint.yaml
  [[ "${output}" == ../.config/dev-templates/common/jactionlint.yaml ]]
}

# bats test_tags=REPO-033
@test "REPO-033: the online jactionlint step selects action-release-cooldown and unused-ignore" {
  yq -e '.jobs.check.steps[] | select(.id == "jactionlint-online") | .run
    | (test("--select=([a-z-]+,)*action-release-cooldown(,|\s|$)")
      and test("--select=([a-z-]+,)*unused-ignore(,|\s|$)"))' "${CHECK_YML}" >/dev/null
}

# bats test_tags=REPO-034
@test "REPO-034: install is executable and passes shellcheck and shfmt" {
  local -r f=.config/dotfiles/install
  [[ -x "${f}" ]]
  shellcheck --rcfile .config/dotfiles/.shellcheckrc "${f}"
  shfmt -i 2 -ci -bn -d "${f}"
}

# install_repo <home> [<ref>]: runs the install script's set_up_repo with HOME=<home> on the
# clone of $origin, without the network and without the user's git config. The script's last
# line, the call of main, is left out, so sourcing it only defines its functions.
install_repo() {
  local -r script="${BATS_TEST_TMPDIR:?}/install.sh"
  local last
  last="$(tail -n 1 .config/dotfiles/install)"
  [[ "${last}" == 'main "$@"' ]] || fail 'the last line of install is not main "$@"'
  sed '$d' .config/dotfiles/install >"${script}"
  HOME="$1" DOTFILES_REPO="${origin:?}" DOTFILES_REF="${2:-main}" GIT_CONFIG_GLOBAL=/dev/null \
    GIT_CONFIG_NOSYSTEM=1 sh -c '. "$1" && set_up_repo' install "${script}"
}

# bats test_tags=REPO-034
@test "REPO-034: install gives a branch its upstream, also on a re-run, and a tag none" {
  local -r origin="${BATS_TEST_TMPDIR:?}/origin" home="${BATS_TEST_TMPDIR:?}/home"
  local before
  local -a git_home=(git --git-dir="${home}/.dotfiles" --work-tree="${home}")
  # The bare repo's config and refs: what a re-run may change.
  repo_state() {
    cat "${home}/.dotfiles/config" && "${git_home[@]}" for-each-ref
  }
  git init -q -b main "${origin}"
  printf 'a\n' >"${origin}/a"
  commit_in "${origin}" first
  git -C "${origin}" tag v1
  mkdir "${home}"
  # A fresh install: the branch tracks origin/main, fetched, and pulls.
  run -0 install_repo "${home}"
  run -0 "${git_home[@]}" rev-parse --abbrev-ref '@{upstream}'
  [[ "${output}" == origin/main ]]
  # git -C, not env -C, which macOS's env lacks (D-086).
  run -0 env GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
    git -C "${home}" "${git_home[@]:1}" -c core.hooksPath=/dev/null pull --ff-only
  # A second run changes nothing.
  before="$(repo_state)"
  run -0 install_repo "${home}"
  run -0 repo_state
  [[ "${output}" == "${before}" ]]
  # A machine set up before: checked out, no upstream, no remote-tracking branch.
  "${git_home[@]}" config --unset branch.main.remote
  "${git_home[@]}" config --unset branch.main.merge
  "${git_home[@]}" update-ref -d refs/remotes/origin/main
  run -0 install_repo "${home}"
  run -0 "${git_home[@]}" rev-parse --abbrev-ref '@{upstream}'
  [[ "${output}" == origin/main ]]
  # An upstream the user set stays.
  "${git_home[@]}" config branch.main.merge refs/heads/other
  run -0 install_repo "${home}"
  run -0 "${git_home[@]}" config branch.main.merge
  [[ "${output}" == refs/heads/other ]]
  # A tag gets no upstream.
  rm -rf "${home}"
  mkdir "${home}"
  run -0 install_repo "${home}" v1
  run -1 git config --file "${home}/.dotfiles/config" --get-regexp '^branch\.'
}

# bats test_tags=REPO-034
@test "REPO-034: install moves a linked folder, leftovers and ~/.claude, keeps state, dry-runs" {
  local -r origin="${BATS_TEST_TMPDIR:?}/origin" home="${BATS_TEST_TMPDIR:?}/home"
  local -r other="${BATS_TEST_TMPDIR:?}/other" tmp="${BATS_TEST_TMPDIR:?}/tmp"
  local before backup
  local -a git_home=(git --git-dir="${home}/.dotfiles" --work-tree="${home}")
  # Every path below the home folder, with what a link points to: what a dry run must keep.
  home_state() {
    local found
    # find -printf '%P %y %l' by hand: BSD find has no -printf (D-086).
    local p paths found=''
    paths="$(find "${home}")"
    while IFS= read -r p; do
      if [[ -L "${p}" ]]; then
        found+="${p#"${home}"} l $(readlink "${p}")"$'\n'
      elif [[ -d "${p}" ]]; then
        found+="${p#"${home}"} d"$'\n'
      else
        found+="${p#"${home}"} f"$'\n'
      fi
    done <<<"${paths}"
    LC_ALL=C sort <<<"${found}"
  }
  # The dotfiles in small: an allowlist that opens nvim and mise whole, and claude through its
  # own allowlist.
  mkdir -p "${origin}"/.config/{dotfiles,nvim,mise,claude}
  printf '%s\n' '/*' '!/.config/' '/.config/*' '!/.config/nvim/' '!/.config/mise/' \
    '!/.config/claude/' '*.local' '*.local.*' >"${origin}/.config/dotfiles/gitignore"
  printf '%s\n' '*' '!.gitignore' '!settings.json' >"${origin}/.config/claude/.gitignore"
  printf 'x\n' | tee "${origin}/.config/claude/settings.json" "${origin}/.config/nvim/init.lua" \
    "${origin}/.config/mise/config.toml" >/dev/null
  git init -q -b main "${origin}"
  commit_in "${origin}" first
  # A machine with its own config: nvim linked into another repo, a leftover mise file, a
  # machine-local file, Claude Code's state, a ~/.gitconfig, and an old ~/.claude with a login,
  # a hidden folder and the bridge's child-logs/.
  mkdir -p "${other}/nvim/after" "${home}"/.config/{mise/conf.d,claude} "${tmp}" \
    "${home}"/.claude/{child-logs,.hidden,projects}
  printf 'o\n' | tee "${other}/nvim/init.lua" "${other}/nvim/after/x.lua" \
    "${home}/.config/mise/config.toml" "${home}/.config/mise/conf.d/x.toml" \
    "${home}/.config/mise/config.local.toml" "${home}/.config/claude/state.json" \
    "${home}/.gitconfig" "${home}/.claude/.credentials.json" "${home}/.claude/settings.json" \
    "${home}/.claude/child-logs/t.jsonl" "${home}/.claude/projects/p.jsonl" >/dev/null
  chmod 600 "${home}/.claude/.credentials.json"
  ln -s "${other}/nvim" "${home}/.config/nvim"
  export TMPDIR="${tmp}"

  # A dry run lists the moves and changes nothing.
  before="$(home_state)"
  DOTFILES_DRY_RUN=1 run -0 install_repo "${home}"
  [[ "${output}" == *'would move into'* ]]
  for p in .config/nvim .config/mise/config.toml .config/mise/conf.d/x.toml .gitconfig \
    .claude/.credentials.json .claude/settings.json .claude/.hidden .claude/projects; do
    [[ "${output}" == *"~/${p}"* ]] || fail "the dry run does not list ~/${p}"
  done
  [[ "${output}" != *state.json* && "${output}" != *config.local.toml* ]]
  [[ "${output}" != *child-logs* ]] || fail "the dry run lists child-logs/"
  run -0 home_state
  [[ "${output}" == "${before}" ]]
  run -0 ls -A "${tmp}"
  [[ -z "${output}" ]] || fail "the dry run left in TMPDIR: ${output}"

  # The install moves the link itself, the replaced file and the leftover, and nothing else.
  run -0 install_repo "${home}"
  backup="$(echo "${home}"/.dotfiles-backup/*)"
  run -0 readlink "${backup}/.config/nvim"
  [[ "${output}" == "${other}/nvim" ]]
  [[ -f "${other}/nvim/init.lua" && -f "${other}/nvim/after/x.lua" ]]
  [[ -f "${backup}/.config/mise/conf.d/x.toml" && -f "${backup}/.gitconfig" ]]
  [[ -f "${home}/.config/mise/config.local.toml" && -f "${home}/.config/claude/state.json" ]]
  [[ ! -L "${home}/.config/nvim" && -f "${home}/.config/nvim/init.lua" ]]
  # ~/.claude keeps only child-logs/; the rest, login included, is in the backup as it was.
  run -0 ls -A "${home}/.claude"
  [[ "${output}" == child-logs ]] || fail ".claude holds: ${output}"
  [[ -f "${home}/.claude/child-logs/t.jsonl" && -f "${backup}/.claude/projects/p.jsonl" ]]
  [[ -d "${backup}/.claude/.hidden" && -f "${backup}/.claude/settings.json" ]]
  run -0 file_mode "${backup}/.claude/.credentials.json"
  [[ "${output}" == 600 ]]
  run -0 env HOME="${home}" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
    "${git_home[@]}" status --porcelain --untracked-files=all
  [[ -z "${output}" ]] || fail "status lists: ${output}"
  run -0 ls -A "${tmp}"
  [[ -z "${output}" ]] || fail "the install left in TMPDIR: ${output}"
}

# login_shell <os> <shell> [dry]: runs the install script's set_login_shell as if on <os>
# (Linux or Darwin) for a user tester whose login shell is <shell>, with id, getent, dscl and
# sudo stubbed: sudo only logs its arguments to ${BATS_TEST_TMPDIR}/sudo.log. The script reads
# ${BATS_TEST_TMPDIR}/shells in place of /etc/shells, so the host's own does not count; the
# caller writes it. With dry, sets DOTFILES_DRY_RUN=1.
login_shell() {
  local -r script="${BATS_TEST_TMPDIR:?}/install.sh" stubs="${BATS_TEST_TMPDIR:?}/stubs"
  sed -e '$d' -e "s|/etc/shells|${BATS_TEST_TMPDIR}/shells|g" .config/dotfiles/install \
    >"${script}"
  mkdir -p "${stubs}"
  # shellcheck disable=SC2016 # $1 is the stub's own argument
  printf '#!/bin/sh\n[ "$1" = -un ] && echo tester || echo 1000\n' >"${stubs}/id"
  printf '#!/bin/sh\necho "tester:x:1000:1000::/home/tester:%s"\n' "$2" >"${stubs}/getent"
  printf '#!/bin/sh\necho "UserShell: %s"\n' "$2" >"${stubs}/dscl"
  # printf, not echo: dash's echo would turn a \n in the arguments into a line break.
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s"\n' "${BATS_TEST_TMPDIR}/sudo.log" >"${stubs}/sudo"
  chmod +x "${stubs}"/*
  : >"${BATS_TEST_TMPDIR}/sudo.log"
  PATH="${stubs}:${PATH}" DOTFILES_DRY_RUN="${3:+1}" \
    sh -c '. "$1" && os=$2 && set_login_shell' install "${script}" "$1"
}

# bats test_tags=REPO-034
@test "REPO-034: install makes bash the login shell, Homebrew's on macOS, and keeps a bash" {
  local -r log="${BATS_TEST_TMPDIR:?}/sudo.log" shells="${BATS_TEST_TMPDIR:?}/shells"
  printf '%s\n' /bin/bash /bin/zsh >"${shells}"
  # Linux: sh becomes /bin/bash; any bash stays.
  run -0 login_shell Linux /bin/sh
  run -0 cat "${log}"
  [[ "${output}" == 'usermod -s /bin/bash tester' ]] || fail "sudo ran: ${output}"
  run -0 login_shell Linux /usr/bin/bash
  [[ -z "${output}" ]] || fail "set_login_shell said: ${output}"
  [[ ! -s "${log}" ]]
  # macOS: zsh and Apple's bash 3.2 become Homebrew's bash, added to /etc/shells first when it
  # lacks it; Homebrew's bash stays.
  run -0 login_shell Darwin /bin/bash
  run -0 cat "${log}"
  [[ "${lines[0]}" == "sh -c printf \"%s\\n\" \"\$1\" >>${shells} sh /opt/homebrew/bin/bash" ]] \
    || fail "sudo ran: ${output}"
  [[ "${lines[1]}" == 'chsh -s /opt/homebrew/bin/bash tester' && "${#lines[@]}" == 2 ]] \
    || fail "sudo ran: ${output}"
  # With Homebrew's bash in /etc/shells, as after a first install, only chsh runs.
  echo /opt/homebrew/bin/bash >>"${shells}"
  run -0 login_shell Darwin /bin/zsh
  run -0 cat "${log}"
  [[ "${output}" == 'chsh -s /opt/homebrew/bin/bash tester' ]] || fail "sudo ran: ${output}"
  run -0 login_shell Darwin /opt/homebrew/bin/bash
  [[ -z "${output}" ]] || fail "set_login_shell said: ${output}"
  [[ ! -s "${log}" ]]
  # A dry run only says what it would do.
  run -0 login_shell Darwin /bin/zsh dry
  [[ "${output}" == *'would change the login shell of tester from /bin/zsh to /opt/homebrew/bin/bash' ]] \
    || fail "set_login_shell said: ${output}"
  [[ ! -s "${log}" ]]
}

# bats test_tags=REPO-035
@test "REPO-035: fresh.yml passes jactionlint's pedantic profile and check.yml lints it online" {
  jactionlint --no-online --profile pedantic --strict-exit "${FRESH_YML}"
  yq -e '.jobs.check.steps[] | select(.id == "jactionlint-online") | .run
    | contains(".github/workflows/fresh.yml")' "${CHECK_YML}" >/dev/null
}

# bats test_tags=REPO-035
@test "REPO-035: fresh.yml runs on pull requests and pushes to main, weekly and by hand" {
  run -0 yq '.on | keys | sort | join(" ")' "${FRESH_YML}"
  [[ "${output}" == 'pull_request push schedule workflow_dispatch' ]]
  run -0 yq '[.on.pull_request.branches[], .on.push.branches[]] | join(" ")' "${FRESH_YML}"
  [[ "${output}" == 'main main' ]]
  yq -e '.on.schedule | ((length == 1) and (.[0].cron | test(" \* \* [0-6]$")))' \
    "${FRESH_YML}" >/dev/null
}

# bats test_tags=REPO-035
@test "REPO-035: one install job per system of the matrix, Linux in its container, macOS as the runner user, with no action" {
  # shellcheck disable=SC2016 # ${{ }} is GitHub's syntax, not the shell's
  local -r image='${{ matrix.image }}' runner='${{ matrix.runner }}'
  run -0 yq '.jobs.install.container' "${FRESH_YML}"
  [[ "${output}" == "${image}" ]]
  run -0 yq '.jobs.install."runs-on"' "${FRESH_YML}"
  [[ "${output}" == "${runner}" ]]
  # Linux: a container of the system's image on Linux, as a new user. macOS: macos-latest itself,
  # as the runner user, in Homebrew's bash (D-086).
  run -0 yq '[.jobs.install.strategy.matrix.include[]
    | select(((.image == .system and (.runner | test("^ubuntu-")) and .user == "tester"
        and .home == "/home/tester" and .bash == "bash")
      or (.system == "macos-latest" and .runner == .system and (has("image") | not)
        and .user == "runner" and .home == "/Users/runner" and .bash == "/opt/homebrew/bin/bash"))
      | not)
    | .system] | join(" ")' "${FRESH_YML}"
  [[ -z "${output}" ]] || fail "matrix entries out of shape: ${output}"
  run -0 yq '[.jobs.install.strategy.matrix.include[].system | select(. == "macos-latest")] | length' \
    "${FRESH_YML}"
  [[ "${output}" == 1 ]]
  run -0 yq '[.jobs[].steps[] | select(has("uses"))] | length' "${FRESH_YML}"
  [[ "${output}" == 0 ]]
  run -0 yq '[.jobs.install.steps[].id | select(.)] | join(" ")' "${FRESH_YML}"
  [[ "${output}" == 'setup refuse-sudo install head pull check rust typescript' ]]
}

# bats test_tags=REPO-035
@test "REPO-035: the check step leaves out REPO-023 off main and fails on a live skip" {
  local script
  local -r home="${BATS_TEST_TMPDIR:?}/home" bin="${BATS_TEST_TMPDIR:?}/bin" \
    summary="${BATS_TEST_TMPDIR:?}/summary"
  script="$(step_script install check "${FRESH_YML}")"
  # A stand-in sudo that drops its options and runs the command as this user.
  mkdir -p "${bin}" "${home}/.config/git"
  # shellcheck disable=SC2016 # the $ belong to the stand-in's source
  printf '#!/usr/bin/env bash\nwhile [[ "$1" != bash ]]; do shift; done\nexec "$@"\n' \
    >"${bin}/sudo"
  chmod +x "${bin}/sudo"
  run_step() {
    rm -f "${summary}"
    run -"$2" env HOME="${home}" PATH="${bin}:${PATH}" RUNNER_TEMP="${BATS_TEST_TMPDIR:?}" \
      GITHUB_STEP_SUMMARY="${summary}" TEST_USER=tester LOGIN_BASH=bash SYSTEM=test DOTFILES_REF="$1" \
      bash --noprofile --norc -eo pipefail -c "${script}"
  }
  stand_in_check "${home}" 0 'ok 1 REPO-001: plain' 'check: all clear'
  run_step main 0
  [[ "$(<"${home}/args")" == '' ]]
  run_step a-branch 0
  [[ "$(<"${home}/args")" == '--exclude REPO-023' ]]
  stand_in_check "${home}" 0 'ok 1 REPO-012: live # skip live' 'check: all clear'
  run_step main 1
  grep -qx -- '- test: REPO-012: live' "${summary}"
  stand_in_check "${home}" 1 'not ok 1 REPO-001: broken' 'check: failed (exit 1)'
  run_step main 1
  grep -qx -- '- test: REPO-001: broken' "${summary}"
}

# bats test_tags=REPO-035
@test "REPO-035: every install job is a status check REPO-030 requires" {
  local s c lines found
  local -a systems
  lines="$(yq '.jobs.install.strategy.matrix.include[].system' "${FRESH_YML}")"
  [[ -n "${lines}" ]]
  mapfile -t systems <<<"${lines}"
  for s in "${systems[@]}"; do
    found=0
    for c in "${REQUIRED_CHECKS[@]}"; do
      [[ "${c}" != "install (${s})" ]] || found=1
    done
    ((found)) || fail "install (${s}) is not among REPO-030's required checks"
  done
}

# bats test_tags=REPO-036
@test "REPO-036: the README is short, takes no outside pull requests and links the contents, the installation and the steps after installing" {
  local -r readme=.github/README.md doc=.config/dotfiles/doc
  local chapter tag
  # From stdin: BSD wc pads the count with spaces, and names no file then.
  run -0 wc -l <"${readme}"
  ((output <= 60))
  local text
  text="$(<"${readme}")"
  [[ "${text//$'\n'/ }" == *'takes no pull requests from other repositories'* ]]
  run -0 grep -cF '](../.config/dotfiles/doc/dotfiles.txt)' "${readme}"
  for tag in dotfiles-installation dotfiles-after-installing; do
    chapter="$(grep -lF "*${tag}*" "${doc}"/dot_*.txt)"
    run -0 grep -cF "](../${chapter})" "${readme}"
  done
}

# bats test_tags=REPO-036
@test "REPO-036: the README gives the supported systems as a list, not a table" {
  local -r readme=.github/README.md
  local section
  # The lines from "## Supported systems" up to the next heading.
  section="$(awk '/^## /{in_s = ($0 == "## Supported systems")} in_s' "${readme}")"
  [[ -n "${section}" ]] || fail "${readme}: no section \"## Supported systems\""
  run -0 grep -cE '^- ' <<<"${section}"
  run -1 grep -E '^\|' <<<"${section}"
}

# bats test_tags=REPO-036
@test "REPO-036: every help chapter is linked from dotfiles.txt" {
  local -r doc=.config/dotfiles/doc
  local f bad=0
  [[ -f "${doc}/dot_01.txt" && -f "${doc}/dot_10.txt" ]]
  for f in "${doc}"/dot_*.txt; do
    grep -qF "|${f##*/}|" "${doc}/dotfiles.txt" || {
      echo "${f}: not linked from dotfiles.txt"
      bad=1
    }
  done
  ((! bad))
}

# bats test_tags=REPO-036
@test "REPO-036: every relative link in the README names a path in the checkout" {
  local -r readme=.github/README.md
  local l lines bad=0
  local -a links
  lines="$(grep -oE '\]\([^)#]+' "${readme}" | cut -c3- | grep -vE '^[a-z]+:')" || true
  [[ -n "${lines}" ]] || fail "no relative link in ${readme}"
  mapfile -t links <<<"${lines}"
  for l in "${links[@]}"; do
    [[ -e "${readme%/*}/${l}" ]] || {
      echo "${readme}: broken link ${l}"
      bad=1
    }
  done
  ((! bad))
}

# bats test_tags=REPO-037
@test "REPO-037: the pre-commit hook passes clean changes and rejects a staged secret" {
  local -r hook="${PWD}/.config/dotfiles/hooks/pre-commit" repo="${BATS_TEST_TMPDIR:?}/repo"
  local -r chars=ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789
  local secret='' i
  git init -q "${repo}"
  cd "${repo}"
  printf 'a\n' >a
  git add a
  run -0 "${hook}"
  # A fresh token each run, so no fixed secret is tracked.
  for ((i = 0; i < 36; i++)); do
    secret+="${chars:RANDOM%${#chars}:1}"
  done
  printf 'token = "ghp_%s"\n' "${secret}" >b
  git add b
  run -1 "${hook}"
  # Redacted: the secret never reaches the output.
  [[ "${output}" != *"${secret}"* ]]
}

# bats test_tags=REPO-038
@test "REPO-038: the help files pass the vimdoc checks" {
  nvim --clean --headless --cmd 'set rtp^=.config/nvim' \
    -c 'lua require("dotfiles_help").check(".config/dotfiles/doc")'
}

# bats test_tags=REPO-038
@test "REPO-038: doc/tags is not tracked" {
  run -1 dotfiles_git ls-files --error-unmatch .config/dotfiles/doc/tags
}

# bats test_tags=REPO-041
@test "REPO-041: upgrade exits 2 on a usage error" {
  local -r u=.config/dotfiles/upgrade
  [[ -x "${u}" ]]
  run -2 "${u}"
  run -2 "${u}" nope
  run -2 "${u}" tools actions
}

# bats test_tags=REPO-041
@test "REPO-041: upgrade exits 2 in the wrong checkout" {
  local w
  # actions in $HOME: a worktree with this checkout's upgrade, as $HOME with a ~/.dotfiles, so
  # that only the checkout test can stop it.
  w="$(temp_worktree)"
  cp .config/dotfiles/upgrade "${w}/.config/dotfiles/upgrade"
  mkdir "${w}/.dotfiles"
  HOME="${w}" run -2 "${w}/.config/dotfiles/upgrade" actions
  echo "${output}"
  # tools anywhere but $HOME.
  HOME="${BATS_TEST_TMPDIR:?}" run -2 .config/dotfiles/upgrade tools
  echo "${output}"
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
  # $DOTFILES_GIT is the same command as a string, for bash -c.
  top="$(bash -c "${DOTFILES_GIT:?} rev-parse --show-toplevel")"
  [[ "${top}" == "${DOTFILES_ROOT}" ]]
}

# bats test_tags=REPO-044
@test "REPO-044: no tracked text file has a conflict marker line" {
  # git grep reads the tracked files of the work tree; -I skips binary files. Exit 1 means no
  # match; any other exit fails the test, and bats prints the matching lines.
  run -1 dotfiles_git grep -I -n -E '^(<{7}|[|]{7}|>{7})( |$)|^={7}$'
}

# bats test_tags=REPO-045
@test "REPO-045: the job templates installs the core tools as check does, only when a change counts" {
  # shellcheck disable=SC2016 # ${{ }} is GitHub's syntax, not the shell's
  local changed='${{ steps.changes.outputs.changed == '"'true'"' }}' \
    unchanged='${{ steps.changes.outputs.changed == '"'false'"' }}'
  mise_from_config templates
  # Past the checkout and the changes step, a step runs only when a change counts, or, without
  # an action, only when none does.
  changed="${changed}" unchanged="${unchanged}" yq -e '[.jobs.templates.steps[]
    | select(.id != "changes" and ((.uses // "") | test("^actions/checkout@") | not))]
    | all_c(.if == strenv(changed) or (.if == strenv(unchanged) and (has("uses") | not)))' \
    "${CHECK_YML}" >/dev/null
}

# bats test_tags=REPO-045
@test "REPO-045: the changes step finds a change to each watched path and none elsewhere" {
  local script base head path want
  local -r repo="${BATS_TEST_TMPDIR:?}/repo" out="${BATS_TEST_TMPDIR:?}/output"
  script="$(step_script templates changes)"
  mkdir -p "${repo}/docs"
  git init -q "${repo}"
  echo a >"${repo}/docs/a"
  commit_in "${repo}" base
  base="$(git -C "${repo}" rev-parse HEAD)"
  for path in .config/dev-templates/rust/clippy.toml .config/mise/mise.lock \
    .config/dotfiles/check .config/dotfiles/tests/templates.bats \
    .config/dotfiles/tests/helpers.bash .github/workflows/check.yml \
    docs/a .config/dotfiles/tests/repo.bats .config/mise.toml.bak; do
    case "${path}" in
      docs/* | */repo.bats | *.bak) want=false ;;
      *) want=true ;;
    esac
    git -C "${repo}" checkout -q --detach "${base}"
    mkdir -p "${repo}/$(dirname "${path}")"
    echo change >>"${repo}/${path}"
    commit_in "${repo}" "change ${path}"
    head="$(git -C "${repo}" rev-parse HEAD)"
    rm -f "${out}"
    (cd "${repo}" && BASE_SHA="${base}" HEAD_SHA="${head}" GITHUB_OUTPUT="${out}" \
      bash --noprofile --norc -eo pipefail -c "${script}") || fail "${path}: the step failed"
    [[ "$(<"${out}")" == "changed=${want}" ]] \
      || fail "${path}: got $(<"${out}"), want changed=${want}"
  done
  # An unknown commit fails the step instead of passing it.
  run ! bash -c "cd '${repo}' && BASE_SHA=0000000 HEAD_SHA='${head}' GITHUB_OUTPUT='${out}' \
    bash --noprofile --norc -eo pipefail -c \"\$1\"" _ "${script}"
}

# bats test_tags=REPO-045
@test "REPO-045: the run step runs the template tests and passes only on exit 0" {
  local script rc
  local -r root="${BATS_TEST_TMPDIR:?}/root"
  script="$(step_script templates run)"
  mkdir -p "${root}/.config/dotfiles"
  # A stand-in check that exits 99 unless called with the arguments REPO-045 names.
  for rc in 0 3 1 2; do
    printf '#!/usr/bin/env bash\n[[ "$*" == "--network --slow templates" ]] || exit 99\nexit %d\n' \
      "${rc}" >"${root}/.config/dotfiles/check"
    chmod +x "${root}/.config/dotfiles/check"
    run -"${rc}" bash -c "cd '${root}' && bash --noprofile --norc -eo pipefail -c \"\$1\"" _ \
      "${script}"
  done
}

# bats test_tags=REPO-045
@test "REPO-045: the job templates is a status check REPO-030 requires" {
  local c
  yq -e '.jobs.templates.name == "templates"' "${CHECK_YML}" >/dev/null
  for c in "${REQUIRED_CHECKS[@]}"; do
    [[ "${c}" != templates ]] || return 0
  done
  fail "templates is not among REPO-030's required checks"
}

# bats test_tags=REPO-047
@test "REPO-047: the pre-push hook refuses main from a linked worktree, and only that" {
  local -r hook="${PWD}/.config/dotfiles/hooks/pre-push" repo="${BATS_TEST_TMPDIR:?}/repo"
  local -r wt="${BATS_TEST_TMPDIR:?}/wt" z=0000000000000000000000000000000000000000
  git init -q -b main "${repo}"
  git -C "${repo}" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x
  git -C "${repo}" worktree add -q -b dev-1 "${wt}"
  cd "${wt}"
  run -1 "${hook}" origin url <<<"refs/heads/dev-1 ${z} refs/heads/main ${z}"
  [[ "${output}" == *'pull request'* ]]
  run -0 "${hook}" origin url <<<"refs/heads/dev-1 ${z} refs/heads/dev-1 ${z}"
  cd "${repo}"
  run -0 "${hook}" origin url <<<"refs/heads/main ${z} refs/heads/main ${z}"
}
