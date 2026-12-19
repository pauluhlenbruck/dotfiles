#!/usr/bin/env bats
# Tests of spec/shell.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_* from
# bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is unset.
# Most tests start bash as a clean login would (`env -i`) with HOME set to a fake home under
# $BATS_TEST_TMPDIR, whose bash and readline dotfiles are links to the checkout's: they read
# only tracked files, so a worktree tests its branch. A live test starts bash in the real
# $HOME, with the mise tools and the bare repo that only $HOME has.

load helpers

# The PATH of a clean shell: the system's folders, and on a Mac Homebrew's first, so `bash` is
# Homebrew's and not macOS's bash 3.2, which the bash dotfiles do not support (D-087).
CLEAN_PATH=/usr/bin:/bin
if [[ -d /opt/homebrew/bin ]]; then
  CLEAN_PATH="/opt/homebrew/bin:${CLEAN_PATH}"
fi

# fake_home: creates a home under $BATS_TEST_TMPDIR whose bash and readline dotfiles are links
# to the checkout's, and prints its path.
fake_home() {
  local home="${BATS_TEST_TMPDIR:?}/home"
  mkdir -p "${home}/.config" || return 1
  ln -s "${DOTFILES_ROOT:?}/.bash_profile" "${DOTFILES_ROOT}/.bashrc" "${home}/" || return 1
  ln -s "${DOTFILES_ROOT}/.config/bash" "${DOTFILES_ROOT}/.config/readline" \
    "${home}/.config/" || return 1
  # Ubuntu's /etc/bash.bashrc prints a hint about sudo on stdout until this file exists.
  touch "${home}/.sudo_as_admin_successful" || return 1
  (cd "${home}" && pwd -P)
}

# clean <home> [NAME=value]... <command> [<arg>...]: runs the command with nothing in its
# environment but HOME=<home>, PATH=$CLEAN_PATH and the assignments (which may replace PATH),
# and with stdin from /dev/null.
clean() {
  local home="$1"
  shift
  env -i HOME="${home}" PATH="${CLEAN_PATH:?}" "$@" </dev/null
}

# output_is <want>: fails, saying what it got, unless the last `run --separate-stderr` exited 0
# and printed exactly <want> on stdout.
output_is() {
  if [[ "${status:?}" -ne 0 || "${output?}" != "$1" ]]; then
    printf 'exit %s\nstdout: %s\nstderr: %s\nwant:   %s\n' \
      "${status}" "${output}" "${stderr-}" "$1"
    return 1
  fi
}

# ran_ok: fails, saying what it got, unless the last `run --separate-stderr` exited 0.
ran_ok() {
  output_is "${output?}"
}

# visible <prompt>: prints the expanded prompt as the terminal shows it: without what \001 and
# \002 enclose (colours, the title) and without the carriage return that readline puts before
# a newline.
visible() {
  local s="$1"
  while [[ "${s}" == *$'\001'*$'\002'* ]]; do
    s="${s%%$'\001'*}${s#*$'\002'}"
  done
  printf '%s\n' "${s//$'\r'/}"
}

# bound <key> <command>: fails unless a line of the last `run`'s output, as `bind -X` or
# `bind -s` prints it, binds <key> (quoted, e.g. '"\C-r"') to something that runs <command>.
# bash 5.3 prints `"\C-r" "cmd"` for `bind -X`, older bash `"\C-r": "cmd"`.
bound() {
  local line
  for line in "${lines[@]}"; do
    [[ "${line}" != "$1"[:\ ]*"$2"* ]] || return 0
  done
  echo "no binding of $1 to $2"
  return 1
}

