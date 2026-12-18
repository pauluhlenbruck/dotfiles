#!/usr/bin/env bats
# Tests of spec/editor.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# No test here is live: Neovim reads the checkout's own config, in $HOME with plain `nvim` and in
# a worktree or clone through `.config/dotfiles/try nvim` (REPO-026), so a worktree tests its
# branch. The first start in a checkout installs the plugins and tree-sitter parsers from the
# lockfile (D-035), so every test gives a start that may install INSTALL_TIMEOUT, and every test
# that starts the checkout's Neovim is tagged network and slow (NVIM-007): run them with
# `check --network --slow editor`.

load helpers

# The tests that start the checkout's Neovim share its plugins and parsers, which the first start
# installs: this file's tests run one after another (REPO-042).
setup_file() {
  export BATS_NO_PARALLELIZE_WITHIN_FILE=true
}

readonly LOCKFILE=.config/nvim/nvim-pack-lock.json
readonly DOC_DIR=.config/dotfiles/doc
readonly TAGS="${DOC_DIR}/tags"
readonly SPEC_DIR=.config/dotfiles/spec
readonly DECISIONS=.config/dotfiles/decisions.md
readonly INSTALL_TIMEOUT=600
readonly START_TIMEOUT=60

teardown() {
  # The tmux server of tmux_test, if the test started one.
  remove_tmux_socket
  remove_temp_worktrees
}

# checkout_nvim <seconds> <nvim args>...: runs the checkout's Neovim (NVIM-007), killed after
# <seconds>.
checkout_nvim() {
  local seconds="$1"
  shift
  if [[ "${DOTFILES_ROOT:?}" == "${HOME}" ]]; then
    with_timeout "${seconds}" nvim "$@"
  else
    with_timeout "${seconds}" .config/dotfiles/try nvim "$@"
  fi
}

# help_at <subject>: opens `:help <subject>` in the checkout's Neovim and prints
# <real path of the file>:<filetype>:<line under the cursor>.
help_at() {
  checkout_nvim "${INSTALL_TIMEOUT}" --headless -c "help $1" \
    -c 'lua io.write(vim.uv.fs_realpath(vim.fn.expand("%:p")), ":", vim.bo.filetype, ":", vim.fn.getline("."))' \
    +qa 2>&1
}

# tmux_test <tmux args>...: runs tmux against the test's own server, without a config.
tmux_test() {
  local socket
  socket="$(tmux_socket)" || return 1
  tmux -S "${socket}" -f /dev/null "$@"
}

# clipboard_nvim <command>: runs <command> in a clean Neovim with only the checkout's
# remote_clipboard module set up, inside the test's tmux server, without SSH or Wayland.
# $CLIPBOARD_CMD, if set, runs before the setup. $CLIPBOARD_SSH_TTY, if set, is its $SSH_TTY: the
# caller's own is never passed on, so the tests pass in an SSH session too. $CLIPBOARD_TMUX, if
# set, is its $TMUX: empty puts it outside tmux. $CLIPBOARD_WAYLAND, if set, is its
# $WAYLAND_DISPLAY.
clipboard_nvim() {
  local socket
  socket="$(tmux_socket)" || return 1
  TMUX="${CLIPBOARD_TMUX-${socket},1,0}" WAYLAND_DISPLAY="${CLIPBOARD_WAYLAND:-}" \
    SSH_TTY="${CLIPBOARD_SSH_TTY:-}" SSH_CONNECTION='' \
    with_timeout "${START_TIMEOUT}" nvim --clean --headless \
    --cmd 'set rtp^=.config/nvim' --cmd "${CLIPBOARD_CMD:-}" \
    -c 'lua require("remote_clipboard").setup()' -c "$1" +qa 2>&1
}

