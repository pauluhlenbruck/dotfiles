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
# Drop the former `dotfiles` alias first: re-sourcing in an older shell would
# expand it inside the definition below.
unalias dotfiles 2>/dev/null || true
dotfiles() {
  if [[ "${1-}" == help ]]; then
    nvim "+help ${2:-dotfiles}" +only
  else
    command git --git-dir="${HOME}/.dotfiles" --work-tree="${HOME}" "$@"
  fi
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