# tool_dir <name>: prints the folder of the tool's executable. Not a mise shim's: a shim needs
# the environment that `clean` drops.
tool_dir() {
  local bin
  if ! bin="$(command -v "$1")"; then
    echo "$1 is not on PATH" >&2
    return 1
  fi
  if [[ "${bin}" == */shims/* ]]; then
    bin="$(mise which "$1")" || return 1
  fi
  dirname "${bin}"
}

# path_after_login <home> <PATH>: prints, one per line, the PATH folders that ~/.bash_profile
# leaves, before ~/.bashrc (whose mise adds its own) runs, for a login shell given <PATH>.
path_after_login() {
  local home="$1"
  rm "${home}/.bashrc" || return 1
  touch "${home}/.bashrc" || return 1
  # shellcheck disable=SC2016 # the command is for the shell under test
  clean "${home}" PATH="$2" "${CLEAN_PATH%%:*}/bash" -lc \
    'IFS=: read -ra dirs <<<"${PATH}"; printf "%s\n" "${dirs[@]}"'
}

# bats test_tags=SHELL-001
@test "SHELL-001: a login shell puts ~/.local/bin first on PATH, once" {
  local home path n
  home="$(fake_home)"
  for path in "${CLEAN_PATH}" "${home}/.local/bin:${CLEAN_PATH}" \
    "${CLEAN_PATH}:${home}/.local/bin" "${home}/.local/bin:${CLEAN_PATH}:${home}/.local/bin"; do
    run --separate-stderr path_after_login "${home}" "${path}"
    ran_ok
    n="$(grep -cxF "${home}/.local/bin" <<<"${output}")" || true
    if [[ "${lines[0]}" != "${home}/.local/bin" || "${n}" -ne 1 ]]; then
      printf 'PATH %s became:\n%s\n' "${path}" "${output}"
      return 1
    fi
  done
}

# bats test_tags=SHELL-001
@test "SHELL-001: a login shell puts Homebrew right after ~/.local/bin, once each" {
  local home path dir n
  [[ -d /opt/homebrew/bin && -d /opt/homebrew/sbin ]] || skip "no Homebrew in /opt/homebrew"
  home="$(fake_home)"
  # The second is a tmux pane's login shell after macOS's path_helper (D-087).
  for path in /usr/bin:/bin \
    "/usr/bin:/bin:${home}/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/opt/homebrew/bin"; do
    run --separate-stderr path_after_login "${home}" "${path}"
    ran_ok
    for dir in /opt/homebrew/bin /opt/homebrew/sbin; do
      n="$(grep -cxF "${dir}" <<<"${output}")" || true
      if [[ "${lines[1]}:${lines[2]}" != /opt/homebrew/bin:/opt/homebrew/sbin || "${n}" -ne 1 ]]; then
        printf 'PATH %s became:\n%s\n' "${path}" "${output}"
        return 1
      fi
    done
  done
}

# bats test_tags=SHELL-001
@test "SHELL-001: a login shell reads ~/.bashrc" {
  local home
  home="$(fake_home)"
  rm "${home}/.bashrc"
  echo 'echo bashrc' >"${home}/.bashrc"
  run --separate-stderr clean "${home}" bash -lc true
  output_is bashrc
}

# bats test_tags=SHELL-002
@test "SHELL-002: a clean login shell finds the mise tools" {
  require_live
  run --separate-stderr clean "${HOME}" bash -lc 'command -v uv nvim'
  ran_ok
  [[ "${#lines[@]}" -eq 2 ]]
}

# bats test_tags=SHELL-003
@test "SHELL-003: login and interactive shells give programs the config locations and Neovim" {
  local home want
  home="$(fake_home)"
  want="${home}/.config/readline/inputrc"$'\n'"${home}/.config/mise"$'\n'nvim
  # One printenv per name: BSD printenv takes only one (D-086). git var prints the editor
  # git would open, from the variables a program that opens an editor reads.
  # shellcheck disable=SC2016 # the commands are for the shell under test
  local -r print='for v in INPUTRC MISE_GLOBAL_CONFIG_ROOT; do printenv "${v}"; done
    git var GIT_EDITOR'
  run --separate-stderr clean "${home}" bash -lc "${print}"
  output_is "${want}"
  run --separate-stderr clean "${home}" bash -ic "${print}"
  output_is "${want}"
}

# bats test_tags=SHELL-004
@test "SHELL-004: an interactive shell loads aliases, prompt, then ~/.bashrc.local" {
  local home name
  home="$(fake_home)"
  rm "${home}/.config/bash"
  mkdir "${home}/.config/bash"
  for name in aliases prompt; do
    echo "echo ${name}" >"${home}/.config/bash/${name}.bash"
  done
  echo 'echo local' >"${home}/.bashrc.local"
  run --separate-stderr clean "${home}" bash -ic true
  output_is $'aliases\nprompt\nlocal'
}

# bats test_tags=SHELL-005
@test "SHELL-005: dotfiles runs git on ~/.dotfiles with HOME as work tree" {
  local home
  home="$(fake_home)"
  git init -q --bare "${home}/.dotfiles"
  run --separate-stderr clean "${home}" bash -ic \
    'type -t dotfiles && dotfiles rev-parse --absolute-git-dir --show-toplevel'
  output_is "function"$'\n'"${home}/.dotfiles"$'\n'"${home}"
}

# bats test_tags=SHELL-005
@test "SHELL-005: dotfiles skips a git shell function" {
  local home
  home="$(fake_home)"
  git init -q --bare "${home}/.dotfiles"
  echo 'git() { echo wrapped; }' >"${home}/.bashrc.local"
  run --separate-stderr clean "${home}" bash -ic 'dotfiles rev-parse --absolute-git-dir'
  output_is "${home}/.dotfiles"
}

# bats test_tags=SHELL-005
@test "SHELL-005: dotfiles completes like git" {
  local home
  home="$(fake_home)"
  run --separate-stderr clean "${home}" bash -ic 'complete -p dotfiles'
  ran_ok
  [[ "${output}" == *" -F __git_wrap__git_main dotfiles" ]]
}

# bats test_tags=SHELL-005
@test "SHELL-005: dotfiles reaches the bare repo in \$HOME" {
  require_live
  local git_dir
  git_dir="$(cd "${HOME}/.dotfiles" && pwd -P)"
  run --separate-stderr clean "${HOME}" bash -ic 'dotfiles rev-parse --absolute-git-dir'
  output_is "${git_dir}"
}

# bats test_tags=SHELL-006
@test "SHELL-006: history gets each new command at once, with a timestamp" {
  local home
  home="$(fake_home)"
  # bash -i reads the commands from stdin and shows a prompt (on stderr) before each.
  run --separate-stderr env -i HOME="${home}" PATH="${CLEAN_PATH}" bash -i <<'EOF'
echo one
 echo two
echo one
cat ~/.bash_history
EOF
  # The history file, read before the shell exits, holds only the first command: the space and
  # the repeat kept the others out.
  [[ "${status}" -eq 0 ]]
  [[ "${#lines[@]}" -eq 5 ]]
  [[ "${lines[*]:0:3}" == "one two one" ]]
  [[ "${lines[3]}" =~ ^#[0-9]+$ && "${lines[4]}" == "echo one" ]]
}

# bats test_tags=SHELL-007
@test "SHELL-007: a TERM without terminfo falls back to a common one" {
  local home term want
  home="$(fake_home)"
  for term in tmux-nope:screen-256color screen.nope:screen-256color nope:xterm-256color \
    xterm-256color:xterm-256color; do
    want="${term#*:}"
    run --separate-stderr clean "${home}" TERM="${term%%:*}" bash -ic 'echo "${TERM}"'
    output_is "${want}"
  done
}

# bats test_tags=SHELL-008
@test "SHELL-008: readline uses vi editing mode and shows it by the cursor's shape" {
  local home
  home="$(fake_home)"
  run --separate-stderr clean "${home}" bash -ic 'bind -v'
  ran_ok
  [[ "${output}" == *'set editing-mode vi'* ]]
  [[ "${output}" == *'set show-mode-in-prompt on'* ]]
  # Only the cursor codes (bar, block), each between the markers of a code with no width.
  [[ $'\n'"${output}"$'\n' == *$'\nset vi-ins-mode-string \001\e[6 q\002\n'* ]]
  [[ $'\n'"${output}"$'\n' == *$'\nset vi-cmd-mode-string \001\e[2 q\002\n'* ]]
}

# bats test_tags=SHELL-008
@test "SHELL-008: Tab and Shift-Tab cycle through completions in vi insert mode" {
  local home
  home="$(fake_home)"
  run --separate-stderr clean "${home}" bash -ic \
    'bind -m vi-insert -q menu-complete; bind -m vi-insert -q menu-complete-backward'
  ran_ok
  [[ "${lines[0]}" == *'"\C-i"'* ]]
  [[ "${lines[1]}" == *'"\M-[Z"'* || "${lines[1]}" == *'"\e[Z"'* ]]
}

# bats test_tags=SHELL-008
@test "SHELL-008: the bindings of /etc/inputrc stay in the emacs keymap" {
  local home distro="${BATS_TEST_TMPDIR:?}/distro" ours="${BATS_TEST_TMPDIR}/ours"
  local want=''
  [[ -f /etc/inputrc ]] || skip "no /etc/inputrc"
  # Where fzf is a system package (Omarchy), the clean shell finds it and loads its key
  # bindings (SHELL-013), which take these three keys from readline's defaults.
  if PATH="${CLEAN_PATH:?}" command -v fzf >/dev/null; then
    want+=$'"\\C-r": reverse-search-history\n"\\C-t": transpose-chars'
    want+=$'\n"\\ec": capitalize-word'
  fi
  home="$(fake_home)"
  clean "${home}" INPUTRC=/etc/inputrc bash --norc -ic 'bind -p' >"${distro}" 2>/dev/null
  clean "${home}" bash -ic 'bind -m emacs -p' >"${ours}" 2>/dev/null
  # Without the lines starting with #, which name the functions that are not bound.
  sed '/^#/d' "${distro}" >"${distro}.sorted"
  sed '/^#/d' "${ours}" >"${ours}.sorted"
  LC_ALL=C sort -o "${distro}.sorted" "${distro}.sorted"
  LC_ALL=C sort -o "${ours}.sorted" "${ours}.sorted"
  run --separate-stderr env LC_ALL=C comm -23 "${distro}.sorted" "${ours}.sorted"
  output_is "${want}"
}

# prompt_at <home> <TERM> <PATH> <dir>: prints the prompt an interactive shell shows in <dir>:
# its PROMPT_COMMAND run (where Starship sets PS1), then PS1 expanded.
prompt_at() {
  # shellcheck disable=SC2016 # the commands are for the shell under test
  clean "$1" TERM="$2" PATH="$3" bash -ic \
    'cd "$1" && for c in "${PROMPT_COMMAND[@]}"; do eval "${c}"; done; printf "%s" "${PS1@P}"' \
    prompt "$4"
}

# starship_path: prints a clean PATH with mise's starship first.
starship_path() {
  local dir
  dir="$(tool_dir starship)" || return 1
  printf '%s:%s\n' "${dir}" "${CLEAN_PATH}"
}

# bats test_tags=SHELL-009
@test "SHELL-009: the prompt shows user@host:dir, the branch and \$ on its own line" {
  local home path user host visible hash
  home="$(fake_home)"
  path="$(starship_path)"
  user="$(id -un)"
  host="$(uname -n)"
  host="${host%%.*}"
  git init -q -b trunk "${home}/r"
  # \001 and \002 enclose what does not print: colours and the title.
  run --separate-stderr prompt_at "${home}" screen-256color "${path}" "${home}/r"
  ran_ok
  visible="$(visible "${output}")"
  [[ "${visible}" == "${user}@${host}:~/r (trunk)"$'\n$ ' ]]
  [[ "${output}" != *$'\e]0;'* ]]

  git -C "${home}/r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m t
  git -C "${home}/r" checkout -q --detach
  hash="$(git -C "${home}/r" rev-parse --short HEAD)"
  run --separate-stderr prompt_at "${home}" xterm-256color "${path}" "${home}/r"
  ran_ok
  visible="$(visible "${output}")"
  [[ "${visible}" == "${user}@${host}:~/r (${hash})"$'\n$ ' ]]
  [[ "${output}" == $'\001\e]0;'"${user}@${host}: ~/r"$'\a\002'* ]]

  run --separate-stderr prompt_at "${home}" screen-256color "${path}" /
  ran_ok
  visible="$(visible "${output}")"
  [[ "${visible}" == "${user}@${host}:/"$'\n$ ' ]]
}

# bats test_tags=SHELL-009
@test "SHELL-009: inside a project the prompt shows its runtimes' versions from PATH" {
  local home bin path visible
  home="$(fake_home)"
  bin="${BATS_TEST_TMPDIR:?}/bin"
  mkdir -p "${bin}" "${home}/p" "${home}/p/sub"
  # Stand-ins for the runtimes, each answering its version command as the real one does.
  printf '#!/bin/sh\necho "Python 3.13.1"\n' >"${bin}/python"
  printf '#!/bin/sh\necho v22.1.0\n' >"${bin}/node"
  # Starship runs `rustc -Vv` and needs its host and release lines.
  cat >"${bin}/rustc" <<'EOF'
#!/bin/sh
echo "rustc 1.90.0 (1159e78c4 2026-09-14)"
echo "host: x86_64-unknown-linux-gnu"
echo "release: 1.90.0"
EOF
  printf '#!/bin/sh\necho "go version go1.24.2 linux/amd64"\n' >"${bin}/go"
  chmod +x "${bin}"/*
  touch "${home}/p/pyproject.toml" "${home}/p/package.json" "${home}/p/Cargo.toml" \
    "${home}/p/go.mod"
  path="${bin}:$(starship_path)"

  run --separate-stderr prompt_at "${home}" screen-256color "${path}" "${home}/p"
  ran_ok
  visible="$(visible "${output}")"
  # In the format's order: golang, nodejs, python, rust.
  if [[ "${visible}" != *v1.24.2*v22.1.0*v3.13.1*v1.90.0*$'\n$ ' ]]; then
    printf 'got: %s\n' "${visible}"
    return 1
  fi
  [[ "${visible}" != *v3.13.1*v3.13.1* ]]

  # A folder without a project's files shows no version.
  run --separate-stderr prompt_at "${home}" screen-256color "${path}" "${home}/p/sub"
  ran_ok
  visible="$(visible "${output}")"
  if [[ "${visible}" != *":~/p/sub"$'\n$ ' ]]; then
    printf 'got: %s\n' "${visible}"
    return 1
  fi
}

# bats test_tags=SHELL-009
@test "SHELL-009: starship.toml names every Starship module that shows a version, but package" {
  local bin dir="${BATS_TEST_TMPDIR:?}" module
  bin="$(tool_dir starship)/starship"
  # `module --list` prints a header, then one module a line.
  "${bin}" module --list >"${dir}/modules"
  : >"${dir}/want"
  while read -r module; do
    [[ "${module}" =~ ^[a-z_]+$ && "${module}" != package ]] || continue
    "${bin}" print-config --default "${module}" >"${dir}/default"
    if grep -q '^format = .*version' "${dir}/default"; then
      echo "${module}" >>"${dir}/want"
    fi
  done <"${dir}/modules"
  [[ -s "${dir}/want" ]]
  # The runtime modules are the format's variables after the prompt's fixed ones. Before
  # `format` the output has comments that name variables too.
  STARSHIP_CONFIG="${DOTFILES_ROOT:?}/.config/bash/starship.toml" \
    "${bin}" print-config format >"${dir}/config"
  sed -n '/^format/,$p' "${dir}/config" >"${dir}/format"
  grep -o '[$][a-z_][a-z_]*' "${dir}/format" >"${dir}/vars"
  tr -d '$' <"${dir}/vars" >"${dir}/names"
  grep -vx -e username -e hostname -e directory -e git_branch -e git_commit \
    "${dir}/names" >"${dir}/got"
  LC_ALL=C sort -o "${dir}/want" "${dir}/want"
  LC_ALL=C sort -o "${dir}/got" "${dir}/got"
  run --separate-stderr diff "${dir}/want" "${dir}/got"
  ran_ok
}

# bats test_tags=SHELL-009
@test "SHELL-009: without starship the shell warns and shows user@host:dir and \$" {
  local home user host visible
  ! PATH="${CLEAN_PATH}" command -v starship >/dev/null || skip "starship is a system package here"
  home="$(fake_home)"
  user="$(id -un)"
  host="$(uname -n)"
  host="${host%%.*}"
  run --separate-stderr prompt_at "${home}" screen-256color "${CLEAN_PATH}" /
  ran_ok
  visible="$(visible "${output}")"
  [[ "${visible}" == "${user}@${host}:/"$'\n$ ' ]]
  [[ "${stderr}" == *'starship is missing'* ]]
}

# bats test_tags=SHELL-010
@test "SHELL-010: the bash dotfiles pass shellcheck, shfmt and bash -n" {
  local f
  local -a files=(.bashrc .bash_profile .config/bash/*.bash)
  shellcheck --rcfile .config/dotfiles/.shellcheckrc "${files[@]}"
  shfmt -i 2 -ci -bn -d "${files[@]}"
  for f in "${files[@]}"; do
    bash -n "${f}"
  done
}

# bats test_tags=SHELL-011
@test "SHELL-011: an interactive shell loads the system's bash-completion" {
  local home
  [[ -f /usr/share/bash-completion/bash_completion || -f /etc/bash_completion ]] \
    || [[ -f /opt/homebrew/share/bash-completion/bash_completion ]] \
    || skip "no system bash-completion"
  home="$(fake_home)"
  run --separate-stderr clean "${home}" bash -ic 'echo "${BASH_COMPLETION_VERSINFO[0]-none}"'
  ran_ok
  [[ "${output}" =~ ^[0-9]+$ ]]
}

# bats test_tags=SHELL-011
@test "SHELL-011: a shell in POSIX mode does not load bash-completion" {
  local home
  home="$(fake_home)"
  run --separate-stderr clean "${home}" bash --norc -ic \
    'set -o posix; . ~/.bashrc; echo "${BASH_COMPLETION_VERSINFO[0]-none}"'
  output_is none
}

# bats test_tags=SHELL-012
@test "SHELL-012: dotfiles help opens a help tag in Neovim as the only window" {
  run --separate-stderr bash -c '. .config/bash/aliases.bash && nvim() { printf "%s\n" "$@"; } &&
    dotfiles help && dotfiles help foo'
  output_is $'+help dotfiles\n+only\n+help foo\n+only'
}

# bats test_tags=SHELL-017
@test "SHELL-017: dotfiles check runs the check script with its arguments and status" {
  local home
  home="$(fake_home)"
  mkdir -p "${home}/.config/dotfiles"
  printf '#!/bin/sh\nprintf "%%s\\n" "$@"\nexit 3\n' >"${home}/.config/dotfiles/check"
  chmod +x "${home}/.config/dotfiles/check"
  run --separate-stderr clean "${home}" bash -ic 'dotfiles check --slow "a b"; echo "exit $?"'
  output_is $'--slow\na b\nexit 3'
}

# bats test_tags=SHELL-018
@test "SHELL-018: dotfiles upgrade runs the upgrade script with its arguments and status" {
  local home
  home="$(fake_home)"
  mkdir -p "${home}/.config/dotfiles"
  printf '#!/bin/sh\nprintf "%%s\\n" "$@"\nexit 3\n' >"${home}/.config/dotfiles/upgrade"
  chmod +x "${home}/.config/dotfiles/upgrade"
  run --separate-stderr clean "${home}" bash -ic 'dotfiles upgrade tools "a b"; echo "exit $?"'
  output_is $'tools\na b\nexit 3'
}

# bats test_tags=SHELL-013
@test "SHELL-013: an interactive shell with fzf loads its bindings and keeps Tab" {
  local home dir
  home="$(fake_home)"
  dir="$(tool_dir fzf)"
  # In vi mode (SHELL-008), fzf binds Alt-C to a macro: Ctrl-Z switches to the emacs keymap,
  # where Alt-C runs __fzf_cd__, and back.
  run --separate-stderr clean "${home}" PATH="${CLEAN_PATH}:${dir}" bash -ic \
    'bind -X; bind -s; bind -m emacs -s; declare -F _fzf_path_completion; bind -q menu-complete'
  ran_ok
  echo "${output}"
  bound '"\C-r"' __fzf_history__
  bound '"\C-t"' fzf-file-widget
  bound '"\ec"' '\C-z\ec\C-z'
  bound '"\ec"' __fzf_cd__
  [[ "${output}" == *$'\n_fzf_path_completion\n'* ]]
  [[ "${lines[-1]}" == *'"\C-i"'* ]]
}

# kept_commands <home> <PATH> <command>...: prints the commands an interactive shell keeps of a
# PROMPT_COMMAND that held <command>... before ~/.bashrc ran, one a line, sorted, without the
# prompt's own.
kept_commands() {
  local home="$1" path="$2" commands="${BATS_TEST_TMPDIR:?}/commands"
  shift 2
  # As the system's bashrc leaves it: its guard set and its hooks in PROMPT_COMMAND. A login
  # shell has both from /etc/profile before ~/.bashrc runs.
  # With starship on PATH, as where it is a system package (Omarchy), to see that its hooks and
  # the prompt's title keep the other entries.
  # shellcheck disable=SC2016 # the commands are for the shell under test
  clean "${home}" TERM=xterm-256color PATH="${path}" bash --norc -ic '
    BASHRCSOURCED=Y
    PROMPT_COMMAND=("$@")
    . ~/.bashrc
    printf "%s\n" "${PROMPT_COMMAND[@]}"' kept "$@" >"${commands}.all" || return 1
  # Not the prompt's own entries: the title (SHELL-009), Starship's hooks around the first
  # entry, and the prompt hook that `mise activate` adds where mise is a system package
  # (Omarchy): the clean shell finds it, and the entry is mise's own.
  # shellcheck disable=SC2016 # the title entry as prompt.bash writes it
  grep -vxF 'PS1="\[\e]0;\u@\h: \w\a\]${PS1}"' "${commands}.all" >"${commands}.entries"
  tr ';' '\n' <"${commands}.entries" >"${commands}"
  grep -vx -e _mise_hook_prompt_command -e starship_precmd_pre -e starship_precmd_post -e '' \
    "${commands}" >"${commands}.kept"
  LC_ALL=C sort "${commands}.kept"
}

# bats test_tags=SHELL-014
@test "SHELL-014: the system's title hook leaves PROMPT_COMMAND, other entries stay" {
  local home path hook
  # The hooks of Fedora's /etc/bashrc and Arch Linux's /etc/bash.bashrc: both write the xterm
  # title with the first; inside screen Fedora has the second and Arch the third.
  # shellcheck disable=SC2016 # the commands are for the shell under test
  local -a hooks=(
    'printf "\033]0;%s@%s:%s\007" "${USER}" "${HOSTNAME%%.*}" "${PWD/#$HOME/\~}"'
    'printf "\033k%s@%s:%s\033\\" "${USER}" "${HOSTNAME%%.*}" "${PWD/#$HOME/\~}"'
    'printf "\033_%s@%s:%s\033\\" "${USER}" "${HOSTNAME%%.*}" "${PWD/#$HOME/\~}"'
  )
  home="$(fake_home)"
  path="$(starship_path)"
  for hook in "${hooks[@]}"; do
    # First, as /etc/bashrc and a shell that is no login shell leave it.
    run --separate-stderr kept_commands "${home}" "${path}" "${hook}" keep
    ran_ok
    output_is $'history -a\nkeep'
    # Behind the entries of /etc/profile.d, as in an Arch Linux login shell.
    run --separate-stderr kept_commands "${home}" "${path}" '' before "${hook}" keep
    ran_ok
    output_is $'before\nhistory -a\nkeep'
  done
}

# bats test_tags=SHELL-014
@test "SHELL-014: no PROMPT_COMMAND entry of the system writes a terminal title" {
  local home term opts
  home="$(fake_home)"
  for term in xterm-256color screen-256color; do
    for opts in -ic -lic; do
      # What the entries print, with the system's own bashrc and profile read.
      # shellcheck disable=SC2016 # the commands are for the shell under test
      run --separate-stderr clean "${home}" TERM="${term}" bash "${opts}" \
        'for c in "${PROMPT_COMMAND[@]}"; do eval "${c}"; done'
      ran_ok
      # The xterm title, the window name of screen and tmux, and screen's own message.
      if [[ "${output}" == *$'\e]0;'* || "${output}" == *$'\ek'* || "${output}" == *$'\e_'* ]]; then
        printf 'TERM=%s bash %s printed: %q\n' "${term}" "${opts}" "${output}"
        return 1
      fi
    done
  done
}

# bats test_tags=SHELL-014
@test "SHELL-014: login and other interactive shells run /etc/bashrc without its title hook" {
  local home term opts mark
  [[ -f /etc/bashrc ]] || skip "no /etc/bashrc"
  home="$(fake_home)"
  # The run-once mark /etc/bashrc leaves: Fedora's sets BASHRCSOURCED=Y, macOS's sets none.
  # shellcheck disable=SC2016 # the commands are for the shell under test
  mark="$(clean "${home}" bash --norc -ic '. /etc/bashrc; echo "${BASHRCSOURCED-}"' 2>/dev/null)"
  for term in xterm-256color screen-256color; do
    for opts in -ic -lic; do
      # shellcheck disable=SC2016 # the commands are for the shell under test
      run --separate-stderr clean "${home}" TERM="${term}" bash "${opts}" \
        'echo "${BASHRCSOURCED-}"; printf "%s\n" "${PROMPT_COMMAND[@]}"'
      output_is "${mark}"$'\nhistory -a'
    done
  done
}

# fake_clipboard: creates a folder with a wl-paste that prints "clip" and a wl-copy that
# writes to the file $FAKE_CLIPBOARD, and prints its path.
fake_clipboard() {
  local bin="${BATS_TEST_TMPDIR:?}/clipboard-bin"
  mkdir -p "${bin}" || return 1
  printf '#!/bin/sh\nprintf clip\n' >"${bin}/wl-paste"
  # shellcheck disable=SC2016 # expanded by the fake command, not here
  printf '#!/bin/sh\ncat >"$FAKE_CLIPBOARD"\n' >"${bin}/wl-copy"
  chmod +x "${bin}/wl-paste" "${bin}/wl-copy" || return 1
  echo "${bin}"
}

# bats test_tags=SHELL-015
@test "SHELL-015: Y sends the whole line to the terminal as an OSC 52 copy" {
  local home bin
  home="$(fake_home)"
  bin="$(fake_clipboard)"
  run --separate-stderr clean "${home}" PATH="${bin}:${CLEAN_PATH}" SSH_CONNECTION='1 2 3 4' \
    FAKE_CLIPBOARD="${BATS_TEST_TMPDIR}/copied" bash -ic \
    'bind -m vi-command -X; READLINE_LINE="echo one two"; READLINE_POINT=3; clipboard_copy_line'
  ran_ok
  bound '"Y"' clipboard_copy_line
  # base64 of "echo one two".
  [[ "${lines[-1]}" == *$'\e]52;c;ZWNobyBvbmUgdHdv\a' ]]
  # Over SSH nothing is written to the remote machine's clipboard.
  [[ ! -e "${BATS_TEST_TMPDIR}/copied" ]]
}

# bats test_tags=SHELL-015
@test "SHELL-015: outside SSH, p and P paste the system clipboard after and before the cursor" {
  local home bin
  home="$(fake_home)"
  bin="$(fake_clipboard)"
  # shellcheck disable=SC2016 # expanded by the shell under test
  run --separate-stderr clean "${home}" PATH="${bin}:${CLEAN_PATH}" WAYLAND_DISPLAY=wayland-test \
    bash -ic 'bind -m vi-command -X
      READLINE_LINE=ab; READLINE_POINT=0; clipboard_paste 1
      echo "${READLINE_LINE} ${READLINE_POINT}"
      READLINE_LINE=ab; READLINE_POINT=0; clipboard_paste 0
      echo "${READLINE_LINE} ${READLINE_POINT}"'
  ran_ok
  bound '"p"' 'clipboard_paste 1'
  bound '"P"' 'clipboard_paste 0'
  [[ "${lines[-2]}" == 'aclipb 4' && "${lines[-1]}" == 'clipab 3' ]]
}

# bats test_tags=SHELL-015
@test "SHELL-015: over SSH, p and P stay readline's own" {
  local home bin
  home="$(fake_home)"
  bin="$(fake_clipboard)"
  run --separate-stderr clean "${home}" PATH="${bin}:${CLEAN_PATH}" WAYLAND_DISPLAY=wayland-test \
    SSH_TTY=/dev/pts/0 bash -ic 'bind -m vi-command -X; bind -m vi-command -q vi-put'
  ran_ok
  echo "${output}"
  [[ "${output}" != *clipboard_paste* && "${lines[-1]}" == *'"P"'*'"p"'* ]]
}

# bats test_tags=SHELL-016
@test "SHELL-016: a WAYLAND_DISPLAY whose socket exists stays as it is" {
  local home socket runtime="${BATS_TEST_TMPDIR:?}/runtime"
  home="$(fake_home)"
  socket="$(tmux_socket)"
  tmux -S "${socket}" -f /dev/null new-session -d
  mkdir -p "${runtime}"
  ln -s "${socket}" "${runtime}/wayland-test"
  # shellcheck disable=SC2016 # expanded by the shell under test
  run --separate-stderr clean "${home}" WAYLAND_DISPLAY=wayland-test \
    XDG_RUNTIME_DIR="${runtime}" bash -c '. ~/.bashrc; echo "${WAYLAND_DISPLAY}"'
  output_is wayland-test
}

# bats test_tags=SHELL-016
@test "SHELL-016: on WSL, a WAYLAND_DISPLAY without a socket becomes WSLg's socket" {
  local home
  [[ -S /mnt/wslg/runtime-dir/wayland-0 ]] || skip "no WSLg socket"
  home="$(fake_home)"
  # shellcheck disable=SC2016 # expanded by the shell under test
  run --separate-stderr clean "${home}" WAYLAND_DISPLAY=wayland-test \
    XDG_RUNTIME_DIR="${BATS_TEST_TMPDIR:?}" bash -c '. ~/.bashrc; echo "${WAYLAND_DISPLAY}"'
  output_is /mnt/wslg/runtime-dir/wayland-0
}
