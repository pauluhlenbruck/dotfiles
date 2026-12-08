#!/usr/bin/env bash
# PostToolUse (Edit|Write): oxlint --fix then oxfmt on the edited file.
# oxfmt falls back to ~/.config/oxfmt/oxfmtrc.json without a project config.
# No .oxlintrc.json = project doesn't use oxlint = quiet skip of that step.
# .oxlintrc.json present but oxlint not installed locally, no oxfmt, or no jq: exit 2.
set -u
command -v jq >/dev/null || {
  echo "typescript-format-lint: jq is not installed, so this hook cannot run. Tell the user to install jq." >&2
  exit 2
}
file=$(jq -r '.tool_input.file_path // empty')
case $file in
  *.ts | *.tsx | *.js | *.jsx | *.mjs | *.cjs | *.mts | *.cts) lintable=1 ;;
  *.json | *.jsonc) lintable=0 ;;
  *) exit 0 ;;
esac
[[ -f $file ]] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ $file == "$PWD"/* ]] || exit 0

status=0
report=""
if ((lintable)) && [[ -f .oxlintrc.json ]]; then
  if [[ -x node_modules/.bin/oxlint ]]; then
    out=$(node_modules/.bin/oxlint --fix -f unix "$file" 2>&1) || {
      status=2
      report=$out
    }
  else
    status=2
    report="oxlint: .oxlintrc.json exists but oxlint is not installed locally (run setup-project.sh); $file was NOT linted. Tell the user."
  fi
fi

if [[ -x node_modules/.bin/oxfmt ]]; then
  oxfmt=node_modules/.bin/oxfmt
elif command -v oxfmt >/dev/null; then
  oxfmt=oxfmt
else
  status=2
  report+=$'\noxfmt is not installed; '"$file"$' was NOT formatted. Tell the user.'
  oxfmt=""
fi
if [[ -n $oxfmt ]]; then
  args=(--write --no-error-on-unmatched-pattern) # a file in ignorePatterns is not an error
  compgen -G ".oxfmtrc.json*" >/dev/null || compgen -G "oxfmt.config.*" >/dev/null \
    || args+=(-c "$HOME/.config/oxfmt/oxfmtrc.json")
  out=$("$oxfmt" "${args[@]}" "$file" 2>&1) || {
    status=2
    report+=$'\noxfmt failed (syntax error?) on '"$file"$':\n'"$out"
  }
fi

((status)) && {
  printf '%s\n' "$report" >&2
  exit 2
}
exit 0
