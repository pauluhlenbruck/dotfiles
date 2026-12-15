#!/usr/bin/env bats
# Tests of spec/git.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# A test without require_live reads the checkout's own tracked files, so a worktree tests its
# branch. A live test reads git's global config in $HOME, which only $HOME's checkout deploys.

load helpers

readonly TRACKED_CONFIG=.config/git/config
readonly TRACKED_IGNORE=.config/git/ignore

# new_repo: creates an empty repository under $BATS_TEST_TMPDIR and prints its path.
new_repo() {
  local repo="${BATS_TEST_TMPDIR:?}/repo"
  git init -q "${repo}" || return 1
  printf '%s\n' "${repo}"
}

# bats test_tags=GIT-001
@test "GIT-001: the tracked config sets no identity and no credential helper" {
  [[ -f "${TRACKED_CONFIG}" ]]
  run -1 git config --file "${TRACKED_CONFIG}" --get-regexp '^(user|credential)\.'
}

# bats test_tags=GIT-001
@test "GIT-001: the tracked config includes config.local last" {
  run -0 git config --file "${TRACKED_CONFIG}" --list
  [[ "${lines[-1]}" == include.path=config.local ]]
}

# bats test_tags=GIT-001
@test "GIT-001: the identity comes from config.local" {
  require_live
  run git config --show-origin --get user.email
  echo "${output}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == "file:${HOME}/.config/git/config.local"$'\t'* ]]
}

# bats test_tags=GIT-003
@test "GIT-003: ~/.gitconfig does not exist" {
  require_live
  [[ ! -e "${HOME}/.gitconfig" && ! -L "${HOME}/.gitconfig" ]]
}

# bats test_tags=GIT-004
@test "GIT-004: the tracked ignore keeps .claude/settings.local.json out of a repository" {
  local repo
  repo="$(new_repo)"
  local -a ignore=(git -C "${repo}" -c core.excludesFile="${DOTFILES_ROOT:?}/${TRACKED_IGNORE}"
    check-ignore -q)
  "${ignore[@]}" .claude/settings.local.json
  "${ignore[@]}" sub/dir/.claude/settings.local.json
  # Only that file: the shared .claude/settings.json stays tracked.
  run -1 "${ignore[@]}" .claude/settings.json
}

# bats test_tags=GIT-004
@test "GIT-004: git ignores .claude/settings.local.json in every repository" {
  local repo
  require_live
  repo="$(new_repo)"
  git -C "${repo}" check-ignore -q .claude/settings.local.json
}
