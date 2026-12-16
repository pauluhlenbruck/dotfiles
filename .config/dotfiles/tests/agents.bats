#!/usr/bin/env bats
# Tests of spec/agents.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# A test without require_live reads the checkout's own tracked files, so a worktree tests its
# branch. No test here reads the live ~/.claude.

load helpers

readonly CLAUDE_DIR=.claude
readonly SETTINGS=.claude/settings.json
readonly SKILLS_DIR=.config/agents/skills

# setting_is <want> <jq path>: fails, saying what it got, unless the tracked settings.json
# holds <want> (compact JSON, e.g. '"auto"' or false) at <jq path>.
setting_is() {
  local want="$1" path="$2" got
  got="$(jq -c "${path}" "${SETTINGS}")" || return 1
  if [[ "${got}" != "${want}" ]]; then
    echo "${SETTINGS} ${path}: got ${got}, want ${want}"
    return 1
  fi
}

# bats test_tags=AGENT-001
@test "AGENT-001: CLAUDE.md only imports AGENTS.md, then AGENTS.local.md" {
  run -0 cat "${CLAUDE_DIR}/CLAUDE.md"
  [[ "${#lines[@]}" -eq 2 ]]
  [[ "${lines[0]}" == '@~/.config/agents/AGENTS.md' ]]
  [[ "${lines[1]}" == '@~/.claude/AGENTS.local.md' ]]
}

# bats test_tags=AGENT-001
@test "AGENT-001: the portable instructions CLAUDE.md imports are tracked" {
  dotfiles_git ls-files --error-unmatch .config/agents/AGENTS.md
}

# bats test_tags=AGENT-002
@test "AGENT-002: nothing under ~/.config/claude is tracked" {
  run -0 dotfiles_git ls-files .config/claude
  [[ -z "${output}" ]]
}

# bats test_tags=AGENT-002
@test "AGENT-002: a shell that reads .bashrc does not set CLAUDE_CONFIG_DIR" {
  local -r home="${BATS_TEST_TMPDIR:?}/home"
  local mode
  # A home whose bash and readline dotfiles are links to the checkout's.
  mkdir -p "${home}/.config"
  ln -s "${DOTFILES_ROOT:?}/.bash_profile" "${DOTFILES_ROOT}/.bashrc" "${home}/"
  ln -s "${DOTFILES_ROOT}/.config/bash" "${DOTFILES_ROOT}/.config/readline" "${home}/.config/"
  for mode in -lc -ic; do
    run -1 env -i HOME="${home}" PATH="${PATH}" bash "${mode}" 'printenv CLAUDE_CONFIG_DIR' \
      </dev/null
  done
}

# bats test_tags=AGENT-003
@test "AGENT-003: exactly .gitignore, CLAUDE.md, settings.json and dotfiles-* skills are tracked" {
  local path
  local -a want=(.gitignore CLAUDE.md settings.json)
  run -0 dotfiles_git ls-files "${CLAUDE_DIR}"
  for path in "${want[@]}"; do
    [[ " ${lines[*]} " == *" ${CLAUDE_DIR}/${path} "* ]] || {
      echo "not tracked: ${CLAUDE_DIR}/${path}"
      return 1
    }
  done
  local allowed='^(\.gitignore|CLAUDE\.md|settings\.json|skills/dotfiles-[a-z0-9-]+)$'
  for path in "${lines[@]}"; do
    if [[ ! "${path#"${CLAUDE_DIR}"/}" =~ ${allowed} ]]; then
      echo "tracked, but not allowed: ${path}"
      return 1
    fi
  done
}

# bats test_tags=AGENT-003
@test "AGENT-003: the tracked .gitignore is an allowlist that keeps state out" {
  local repo="${BATS_TEST_TMPDIR:?}/repo"
  git init -q "${repo}"
  cp "${CLAUDE_DIR}/.gitignore" "${repo}/.gitignore"
  local -a ignored=(git -C "${repo}" check-ignore -q)
  "${ignored[@]}" .claude.json
  "${ignored[@]}" .credentials.json
  "${ignored[@]}" projects/some-project/session.jsonl
  "${ignored[@]}" settings.local.json
  "${ignored[@]}" skills/another-skill
  run -1 "${ignored[@]}" .gitignore
  run -1 "${ignored[@]}" CLAUDE.md
  run -1 "${ignored[@]}" settings.json
  run -1 "${ignored[@]}" skills/dotfiles-change
}