# fake_wayland: makes clipboard_nvim see Wayland and no macOS, with wl-copy and wl-paste on PATH
# that keep the clipboard in the file $WAYLAND_CLIPBOARD and the primary selection in
# $WAYLAND_CLIPBOARD.primary.
fake_wayland() {
  local bin="${BATS_TEST_TMPDIR:?}/bin" tool
  export WAYLAND_CLIPBOARD="${BATS_TEST_TMPDIR:?}/wayland-clipboard"
  mkdir -p "${bin}"
  : >"${WAYLAND_CLIPBOARD}"
  : >"${WAYLAND_CLIPBOARD}.primary"
  for tool in wl-copy wl-paste; do
    # shellcheck disable=SC2016 # expanded by the fake commands, not here
    printf '%s\n' '#!/bin/sh' 'file="$WAYLAND_CLIPBOARD"' \
      'for arg in "$@"; do [ "$arg" != --primary ] || file="$file.primary"; done' >"${bin}/${tool}"
  done
  # shellcheck disable=SC2016 # expanded by the fake commands, not here
  echo 'cat >"$file"' >>"${bin}/wl-copy"
  # shellcheck disable=SC2016 # expanded by the fake commands, not here
  echo 'cat "$file"' >>"${bin}/wl-paste"
  chmod +x "${bin}/wl-copy" "${bin}/wl-paste"
  export PATH="${bin}:${PATH}"
  export CLIPBOARD_WAYLAND=wayland-test
  hide_macos
}

# fake_macos: makes clipboard_nvim see macOS, with pbcopy and pbpaste on PATH that keep the
# clipboard in the file $MACOS_CLIPBOARD.
fake_macos() {
  local bin="${BATS_TEST_TMPDIR:?}/bin"
  export MACOS_CLIPBOARD="${BATS_TEST_TMPDIR:?}/macos-clipboard"
  mkdir -p "${bin}"
  : >"${MACOS_CLIPBOARD}"
  # shellcheck disable=SC2016 # expanded by the fake commands, not here
  printf '#!/bin/sh\ncat >"$MACOS_CLIPBOARD"\n' >"${bin}/pbcopy"
  # shellcheck disable=SC2016 # expanded by the fake commands, not here
  printf '#!/bin/sh\ncat "$MACOS_CLIPBOARD"\n' >"${bin}/pbpaste"
  chmod +x "${bin}/pbcopy" "${bin}/pbpaste"
  export PATH="${bin}:${PATH}"
  export CLIPBOARD_CMD='lua local has = vim.fn.has; vim.fn.has = function(f) return f == "mac" and 1 or has(f) end'
}

# hide_macos: makes clipboard_nvim see no macOS, so that without Wayland it has no local
# clipboard on a Mac too (D-086).
hide_macos() {
  export CLIPBOARD_CMD='lua local has = vim.fn.has; vim.fn.has = function(f) return f ~= "mac" and has(f) or 0 end'
}

# paste_is <want>: fails, saying what it got, unless the + register reads <want>.
paste_is() {
  local got
  got="$(clipboard_nvim 'lua io.write(vim.fn.getreg("+"))')" || return 1
  if [[ "${got}" != "$1" ]]; then
    echo "+ register: got '${got}', want '$1'"
    return 1
  fi
}

# clipboard_is <want>: fails, saying what it got, unless fake_macos's clipboard holds <want>.
clipboard_is() {
  local got
  got="$(cat "${MACOS_CLIPBOARD:?}")" || return 1
  if [[ "${got}" != "$1" ]]; then
    echo "macOS clipboard: got '${got}', want '$1'"
    return 1
  fi
}

# bats test_tags=NVIM-006
@test "NVIM-006: the Lua passes stylua --check" {
  stylua --check .config/nvim/lua .config/nvim/init.lua
}

# bats test_tags=NVIM-007
@test "NVIM-007: every test that starts the checkout's Neovim is tagged network and slow" {
  # A test starts it with checkout_nvim() or help_at(); prints each such test without both tags.
  # shellcheck disable=SC2016 # $0 and $1 are awk's fields, not the shell's
  run -0 awk '
    /^# bats test_tags=/ { tags = "," substr($0, 18) "," }
    /^@test / { name = $0; starts = 0 }
    name != "" && /(checkout_nvim|help_at) / { starts = 1 }
    /^}$/ && name != "" {
      if (starts && !(tags ~ /,network,/ && tags ~ /,slow,/)) print FILENAME ": " name
      name = ""
    }
  ' "${BATS_TEST_FILENAME:?}"
  echo "${output}"
  [[ -z "${output}" ]]
}

