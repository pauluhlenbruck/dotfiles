# shellcheck shell=bash
# Aliases for interactive bash, sourced by ~/.bashrc.

# macOS's BSD ls colours with -G.
if [[ "${OSTYPE}" == darwin* ]]; then
  alias ls='ls -G'
else
  alias ls='ls --color=auto'
fi
alias grep='grep --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Bare git repo holding the dotfiles; work tree is $HOME. `dotfiles help
# [topic]` opens the dotfiles' Neovim help instead; git's own is `git help`.
# `dotfiles check [args]` and `dotfiles upgrade [args]` run the scripts of
# those names in ~/.config/dotfiles.
# Drop the former `dotfiles` alias first: re-sourcing in an older shell would
# expand it inside the definition below.
unalias dotfiles 2>/dev/null || true
dotfiles() {
  case "${1-}" in
    help) nvim "+help ${2:-dotfiles}" +only ;;
    check | upgrade) "${HOME}/.config/dotfiles/$1" "${@:2}" ;;
    *) command git --git-dir="${HOME}/.dotfiles" --work-tree="${HOME}" "$@" ;;
  esac
}

# Git completion for `dotfiles`. bash-completion loads git's completion lazily,
# on the first `git <Tab>`, so load it now to get __git_complete. On macOS, git
# and its completion come with the Command Line Tools that Homebrew needs.
for git_completion in /usr/share/bash-completion/completions/git \
  /Library/Developer/CommandLineTools/usr/share/git-core/git-completion.bash; do
  if ! declare -F __git_complete >/dev/null && [[ -f "${git_completion}" ]]; then
    # shellcheck source=/dev/null
    . "${git_completion}"
  fi
done
unset git_completion
if declare -F __git_complete >/dev/null; then
  __git_complete dotfiles __git_main
fi

# System clipboard in vi normal mode (SHELL-015). `Y` copies the whole line
# through the terminal (OSC 52), which reaches the clipboard of the machine with
# the terminal, in tmux and over SSH too. Only `Y`: readline's `y` takes a motion,
# and a binding on it would lose the motions.
clipboard_copy_line() {
  local encoded
  encoded="$(printf '%s' "${READLINE_LINE}" | base64)" || return 0
  # GNU base64 wraps its output.
  printf '\e]52;c;%s\a' "${encoded//$'\n'/}"
  # OSC 52 arrives a moment later; the direct write lets a `p` right after read it.
  if [[ -z "${SSH_CONNECTION-}${SSH_TTY-}" ]]; then
    if [[ -n "${WAYLAND_DISPLAY-}" ]] && command -v wl-copy >/dev/null 2>&1; then
      printf '%s' "${READLINE_LINE}" | wl-copy >/dev/null 2>&1
    elif command -v pbcopy >/dev/null 2>&1; then
      printf '%s' "${READLINE_LINE}" | pbcopy >/dev/null 2>&1
    fi
  fi
}

# clipboard_paste <offset>: inserts the system clipboard into the line, <offset>
# characters right of the cursor (1 for `p`, 0 for `P`), and leaves the cursor on
# its last character, as vi does.
clipboard_paste() {
  local text at
  text="$(wl-paste --no-newline 2>/dev/null || pbpaste 2>/dev/null)" || return 0
  [[ -n "${text}" ]] || return 0
  at=$((READLINE_POINT + $1))
  if ((at > ${#READLINE_LINE})); then
    at=${#READLINE_LINE}
  fi
  READLINE_LINE="${READLINE_LINE:0:at}${text}${READLINE_LINE:at}"
  READLINE_POINT=$((at + ${#text} - 1))
}

bind -m vi-command -x '"Y": clipboard_copy_line'
# Over SSH these tools would read the remote machine's clipboard, and without
# them there is none to read: `p` and `P` stay readline's own there.
if [[ -z "${SSH_CONNECTION-}${SSH_TTY-}" ]] \
  && { { [[ -n "${WAYLAND_DISPLAY-}" ]] && command -v wl-paste >/dev/null 2>&1; } \
    || command -v pbpaste >/dev/null 2>&1; }; then
  bind -m vi-command -x '"p": clipboard_paste 1'
  bind -m vi-command -x '"P": clipboard_paste 0'
fi