# bats test_tags=AGENT-004
@test "AGENT-004: settings.json is valid JSON and turns the updater off" {
  jq -e . "${SETTINGS}" >/dev/null
  setting_is '"1"' .env.DISABLE_AUTOUPDATER
}

# bats test_tags=AGENT-004
@test "AGENT-004: settings.json defines no hooks" {
  run -1 jq -e 'has("hooks")' "${SETTINGS}"
}

# skill_links_are <link dir> <target dir>: fails, saying which, unless every skill has a
# symlink <link dir>/<name> to <target dir>/<name> that resolves and is tracked as a symlink.
skill_links_are() {
  local links="$1" targets="$2" dir name link target mode
  local -a skills=("${SKILLS_DIR}"/*/)
  [[ -d "${skills[0]}" ]]
  for dir in "${skills[@]}"; do
    name="$(basename "${dir}")"
    link="${links}/${name}"
    target="$(readlink "${link}")" || target=""
    if [[ "${target}" != "${targets}/${name}" ]]; then
      echo "${link}: not a symlink to ${targets}/${name}"
      return 1
    fi
    [[ -d "${link}" ]] || {
      echo "${link}: does not resolve to a folder"
      return 1
    }
    mode="$(dotfiles_git ls-files --stage -- "${link}")"
    if [[ "${mode%% *}" != 120000 ]]; then
      echo "${link}: not tracked as a symlink (${mode:-untracked})"
      return 1
    fi
  done
}

# bats test_tags=AGENT-006
@test "AGENT-006: every skill has a tracked relative symlink in .claude/skills" {
  skill_links_are "${CLAUDE_DIR}/skills" ../../.config/agents/skills
}

# bats test_tags=AGENT-006
@test "AGENT-006: every skill has a tracked relative symlink in .agents/skills" {
  skill_links_are .agents/skills ../../.config/agents/skills
}

# bats test_tags=AGENT-017
@test "AGENT-017: settings.json denies the commands that break an agent prohibition" {
  local rule bad=0
  local -a want=('Bash(* --no-verify*)' 'Bash(* commit -n*)' 'Bash(* add -A*)'
    'Bash(* add --all*)' 'Bash(* add .)' 'Bash(* add . *)' 'Bash(* commit -a*)'
    'Bash(* commit --all*)'
    'Bash(gh *pr merge*)' 'Bash(gh *issue close*)' 'Bash(*DOTFILES_NO_ISSUE*)')
  for rule in "${want[@]}"; do
    jq -e --arg r "${rule}" '.permissions.deny | index($r) != null' "${SETTINGS}" >/dev/null || {
      echo "${SETTINGS}: permissions.deny lacks ${rule}"
      bad=1
    }
  done
  ((! bad))
}

# bats test_tags=AGENT-018
@test "AGENT-018: every SKILL.md has valid Agent Skills front matter" {
  local file dir first name desc bad=0
  for file in "${SKILLS_DIR}"/*/SKILL.md; do
    dir="${file%/SKILL.md}"
    dir="${dir##*/}"
    first=''
    read -r first <"${file}" || true
    [[ "${first}" == '---' ]] || {
      echo "${file}: does not start with front matter"
      bad=1
      continue
    }
    if ! name="$(yq --front-matter=extract '.name // ""' "${file}")" \
      || ! desc="$(yq --front-matter=extract '.description // "" | length' "${file}")"; then
      echo "${file}: front matter is not valid YAML"
      bad=1
      continue
    fi
    if [[ "${name}" != "${dir}" ]]; then
      echo "${file}: name '${name}' is not the folder name '${dir}'"
      bad=1
    fi
    if ((${#name} > 64)) || [[ ! "${name}" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
      echo "${file}: name '${name}' breaks the Agent Skills naming rules"
      bad=1
    fi
    if ((desc < 1 || desc > 1024)); then
      echo "${file}: description has ${desc} characters, not 1 to 1024"
      bad=1
    fi
  done
  ((! bad))
}

# bats test_tags=AGENT-018
@test "AGENT-018: every allowed-tools is a space-separated list of tools" {
  local file tools entry bad=0
  local -a entries
  # A tool name, or Name(pattern) without a space; a Bash pattern is a <command>:* prefix.
  local entry_re='^[A-Za-z0-9_.-]+(\([^ ()]+\))?$' bash_re='^Bash\([^ ()]+:\*\)$'
  for file in "${SKILLS_DIR}"/*/SKILL.md; do
    tools="$(yq --front-matter=extract '.allowed-tools // "" | tag' "${file}")"
    if [[ "${tools}" != '!!str' ]]; then
      echo "${file}: allowed-tools is ${tools}, not a string"
      bad=1
      continue
    fi
    tools="$(yq --front-matter=extract '.allowed-tools // ""' "${file}")"
    [[ -n "${tools}" ]] || continue
    if [[ "${tools}" == *'  '* || "${tools}" == ' '* || "${tools}" == *' ' ]]; then
      echo "${file}: allowed-tools entries are not separated by single spaces"
      bad=1
    fi
    read -r -a entries <<<"${tools}"
    for entry in "${entries[@]}"; do
      if [[ ! "${entry}" =~ ${entry_re} ]] \
        || [[ "${entry}" == Bash\(* && ! "${entry}" =~ ${bash_re} ]]; then
        echo "${file}: allowed-tools entry '${entry}' is not a tool name, Name(pattern) or Bash(<command>:*)"
        bad=1
      fi
    done
  done
  ((! bad))
}

# bats test_tags=AGENT-019
@test "AGENT-019: only the user starts dotfiles-trim" {
  run -0 yq --front-matter=extract '.disable-model-invocation' \
    "${SKILLS_DIR}/dotfiles-trim/SKILL.md"
  [[ "${output}" == true ]]
}

# bats test_tags=AGENT-020
@test "AGENT-020: only the user starts dotfiles-drift and dotfiles-docs" {
  local skill
  for skill in dotfiles-drift dotfiles-docs; do
    run -0 yq --front-matter=extract '.disable-model-invocation' "${SKILLS_DIR}/${skill}/SKILL.md"
    [[ "${output}" == true ]] || {
      echo "${skill}: disable-model-invocation is ${output}, not true"
      return 1
    }
  done
}

# bats test_tags=AGENT-021
@test "AGENT-021: the instructions, descriptions and skills stay within their caps" {
  local file desc size bad=0
  local LC_ALL=C # ${#desc} counts bytes, as wc -c does
  size="$(wc -c <.config/agents/AGENTS.md)"
  if ((size > 2000)); then
    echo ".config/agents/AGENTS.md: ${size} bytes, more than 2000"
    bad=1
  fi
  for file in "${SKILLS_DIR}"/*/SKILL.md; do
    size="$(wc -c <"${file}")"
    if ((size > 7000)); then
      echo "${file}: ${size} bytes, more than 7000"
      bad=1
    fi
    desc="$(yq --front-matter=extract '.description // ""' "${file}")" || return 1
    if ((${#desc} > 450)); then
      echo "${file}: description has ${#desc} bytes, more than 450"
      bad=1
    fi
  done
  ((! bad))
}

# hook_worktree: prints a temporary worktree of HEAD that holds this checkout's check-on-stop
# and, as its `check`, a stand-in. The stand-in adds a line to the file `runs` beside the
# worktree, prints one passed and one failed test, and exits with the number in the file `rc`
# there. Both files lie outside the worktree, so they are not among its files.
hook_worktree() {
  local w
  w="$(temp_worktree)" || return 1
  cp .config/dotfiles/check-on-stop "${w}/.config/dotfiles/check-on-stop"
  # shellcheck disable=SC2016 # the $ belong to the stand-in's source
  printf '%s\n' '#!/bin/sh' 'd="$(dirname "$0")/../../.."' 'echo run >>"${d}/runs"' \
    'echo "ok 1 planted pass"' 'echo "not ok 2 planted failure"' 'exit "$(cat "${d}/rc")"' \
    >"${w}/.config/dotfiles/check"
  chmod +x "${w}/.config/dotfiles/check"
  : >"${w}/../runs"
  printf '%s\n' "${w}"
}

# check_ran <worktree> <n>: fails, saying what it got, unless the stand-in ran <n> times.
check_ran() {
  local got
  got="$(wc -l <"$1/../runs")"
  if ((got != $2)); then
    echo "check ran ${got} time(s), want $2"
    return 1
  fi
}

# hook <worktree> <json> [start]: runs the worktree's check-on-stop with <json> as its input.
hook() {
  "$1/.config/dotfiles/check-on-stop" "${@:3}" <<<"$2"
}

# bats test_tags=AGENT-022
@test "AGENT-022: the project settings define two hooks that run check-on-stop" {
  local -r settings=.config/.claude/settings.json
  run -0 jq -c '.hooks | [keys, (.[] | length, (.[0].hooks | length))]' "${settings}"
  [[ "${output}" == '[["SessionStart","Stop"],1,1,1,1]' ]]
  run -0 jq -r '.hooks.Stop[0].hooks[0] | .type, .timeout, .command' "${settings}"
  [[ "${lines[0]}" == command && "${lines[1]}" == 600 ]]
  # Claude Code sets CLAUDE_PROJECT_DIR to the folder the session started in: .config.
  # shellcheck disable=SC2016 # Claude Code expands the variable
  [[ "${lines[2]}" == '"$CLAUDE_PROJECT_DIR"/dotfiles/check-on-stop' ]]
  run -0 jq -r '.hooks.SessionStart[0].hooks[0] | .type, .command' "${settings}"
  # shellcheck disable=SC2016 # Claude Code expands the variable
  [[ "${lines[0]}" == command
    && "${lines[1]}" == '"$CLAUDE_PROJECT_DIR"/dotfiles/check-on-stop start' ]]
  [[ -x .config/dotfiles/check-on-stop ]]
}

# bats test_tags=AGENT-022
@test "AGENT-022: a session that changes no file never runs check" {
  local w
  w="$(hook_worktree)"
  echo 1 >"${w}/../rc"
  # Files that check never ran on, changed before the session starts.
  echo '# changed' >>"${w}/.config/bash/aliases.bash"
  run -0 hook "${w}" '{"session_id":"a","source":"startup"}' start
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  [[ -z "${output}" ]]
  check_ran "${w}" 0
}

# bats test_tags=AGENT-022
@test "AGENT-022: the hook runs check once for each state the session leaves the files in" {
  local w
  w="$(hook_worktree)"
  echo 0 >"${w}/../rc"
  run -0 hook "${w}" '{"session_id":"a","source":"startup"}' start
  echo '# changed' >>"${w}/.config/bash/aliases.bash"
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  check_ran "${w}" 1
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  check_ran "${w}" 1
  echo new >"${w}/.config/bash/untracked"
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  check_ran "${w}" 2
  rm "${w}/.config/bash/untracked"
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  check_ran "${w}" 3
  # The state check last ran on: no new run, also for a session without a record.
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  run -0 hook "${w}" '{"session_id":"b","stop_hook_active":false}'
  check_ran "${w}" 3
}

# bats test_tags=AGENT-022
@test "AGENT-022: a failing check blocks the stop once, then goes to the user" {
  local w
  w="$(hook_worktree)"
  echo 1 >"${w}/../rc"
  run -0 hook "${w}" '{"session_id":"a","source":"startup"}' start
  echo '# changed' >>"${w}/.config/bash/aliases.bash"
  run --separate-stderr -2 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  [[ -z "${output}" ]]
  [[ "${stderr:?}" == *'not ok 2 planted failure'* && "${stderr}" != *'planted pass'* ]]
  # The retry on unchanged files: no second run, and the failure no longer blocks.
  run --separate-stderr -0 hook "${w}" '{"session_id":"a","stop_hook_active":true}'
  check_ran "${w}" 1
  run -0 jq -r '.systemMessage' <<<"${output}"
  [[ "${output}" == *'not ok 2 planted failure'* && "${output}" != *'planted pass'* ]]
  # A later stop on the same files says nothing and runs nothing.
  run --separate-stderr -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  [[ -z "${output}" && -z "${stderr}" ]]
  check_ran "${w}" 1
  # A retry after another change runs check again and still does not block.
  echo '# again' >>"${w}/.config/bash/aliases.bash"
  run --separate-stderr -0 hook "${w}" '{"session_id":"a","stop_hook_active":true}'
  check_ran "${w}" 2
  run -0 jq -r '.systemMessage' <<<"${output}"
  [[ "${output}" == *'not ok 2 planted failure'* ]]
}

# bats test_tags=AGENT-023
@test "AGENT-023: a start records the files once per session, but not after a compaction" {
  local w sessions first
  w="$(hook_worktree)"
  echo 0 >"${w}/../rc"
  sessions="$(git -C "${w}" rev-parse --absolute-git-dir)/check-on-stop/sessions"
  run --separate-stderr -0 hook "${w}" '{"session_id":"a","source":"startup"}' start
  [[ -z "${output}" ]]
  first="$(<"${sessions}/a")"
  echo '# changed' >>"${w}/.config/bash/aliases.bash"
  # A resumed session keeps its record, so its change still counts.
  run -0 hook "${w}" '{"session_id":"a","source":"resume"}' start
  [[ "$(<"${sessions}/a")" == "${first}" ]]
  run -0 hook "${w}" '{"session_id":"c","source":"compact"}' start
  [[ ! -e "${sessions}/c" ]]
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  check_ran "${w}" 1
  # The stop renewed the record.
  [[ "$(<"${sessions}/a")" != "${first}" ]]
}

# bats test_tags=AGENT-023
@test "AGENT-023: a session without a record counts as having changed the files" {
  local w
  w="$(hook_worktree)"
  echo 0 >"${w}/../rc"
  run -0 hook "${w}" '{"session_id":"a","stop_hook_active":false}'
  check_ran "${w}" 1
  echo '# changed' >>"${w}/.config/bash/aliases.bash"
  run -0 hook "${w}" '{"stop_hook_active":false}'
  check_ran "${w}" 2
}

# bats test_tags=AGENT-023
@test "AGENT-023: a start deletes the records no session renewed for more than 30 days" {
  local w sessions
  w="$(hook_worktree)"
  sessions="$(git -C "${w}" rev-parse --absolute-git-dir)/check-on-stop/sessions"
  run -0 hook "${w}" '{"session_id":"old","source":"startup"}' start
  run -0 hook "${w}" '{"session_id":"kept","source":"startup"}' start
  touch -t 200001010000 "${sessions}/old"
  run -0 hook "${w}" '{"session_id":"a","source":"startup"}' start
  [[ ! -e "${sessions}/old" && -f "${sessions}/kept" && -f "${sessions}/a" ]]
}

# bats test_tags=AGENT-023
@test "AGENT-023: a session id that is no file name is refused" {
  local w
  w="$(hook_worktree)"
  run --separate-stderr -1 hook "${w}" '{"session_id":"../x","source":"startup"}' start
  [[ "${stderr:?}" == *'is no file name'* ]]
}

# bats test_tags=AGENT-022
@test "AGENT-022: without jq the hook exits 1 and says so" {
  local -r bin="${BATS_TEST_TMPDIR:?}/bin"
  local bash_path
  mkdir "${bin}"
  bash_path="$(command -v bash)"
  ln -s "${bash_path}" "${bin}/bash"
  run --separate-stderr -1 env PATH="${bin}" "${bash_path}" .config/dotfiles/check-on-stop \
    <<<'{"stop_hook_active":false}'
  [[ "${stderr:?}" == *'jq is missing'* ]]
}
