# shellcheck shell=bash
# ~/.bashrc: read by interactive non-login shells, and by login shells through
# ~/.bash_profile. Style: Google Shell Style Guide (shfmt -i 2 -ci -bn).
# Aliases and prompt live in ~/.config/bash/. Machine-specific setup goes in
# ~/.bashrc.local (untracked), sourced at the end.

# Readline settings for every program that uses readline (bash, python, psql).
export INPUTRC="${HOME}/.config/readline/inputrc"

# Neovim for every program that opens an editor (git, readline's `v`, crontab).
# Without these, they fall back to the distro's `editor`, often nano.
export EDITOR=nvim
export VISUAL=nvim

# WSL: systemd sets XDG_RUNTIME_DIR to /run/user/<uid>, but WSLg's Wayland socket
# is in /mnt/wslg/runtime-dir, so the name in WAYLAND_DISPLAY finds no socket and
# wl-paste and wl-copy fail. Wayland also takes a full path (SHELL-016).
if [[ -n "${WAYLAND_DISPLAY-}" && "${WAYLAND_DISPLAY}" != /*
  && ! -S "${XDG_RUNTIME_DIR-}/${WAYLAND_DISPLAY}"
  && -S /mnt/wslg/runtime-dir/wayland-0 ]]; then
  export WAYLAND_DISPLAY=/mnt/wslg/runtime-dir/wayland-0
fi

# mise: the global config's root is its own folder, not $HOME, so a repository
# under $HOME with only rust-toolchain.toml or .node-version never writes its
# toolchain into the global mise.lock (D-056). mise reads it only from the
# environment. https://mise.jdx.dev/configuration/settings.html#global_config_root
export MISE_GLOBAL_CONFIG_ROOT="${HOME}/.config/mise"

# mise: runtimes and CLI tools (pins in ~/.config/mise/config.toml; installed by
# ~/.config/dotfiles/install). Shims go on PATH for every shell that reads this
# file, including non-interactive ones (scripts, editors, agents), which never
# show a prompt and so never run the prompt hook of `mise activate`.
# Interactive shells add full activation further down; it keeps the shims on
# PATH behind the real tool directories.
# https://mise.jdx.dev/dev-tools/shims.html
if command -v mise >/dev/null 2>&1; then
  mise_bin="$(command -v mise)"
elif [[ -x "${HOME}/.local/bin/mise" ]]; then
  mise_bin="${HOME}/.local/bin/mise"
fi
# Each init script is run only if the command that prints it succeeds.
if [[ -n "${mise_bin:-}" ]] && shell_init="$("${mise_bin}" activate bash --shims)"; then
  eval "${shell_init}"
fi
unset shell_init

# Everything below is for interactive shells only.
case $- in
  *i*) ;;
  *) return ;;
esac

# Fedora: its bash reads no system bashrc by itself, and its /etc/profile sources
# /etc/bashrc only in login shells (umask, /etc/profile.d such as vte.sh). Its
# guard variable stops a second run. Before the settings below, so they win.
# Not in POSIX mode, as Fedora's /etc/profile: it would load bash-completion.
if [[ -f /etc/bashrc ]] && ! shopt -oq posix; then
  # shellcheck source=/dev/null
  . /etc/bashrc
fi
# Fedora's /etc/bashrc and Arch Linux's /etc/bash.bashrc put a terminal-title
# command in PROMPT_COMMAND: first, or behind /etc/profile.d's entries in an
# Arch login shell. The title is the prompt's (SHELL-009), so it goes. Other
# entries stay (D-080).
for prompt_index in "${!PROMPT_COMMAND[@]}"; do
  case "${PROMPT_COMMAND[prompt_index]}" in
    'printf "\033]0;%s@%s:%s\007" '* | 'printf "\033k%s@%s:%s\033'* | \
      'printf "\033_%s@%s:%s\033'* | \
      /etc/sysconfig/bash-prompt-xterm | /etc/sysconfig/bash-prompt-screen)
      unset 'PROMPT_COMMAND[prompt_index]'
      # Without gaps, so that the first entry is index 0 again.
      PROMPT_COMMAND=("${PROMPT_COMMAND[@]}")
      break
      ;;
    *) ;;
  esac
done
unset prompt_index

# A TERM without a terminfo entry here (e.g. tmux-256color over ssh to an older
# host) breaks clear, less and vim: fall back to the closest entry every host
# has.
if ! infocmp "${TERM}" >/dev/null 2>&1; then
  case "${TERM}" in
    tmux* | screen*) TERM=screen-256color ;;
    *) TERM=xterm-256color ;;
  esac
fi

# History. Every command is appended to ~/.bash_history as soon as it finishes
# (`history -a` in PROMPT_COMMAND, below), so new shells see the commands of
# every tmux tab and a killed tab loses nothing. Running shells keep their own
# up-arrow history.
HISTCONTROL=ignoreboth # skip duplicates and commands starting with a space
HISTSIZE=10000
HISTFILESIZE=20000
HISTTIMEFORMAT='%F %T ' # timestamps in `history` and in the file
shopt -s histappend
shopt -s checkwinsize

if command -v dircolors >/dev/null 2>&1 && shell_init="$(dircolors -b)"; then
  eval "${shell_init}"
fi
unset shell_init

# Completion. Tab and Shift-Tab behaviour is set in the inputrc (see top).
# Not twice: Fedora's /etc/bashrc loads it already, through /etc/profile.d.
if ! shopt -oq posix && [[ -z "${BASH_COMPLETION_VERSINFO-}" ]]; then
  if [[ -f /usr/share/bash-completion/bash_completion ]]; then
    # shellcheck source=/dev/null
    . /usr/share/bash-completion/bash_completion
  elif [[ -f /etc/bash_completion ]]; then
    # shellcheck source=/dev/null
    . /etc/bash_completion
  elif [[ -f /opt/homebrew/share/bash-completion/bash_completion ]]; then
    # macOS: Homebrew's bash-completion@2 (D-087).
    # shellcheck source=/dev/null
    . /opt/homebrew/share/bash-completion/bash_completion
  fi
fi

# mise: full activation for interactive shells (updates PATH and [env] at each
# prompt).
if [[ -n "${mise_bin:-}" ]] && shell_init="$("${mise_bin}" activate bash)"; then
  eval "${shell_init}"
fi
unset mise_bin shell_init

# fzf: Ctrl-R history, Ctrl-T files, Alt-C directories, `**<Tab>` completion.
# After bash-completion, whose completions fzf wraps; it leaves Tab alone.
# Files come from fzf's built-in walker (no FZF_DEFAULT_COMMAND).
if command -v fzf >/dev/null 2>&1 && shell_init="$(fzf --bash)"; then
  eval "${shell_init}"
fi
unset shell_init

# Runs after mise's prompt hook, which `mise activate` put into PROMPT_COMMAND.
PROMPT_COMMAND[0]="${PROMPT_COMMAND[0]:+${PROMPT_COMMAND[0]};}history -a"

# Aliases, then prompt. Fixed order, not a glob.
for bash_snippet in aliases prompt; do
  if [[ -f "${HOME}/.config/bash/${bash_snippet}.bash" ]]; then
    # shellcheck source=/dev/null
    . "${HOME}/.config/bash/${bash_snippet}.bash"
  fi
done
unset bash_snippet

if [[ -f "${HOME}/.bashrc.local" ]]; then
  # shellcheck source=/dev/null
  . "${HOME}/.bashrc.local"
fi
