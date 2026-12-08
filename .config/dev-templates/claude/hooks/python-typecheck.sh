#!/usr/bin/env bash
# Stop: ruff check + ty check over the whole project. Exit 2 blocks Claude from
# finishing and feeds the errors back. No pyproject.toml = project doesn't use Python
# tooling = quiet skip. A missing ruff/ty is a loud failure.
set -u
if ! command -v jq >/dev/null; then
	# Exit 1 (not 2): without jq the stop_hook_active loop guard can't be read.
	echo "python-typecheck: jq is not installed, so this hook cannot run. Install jq." >&2
	exit 1
fi
[[ $(jq -r '.stop_hook_active // false') == true ]] && exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ -f pyproject.toml ]] || exit 0

tool() { # tool <name>: prefer the project venv
	if [[ -x .venv/bin/$1 ]]; then
		echo ".venv/bin/$1"
	elif command -v "$1" >/dev/null; then
		echo "$1"
	else return 1; fi
}
fail=0
report=""
if ruff=$(tool ruff); then
	out=$($ruff check --output-format concise . 2>&1) || {
		fail=1
		report+=$'ruff:\n'"$out"$'\n'
	}
else
	fail=1
	report+=$'ruff is not installed, so lint did NOT run. Tell the user.\n'
fi
if ty=$(tool ty); then
	out=$($ty check --output-format concise --no-progress --color never 2>&1) || {
		fail=1
		report+=$'ty:\n'"$out"$'\n'
	}
else
	fail=1
	report+=$'ty is not installed, so type checking did NOT run. Tell the user.\n'
fi
((fail)) && {
	printf '%s' "$report" >&2; exit 2
}
exit 0
