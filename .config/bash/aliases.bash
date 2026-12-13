# shellcheck shell=bash
# Aliases for interactive bash, sourced by ~/.bashrc.

alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Bare git repo holding the dotfiles; work tree is $HOME. `dotfiles help
# [topic]` opens the dotfiles' Neovim help instead; git's own is `git help`.
# Drop the former `dotfiles` alias first: re-sourcing in an older shell would
# expand it inside the definition below.
unalias dotfiles 2>/dev/null || true
dotfiles() {
  if [[ "${1-}" == help ]]; then
    nvim "+help ${2:-dotfiles}" +only
  else
    /usr/bin/git --git-dir="${HOME}/.dotfiles" --work-tree="${HOME}" "$@"
  fi
}

# Git completion for `dotfiles`. bash-completion loads git's completion lazily,
# on the first `git <Tab>`, so load it now to get __git_complete.
if ! declare -F __git_complete >/dev/null \
  && [[ -f /usr/share/bash-completion/completions/git ]]; then
  # shellcheck source=/dev/null
  . /usr/share/bash-completion/completions/git
fi
if declare -F __git_complete >/dev/null; then
  __git_complete dotfiles __git_main
fi
