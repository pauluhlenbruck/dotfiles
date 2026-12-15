# shellcheck shell=bash
# Helpers of the dotfiles' bats tests (REPO-043, D-072). Every tests/<spec>.bats loads them
# with `load helpers`; bats sources them again for every test.
# The root is the checkout these helpers lie in, three folders above them, as for `check`
# (D-021): $HOME with the bare repo ~/.dotfiles, or a worktree or clone with its own git dir.
# Every test starts in the root.

# Variables that bats sets are written ${VAR:?}: shellcheck does not know them, and an unset one
# fails loudly.
DOTFILES_ROOT="$(cd "${BATS_TEST_DIRNAME:?}/../../.." && pwd -P)"
home="$(cd "${HOME}" && pwd -P)"
if [[ "${DOTFILES_ROOT}" == "${home}" ]]; then
  DOTFILES_ROOT="${HOME}"
  DOTFILES_GIT_DIR="${HOME}/.dotfiles"
else
  DOTFILES_GIT_DIR="$(command git -C "${DOTFILES_ROOT}" rev-parse --absolute-git-dir)"
fi
# The root's git command as a string, for `bash -c` and other programs a test starts.
DOTFILES_GIT="command git --git-dir=${DOTFILES_GIT_DIR} --work-tree=${DOTFILES_ROOT}"
export DOTFILES_ROOT DOTFILES_GIT_DIR DOTFILES_GIT
cd "${DOTFILES_ROOT}" || exit 1

# `run !` and `run -N` need bats 1.5.0; without this call bats warns (BW02).
bats_require_minimum_version 1.5.0

# The root's git command as a function: dotfiles_git <git args>...
dotfiles_git() {
  command git --git-dir="${DOTFILES_GIT_DIR}" --work-tree="${DOTFILES_ROOT}" "$@"
}

# Skips the test with the reason `live` unless the root is $HOME. CI's summaries list these
# skips (REPO-029, REPO-035).
require_live() {
  [[ "${DOTFILES_ROOT}" == "${HOME}" ]] || skip "live"
}

# The list of worktrees temp_worktree added. A function: bats loads the helpers once before
# any test, when $BATS_TEST_TMPDIR is not set yet.
temp_worktrees() {
  printf '%s\n' "${BATS_TEST_TMPDIR:?}/.temp_worktrees"
}

# Adds a detached worktree of HEAD under $BATS_TEST_TMPDIR and prints its path. teardown
# removes it.
temp_worktree() {
  local dir
  dir="$(mktemp -d "${BATS_TEST_TMPDIR:?}/worktree.XXXXXX")" || return 1
  printf '%s\n' "${dir}/w" >>"$(temp_worktrees)"
  dotfiles_git worktree add -q --detach "${dir}/w" HEAD >&2 || return 1
  printf '%s\n' "${dir}/w"
}

# Removes the worktrees temp_worktree added. A test file with its own teardown calls it.
remove_temp_worktrees() {
  local w list
  list="$(temp_worktrees)"
  [[ -f "${list}" ]] || return 0
  while IFS= read -r w; do
    [[ ! -e "${w}" ]] || dotfiles_git worktree remove --force "${w}" || rm -rf "${w}"
  done <"${list}"
  rm -f "${list}"
  dotfiles_git worktree prune
}

# tmux_socket: prints the path of the test's tmux socket, in a folder of its own under /tmp
# that the first call makes. A socket path has at most 104 bytes on macOS, and macOS's
# $TMPDIR alone takes about 50 of them (D-086). remove_tmux_socket removes the folder.
tmux_socket() {
  local -r note="${BATS_TEST_TMPDIR:?}/.tmux_socket"
  local dir
  if [[ ! -f "${note}" ]]; then
    dir="$(mktemp -d /tmp/bats-tmux.XXXXXX)" || return 1
    printf '%s\n' "${dir}" >"${note}"
  fi
  printf '%s/s\n' "$(<"${note}")"
}

# Stops the tmux server on the socket tmux_socket gave, if any, and removes its folder. A test
# file with its own teardown calls it.
remove_tmux_socket() {
  local -r note="${BATS_TEST_TMPDIR:?}/.tmux_socket"
  local dir
  [[ -f "${note}" ]] || return 0
  dir="$(<"${note}")"
  [[ ! -S "${dir}/s" ]] || tmux -S "${dir}/s" kill-server 2>/dev/null || true
  rm -rf "${dir}"
  rm -f "${note}"
}

teardown() {
  remove_tmux_socket
  remove_temp_worktrees
}

# mise_tool_sections: prints each tool of the [tools] table of the root's mise config.toml with a
# tab and "core" or "extras": extras once a line is exactly "# Extras" (MISE-017, MISE-018).
mise_tool_sections() {
  awk '
    /^\[/ { in_tools = ($0 == "[tools]"); next }
    !in_tools { next }
    $0 == "# Extras" { extras = 1; next }
    /^"?[A-Za-z0-9:_.-]+"? *=/ {
      key = $1; sub(/=.*/, "", key); gsub(/"/, "", key)
      print key "\t" (extras ? "extras" : "core")
    }
  ' .config/mise/config.toml
}

# core_tools: prints the core tools (MISE-017), one per line.
core_tools() {
  local sections
  sections="$(mise_tool_sections)" || return 1
  awk -F '\t' '$2 == "core" { print $1 }' <<<"${sections}"
}

# file_mode <path>: prints the permission bits of <path> in octal, such as 700, with GNU stat
# (Linux) or BSD stat (macOS) (D-086).
file_mode() {
  stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"
}

# with_timeout <seconds> <command> [<arg>...]: runs the command and, after <seconds>, sends
# SIGTERM to its process group, as GNU timeout does; macOS has no `timeout` (D-086). Exits as
# the command did.
with_timeout() {
  local -r seconds="$1"
  shift
  local pid watcher rc=0
  # Job control gives the command a process group of its own.
  set -m
  "$@" &
  pid=$!
  set +m
  # The watcher closes bats' fd 3 and kills its sleep when it is killed: bats waits for every
  # process that holds fd 3, and a sleep left behind would hold the run for <seconds>.
  (
    trap 'kill "${sleeper}" 2>/dev/null; exit 0' TERM
    sleep "${seconds}" &
    sleeper=$!
    if wait "${sleeper}"; then
      kill -TERM -- "-${pid}" 2>/dev/null
    fi
  ) </dev/null >/dev/null 2>&1 3>&- &
  watcher=$!
  wait "${pid}" || rc=$?
  kill "${watcher}" 2>/dev/null || true
  wait "${watcher}" 2>/dev/null || true
  return "${rc}"
}
