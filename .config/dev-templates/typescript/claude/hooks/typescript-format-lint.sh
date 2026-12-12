#!/usr/bin/env bash
# PostToolUse (Edit|Write): oxlint --fix then oxfmt on the edited file.
# No package.json in the project root = quiet skip. Exit 2 (loud) for: no .oxlintrc.json
# (for a lintable file) or no oxfmt config, so neither runs with its defaults; oxlint not
# installed locally; no oxfmt; no jq.
set -u
command -v jq >/dev/null || {
  echo "typescript-format-lint: jq is not installed, so this hook cannot run. Tell the user to install jq." >&2
  exit 2
}
file=$(jq -r '.tool_input.file_path // empty')
case ${file} in
  *.ts | *.tsx | *.js | *.jsx | *.mjs | *.cjs | *.mts | *.cts) lintable=1 ;;
  *.json | *.jsonc) lintable=0 ;;
  *) exit 0 ;;
esac
[[ -f ${file} ]] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ ${file} == "${PWD}"/* ]] || exit 0
[[ -f package.json ]] || exit 0

status=0
report=""
if ((lintable)); then
  if [[ ! -f .oxlintrc.json ]]; then
    status=2
    report="oxlint: no .oxlintrc.json in the project root; ${file} was NOT linted. Tell the user."
  elif [[ -x node_modules/.bin/oxlint ]]; then
    out=$(node_modules/.bin/oxlint --fix -f unix "${file}" 2>&1) || {
      status=2
      report=${out}
    }
  else
    status=2
    report="oxlint: .oxlintrc.json exists but oxlint is not installed locally (run setup-project.sh); ${file} was NOT linted. Tell the user."
  fi
fi

if [[ ! -f .oxfmtrc.json && ! -f .oxfmtrc.jsonc ]] && ! compgen -G "oxfmt.config.*" >/dev/null; then
  status=2
  report+=$'\noxfmt: no .oxfmtrc.json in the project root; '"${file}"$' was NOT formatted. Tell the user.'
  oxfmt=""
elif [[ -x node_modules/.bin/oxfmt ]]; then
  oxfmt=node_modules/.bin/oxfmt # only the lockfile's version, never one from PATH
else
  status=2
  report+=$'\noxfmt is not installed locally (run pnpm install); '"${file}"$' was NOT formatted. Tell the user.'
  oxfmt=""
fi
if [[ -n ${oxfmt} ]]; then
  # A file in ignorePatterns is not an error.
  out=$("${oxfmt}" --write --no-error-on-unmatched-pattern "${file}" 2>&1) || {
    status=2
    report+=$'\noxfmt failed (syntax error?) on '"${file}"$':\n'"${out}"
  }
fi

((status)) && {
  printf '%s\n' "${report}" >&2
  exit 2
}
exit 0
