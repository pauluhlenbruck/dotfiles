#!/usr/bin/env bash
# PostToolUse (Edit|Write): eslint --fix then prettier --write on the edited file.
# Prettier falls back to ~/.config/prettier/prettierrc.json without a project config.
# No eslint.config.* = project doesn't use eslint = quiet skip of that step.
# eslint.config.* present but eslint not installed locally, no prettier, or no jq: exit 2.
set -u
command -v jq >/dev/null || { echo "typescript-format-lint: jq is not installed, so this hook cannot run. Tell the user to install jq." >&2; exit 2; }
file=$(jq -r '.tool_input.file_path // empty')
case $file in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs) lintable=1 ;;
  *.json|*.jsonc) lintable=0 ;;
  *) exit 0 ;;
esac
[[ -f $file ]] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ $file == "$PWD"/* ]] || exit 0

status=0; report=""
if ((lintable)) && compgen -G "eslint.config.*" >/dev/null; then
  if [[ -x node_modules/.bin/eslint ]]; then
    out=$(node_modules/.bin/eslint --fix "$file" 2>&1) || { status=2; report=$out; }
  else
    status=2; report="eslint.config exists but eslint is not installed locally (run install-dev-deps.sh); $file was NOT linted. Tell the user."
  fi
fi

if [[ -x node_modules/.bin/prettier ]]; then prettier=node_modules/.bin/prettier
elif command -v prettier >/dev/null; then prettier=prettier
else
  status=2; report+=$'\nprettier is not installed; '"$file"$' was NOT formatted. Tell the user.'
  prettier=""
fi
if [[ -n $prettier ]]; then
  args=(--write --log-level silent)
  $prettier --find-config-path "$file" >/dev/null 2>&1 \
    || args+=(--config "$HOME/.config/prettier/prettierrc.json")
  $prettier "${args[@]}" "$file" >/dev/null 2>&1 \
    || { status=2; report+=$'\nprettier failed (syntax error?) on '"$file"; }
fi

((status)) && { printf '%s\n' "$report" >&2; exit 2; }
exit 0
