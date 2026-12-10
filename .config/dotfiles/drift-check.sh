#!/usr/bin/env bash
# Deterministic part of the dotfiles drift check (spec: ~/.config/dotfiles/spec/, REPO-010).
# Checks that every tracked file falls in exactly one spec Scope and every Scope glob matches
# a tracked file (REPO-008), that rule IDs are unique and use their file's Prefix, and that
# every (→ D-NNN) exists in ~/.config/dotfiles/decisions.md (REPO-009). Then runs every `Check:` line
# from $HOME with bash -c. Prints one line per finding; exits 1 if anything fails.
# Usage: drift-check.sh [--no-checks]   (--no-checks: skip running the Check: lines)
# The rule-by-rule review (Missing, Violated, Vague, Uncovered) is the dotfiles-drift skill's.
set -euo pipefail

readonly SPEC_DIR="${HOME}/.config/dotfiles/spec"
readonly DECISIONS="${HOME}/.config/dotfiles/decisions.md"
export DOTFILES_GIT="/usr/bin/git --git-dir=${HOME}/.dotfiles --work-tree=${HOME}"

failures=0

die() {
  printf 'drift-check: %s\n' "$1" >&2
  exit 2
}

fail() {
  printf 'FAIL  %s\n' "$1"
  failures=$((failures + 1))
}

# Prints the backticked items of the header line "<key>: `a`, `b`" in a spec file.
header_items() {
  local file="$1" key="$2"
  # shellcheck disable=SC2016 # literal backticks, not command substitution
  grep -m1 "^${key}:" "${file}" | grep -o '`[^`]*`' | tr -d '`'
}

run_checks=1
case "${1:-}" in
  '') ;;
  --no-checks) run_checks=0 ;;
  *) die "unknown argument: $1 (usage: drift-check.sh [--no-checks])" ;;
esac

[[ -d "${SPEC_DIR}" ]] || die "${SPEC_DIR} is missing"
[[ -f "${DECISIONS}" ]] || die "${DECISIONS} is missing"
[[ -x /usr/bin/git ]] || die "/usr/bin/git is missing"
[[ -d "${HOME}/.dotfiles" ]] || die "${HOME}/.dotfiles is missing"
cd "${HOME}"

spec_files=()
for f in "${SPEC_DIR}"/*.md; do
  [[ "$(basename "${f}")" == README.md ]] || spec_files+=("${f}")
done
((${#spec_files[@]} > 0)) || die "no spec files in ${SPEC_DIR}"

mapfile -t tracked < <(${DOTFILES_GIT} ls-files)
((${#tracked[@]} > 0)) || die "ls-files listed nothing"

# Scope coverage (REPO-008).
declare -A owners=()
for spec in "${spec_files[@]}"; do
  name="$(basename "${spec}")"
  mapfile -t globs < <(header_items "${spec}" Scope)
  ((${#globs[@]} > 0)) || fail "scope: ${name} has no Scope line"
  for glob in "${globs[@]}"; do
    matched=0
    for path in "${tracked[@]}"; do
      # shellcheck disable=SC2053 # ${glob} is a pattern on purpose
      if [[ "${path}" == ${glob} ]]; then
        matched=1
        owners["${path}"]+="${name} "
      fi
    done
    ((matched)) || fail "scope: ${name}: ${glob} matches no tracked file"
  done
done
for path in "${tracked[@]}"; do
  read -r -a own <<<"${owners[${path}]:-}"
  if ((${#own[@]} == 0)); then
    fail "scope: ${path} is in no Scope"
  elif ((${#own[@]} > 1)); then
    fail "scope: ${path} is in several Scopes: ${own[*]}"
  fi
done

# Rule IDs and decision links (REPO-009).
declare -A seen=()
for spec in "${spec_files[@]}"; do
  name="$(basename "${spec}")"
  prefix="$(header_items "${spec}" Prefix)"
  [[ -n "${prefix}" ]] || fail "ids: ${name} has no Prefix line"
  while read -r id; do
    [[ "${id%-*}" == "${prefix}" ]] || fail "ids: ${id} in ${name} does not use Prefix ${prefix}"
    [[ -z "${seen[${id}]:-}" ]] || fail "ids: ${id} in ${name} also in ${seen[${id}]}"
    seen["${id}"]="${name}"
  done < <(sed -nE 's/^- \*\*([A-Z]+-[0-9]{3})\*\*.*/\1/p' "${spec}")
  while read -r ref; do
    grep -q "^## ${ref} " "${DECISIONS}" || fail "decisions: ${ref} (in ${name}) is not in decisions.md"
  done < <(grep '→' "${spec}" | grep -oE 'D-[0-9]{3}' | sort -u || true)
done

# Check: lines.
if ((run_checks)); then
  for spec in "${spec_files[@]}"; do
    rule=""
    while IFS= read -r line; do
      if [[ "${line}" =~ ^-\ \*\*([A-Z]+-[0-9]{3})\*\* ]]; then
        rule="${BASH_REMATCH[1]}"
      elif [[ "${line}" =~ ^[[:space:]]+Check:\ \`(.*)\`$ ]]; then
        cmd="${BASH_REMATCH[1]}"
        if out="$(bash -c "${cmd}" 2>&1 </dev/null)"; then
          printf 'ok    check: %s\n' "${rule}"
        else
          fail "check: ${rule}: ${cmd}"
          [[ -z "${out}" ]] || printf '%s\n' "${out}" | sed 's/^/      /'
        fi
      fi
    done <"${spec}"
  done
fi

if ((failures > 0)); then
  printf 'drift-check: %d failure(s)\n' "${failures}"
  exit 1
fi
printf 'drift-check: all clear\n'