# bats test_tags=NVIM-007,network,slow
@test "NVIM-007: a headless start that installs from the lockfile leaves it unchanged" {
  local before="${BATS_TEST_TMPDIR:?}/lockfile"
  cp "${LOCKFILE}" "${before}"
  checkout_nvim "${INSTALL_TIMEOUT}" --headless +qa >/dev/null 2>&1
  diff -u "${before}" "${LOCKFILE}"
}

# bats test_tags=NVIM-007,network,slow
@test "NVIM-007: a headless start prints nothing once the plugins are installed" {
  checkout_nvim "${INSTALL_TIMEOUT}" --headless +qa >/dev/null 2>&1
  run -0 checkout_nvim "${START_TIMEOUT}" --headless +qa
  echo "${output}"
  [[ -z "${output}" ]]
}

# bats test_tags=NVIM-010
@test "NVIM-010: in tmux without SSH and Wayland, + reads tmux's current buffer" {
  hide_macos
  tmux_test new-session -d
  tmux_test set-buffer one
  paste_is one
  tmux_test set-buffer two
  paste_is two
}

# bats test_tags=NVIM-010
@test "NVIM-010: copying an empty + keeps tmux's buffers, and + reads empty until a new one" {
  hide_macos
  tmux_test new-session -d
  tmux_test set-buffer one
  run -0 clipboard_nvim 'call setreg("+", "")'
  run -0 tmux_test show-buffer
  [[ "${output}" == one ]]
  paste_is ''
  tmux_test set-buffer two
  paste_is two
}

# bats test_tags=NVIM-005,NVIM-010
@test "NVIM-005: on macOS in tmux, + and * copy to and read the macOS clipboard" {
  fake_macos
  tmux_test new-session -d
  tmux_test set-buffer tmux
  run -0 clipboard_nvim 'call setreg("+", "one")'
  clipboard_is one
  run -0 tmux_test show-buffer
  [[ "${output}" == one ]]
  run -0 clipboard_nvim 'call setreg("*", "two")'
  clipboard_is two
  printf three >"${MACOS_CLIPBOARD}"
  tmux_test set-buffer tmux
  paste_is three
  run -0 clipboard_nvim 'lua io.write(vim.fn.getreg("*"))'
  [[ "${output}" == three ]]
}

# bats test_tags=NVIM-005,NVIM-010
@test "NVIM-010: on macOS over SSH in tmux, + leaves the macOS clipboard and reads tmux's buffer" {
  fake_macos
  export CLIPBOARD_SSH_TTY=/dev/pts/0
  printf mac >"${MACOS_CLIPBOARD}"
  tmux_test new-session -d
  run -0 clipboard_nvim 'call setreg("+", "one")'
  clipboard_is mac
  tmux_test set-buffer two
  paste_is two
}

# bats test_tags=NVIM-005
@test "NVIM-005: outside tmux, a copy goes out through the terminal (OSC 52)" {
  local script="${BATS_TEST_TMPDIR:?}/copy" i
  # Neovim's own terminal is a pane of the test's tmux server, which keeps an OSC 52 copy as
  # a buffer; Neovim itself sees no tmux, SSH, Wayland or macOS.
  cat >"${script}" <<'EOF2'
#!/bin/sh
exec env -u TMUX WAYLAND_DISPLAY= SSH_TTY= SSH_CONNECTION= nvim --clean \
  --cmd 'set rtp^=.config/nvim' \
  --cmd 'lua local has = vim.fn.has; vim.fn.has = function(f) return f ~= "mac" and has(f) or 0 end' \
  -c 'lua require("remote_clipboard").setup()' -c 'call setreg("+", "one")' +qa
EOF2
  chmod +x "${script}"
  tmux_test new-session -d
  tmux_test set -g set-clipboard on
  tmux_test new-window -c "${PWD}" "${script}"
  for ((i = 0; i < START_TIMEOUT * 10; i++)); do
    run tmux_test show-buffer
    [[ "${status}" -ne 0 ]] || break
    sleep 0.1
  done
  echo "${output}"
  [[ "${status}" -eq 0 && "${output}" == one ]]
}

