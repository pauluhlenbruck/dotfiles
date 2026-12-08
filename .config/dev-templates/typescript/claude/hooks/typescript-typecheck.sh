#!/usr/bin/env bash
# Stop: tsc --noEmit + oxlint (type-aware per .oxlintrc.json) over the whole project, using
# the project's local installs. Exit 2 blocks Claude from finishing and feeds the errors back
# once; on the retry, remaining errors go to the user (systemMessage), not to Claude.
# No tsconfig.json = quiet skip. Missing local tsc, or .oxlintrc.json without a local
# oxlint, is a loud failure. No .oxlintrc.json = quiet skip of oxlint.
set -u
if ! command -v jq >/dev/null; then
  # Exit 1 (not 2): without jq the stop_hook_active loop guard can't be read.
  echo "typescript-typecheck: jq is not installed, so this hook cannot run. Install jq." >&2
  exit 1
fi
# Set when Claude is already continuing because this hook blocked once. Blocking again
# could loop, so the checks still run but remaining errors go to the user instead.
retried=$(jq -r '.stop_hook_active // false')
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ -f tsconfig.json ]] || exit 0

fail=0
report=""
if [[ -x node_modules/.bin/tsc ]]; then
  out=$(node_modules/.bin/tsc --noEmit --pretty false 2>&1) || {
    fail=1
    report+=$'tsc:\n'"$out"$'\n'
  }
else
  fail=1
  report+=$'tsc is not installed locally (run setup-project.sh), so type checking did NOT run. Tell the user.\n'
fi
if [[ -f .oxlintrc.json ]]; then
  if [[ -x node_modules/.bin/oxlint ]]; then
    out=$(node_modules/.bin/oxlint -f unix 2>&1) || {
      fail=1
      report+=$'oxlint:\n'"$out"$'\n'
    }
  else
    fail=1
    report+=$'.oxlintrc.json exists but oxlint is not installed locally, so lint did NOT run. Tell the user.\n'
  fi
fi
((fail)) || exit 0
if [[ $retried == true ]]; then
  jq -n --arg m "typescript-typecheck: errors remain after Claude's retry; not blocking again:"$'\n'"$report" \
    '{systemMessage: $m}'
  exit 0
fi
printf '%s' "$report" >&2
exit 2
