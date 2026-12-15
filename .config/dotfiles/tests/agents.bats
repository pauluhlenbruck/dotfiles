#!/usr/bin/env bats
# Tests of spec/agents.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# A test without require_live reads the checkout's own tracked files, so a worktree tests its
# branch. The live test reads ~/.claude, which no checkout tracks.

load helpers

readonly CLAUDE_DIR=.config/claude
readonly SETTINGS=.config/claude/settings.json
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
  [[ "${lines[1]}" == '@~/.config/claude/AGENTS.local.md' ]]
}

# bats test_tags=AGENT-001
@test "AGENT-001: the portable instructions CLAUDE.md imports are tracked" {
  dotfiles_git ls-files --error-unmatch .config/agents/AGENTS.md
}

# bats test_tags=AGENT-002
@test "AGENT-002: nothing under ~/.claude is tracked" {
  run -0 dotfiles_git ls-files .claude
  [[ -z "${output}" ]]
}

# bats test_tags=AGENT-002
@test "AGENT-002: ~/.claude holds nothing but child-logs/" {
  local entry
  require_live
  [[ -e "${HOME}/.claude" ]] || return 0
  for entry in "${HOME}/.claude"/* "${HOME}/.claude"/.[!.]* "${HOME}/.claude"/..?*; do
    [[ -e "${entry}" || -L "${entry}" ]] || continue
    if [[ "${entry##*/}" != child-logs ]]; then
      echo "unexpected: ${entry}"
      return 1
    fi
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

# bats test_tags=AGENT-006
@test "AGENT-006: every skill has a tracked relative symlink in .config/claude/skills" {
  local dir name link target mode
  local -a skills=("${SKILLS_DIR}"/*/)
  [[ -d "${skills[0]}" ]]
  for dir in "${skills[@]}"; do
    name="$(basename "${dir}")"
    link="${CLAUDE_DIR}/skills/${name}"
    target="$(readlink "${link}")" || target=""
    if [[ "${target}" != "../../agents/skills/${name}" ]]; then
      echo "${link}: not a symlink to ../../agents/skills/${name}"
      return 1
    fi
    [[ -d "${link}" ]]
    mode="$(dotfiles_git ls-files --stage -- "${link}")"
    if [[ "${mode%% *}" != 120000 ]]; then
      echo "${link}: not tracked as a symlink (${mode:-untracked})"
      return 1
    fi
  done
}

# bats test_tags=AGENT-014
@test "AGENT-014: settings.json sets mode, memory, remote control, model and theme" {
  setting_is '"auto"' .permissions.defaultMode
  setting_is false .autoMemoryEnabled
  setting_is false .remoteControlAtStartup
  setting_is '"opus"' .model
  setting_is '"dark"' .theme
}

# bats test_tags=AGENT-017
@test "AGENT-017: settings.json denies the commands that break an agent prohibition" {
  local rule bad=0
  local -a want=('Bash(* --no-verify*)' 'Bash(* add -A*)' 'Bash(* add --all*)'
    'Bash(* add .)' 'Bash(* add . *)' 'Bash(* commit -a*)' 'Bash(* commit --all*)'
    'Bash(gh *pr merge*)' 'Bash(*DOTFILES_NO_ISSUE*)')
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