# bats test_tags=NVIM-005,NVIM-010
@test "NVIM-005: outside tmux and SSH, + and * copy to and read Wayland's clipboard and primary" {
  fake_wayland
  export CLIPBOARD_TMUX=''
  run -0 clipboard_nvim 'call setreg("+", "one")'
  run -0 clipboard_nvim 'call setreg("*", "two")'
  [[ "$(<"${WAYLAND_CLIPBOARD}")" == one && "$(<"${WAYLAND_CLIPBOARD}.primary")" == two ]]
  printf three >"${WAYLAND_CLIPBOARD}"
  paste_is three
  run -0 clipboard_nvim 'lua io.write(vim.fn.getreg("*"))'
  [[ "${output}" == two ]]
}

# bats test_tags=NVIM-005,NVIM-010
@test "NVIM-010: over SSH outside tmux, + leaves Wayland's clipboard and reads the last copy" {
  fake_wayland
  export CLIPBOARD_TMUX='' CLIPBOARD_SSH_TTY=/dev/pts/0
  printf remote >"${WAYLAND_CLIPBOARD}"
  run -0 clipboard_nvim 'call setreg("+", "one") | lua io.write(vim.fn.getreg("+"))'
  [[ "${output}" == one ]]
  [[ "$(<"${WAYLAND_CLIPBOARD}")" == remote ]]
  paste_is ''
}

# bats test_tags=NVIM-011
@test "NVIM-011: a commit that changes only lockfile revs changes nothing outside nvim" {
  local commit lockfile_lines outside
  for commit in $(dotfiles_git log --format=%H -- "${LOCKFILE}"); do
    # The lockfile's changed lines, without the +++ and --- headers.
    lockfile_lines="$(dotfiles_git diff-tree -p --root --no-commit-id "${commit}" \
      -- "${LOCKFILE}" | grep '^[-+] ')" || true
    if grep -qv '"rev":' <<<"${lockfile_lines}"; then
      continue
    fi
    outside="$(dotfiles_git diff-tree -r --root --no-commit-id --name-only "${commit}" \
      | grep -v '^\.config/nvim/')" || true
    if [[ -n "${outside}" ]]; then
      echo "${commit} changes only lockfile revs and also: ${outside}"
      return 1
    fi
  done
}

# bats test_tags=NVIM-013,network,slow
@test "NVIM-013: :help dotfiles opens the checkout's help file and regenerates a missing tags" {
  rm -f "${TAGS}"
  run -0 help_at dotfiles
  [[ "${output}" == "${DOTFILES_ROOT:?}/${DOC_DIR}/dotfiles.txt:"* ]]
  [[ -f "${TAGS}" ]]
}

# bats test_tags=NVIM-013,network,slow
@test "NVIM-013: a start regenerates a tags older than the help files" {
  help_at dotfiles >/dev/null
  touch -t 200001010000 "${TAGS}"
  run -0 checkout_nvim "${INSTALL_TIMEOUT}" --headless +qa
  echo "${output}"
  [[ -z "${output}" ]]
  [[ "${TAGS}" -nt "${DOC_DIR}/dotfiles.txt" ]]
}

# bats test_tags=NVIM-014,network,slow
@test "NVIM-014: :help of a rule ID opens its spec file at the rule, as Markdown" {
  run -0 help_at REPO-036
  [[ "${output}" == "${DOTFILES_ROOT:?}/${SPEC_DIR}/repo.md:markdown:- **REPO-036** "* ]]
}

# bats test_tags=NVIM-014,network,slow
@test "NVIM-014: :help of a decision ID opens decisions.md at its heading, as Markdown" {
  run -0 help_at D-061
  [[ "${output}" == "${DOTFILES_ROOT:?}/${DECISIONS}:markdown:## D-061 "* ]]
}

# bats test_tags=NVIM-014,network,slow
@test "NVIM-014: a start regenerates a tags older than decisions.md or a spec file" {
  local newer
  for newer in "${DECISIONS}" "${SPEC_DIR}/editor.md"; do
    help_at dotfiles >/dev/null
    touch "${newer}"
    run -0 checkout_nvim "${INSTALL_TIMEOUT}" --headless +qa
    [[ "${TAGS}" -nt "${newer}" ]] || {
      echo "tags not regenerated after ${newer} changed"
      return 1
    }
  done
}
