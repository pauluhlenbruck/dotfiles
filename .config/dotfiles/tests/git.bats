#!/usr/bin/env bats
# Tests of spec/git.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# A test without require_live reads the checkout's own tracked files, so a worktree tests its
# branch. A live test reads git's global config in $HOME, which only $HOME's checkout deploys.

load helpers

readonly TRACKED_CONFIG=.config/git/config
readonly TRACKED_IGNORE=.config/git/ignore

# config_is <want> <git config args>...: fails, saying what it got, unless `git config <args>`
# succeeds and prints <want>.
config_is() {
  local want="$1" got rc=0
  shift
  got="$(git config "$@")" || rc=$?
  if ((rc != 0)); then
    echo "git config $*: exit ${rc}"
    return 1
  fi
  if [[ "${got}" != "${want}" ]]; then
    echo "git config $*: got '${got}', want '${want}'"
    return 1
  fi
}

# tracked_is <want> <key> [<git config option>...]: config_is on the tracked config.
tracked_is() {
  config_is "$1" --file "${TRACKED_CONFIG}" "${@:3}" --get "$2"
}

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

# bats test_tags=GIT-002
@test "GIT-002: the tracked config makes pull rebase and autostash" {
  tracked_is true pull.rebase --type=bool
  tracked_is true rebase.autoStash --type=bool
}

# bats test_tags=GIT-002
@test "GIT-002: git pull rebases and autostashes" {
  require_live
  config_is true --type=bool --get pull.rebase
  config_is true --type=bool --get rebase.autoStash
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

# bats test_tags=GIT-005
@test "GIT-005: the tracked config reuses resolutions, shows the base and updates refs" {
  tracked_is true rerere.enabled --type=bool
  tracked_is zdiff3 merge.conflictStyle
  tracked_is true rebase.updateRefs --type=bool
}

# bats test_tags=GIT-006
@test "GIT-006: the tracked config sets the upstream on push and prunes on fetch" {
  tracked_is true push.autoSetupRemote --type=bool
  tracked_is true fetch.prune --type=bool
}

# bats test_tags=GIT-007
@test "GIT-007: the tracked config names the first branch main" {
  tracked_is main init.defaultBranch
}
