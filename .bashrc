# ~/.bashrc: read by interactive non-login shells (and by login shells through ~/.profile).
# Machine-specific setup goes in ~/.bashrc.local (untracked), sourced at the end.

# mise: runtimes and CLI tools (pins in ~/.config/mise/config.toml; install with
# ~/.config/mise/bootstrap.sh). Shims go on PATH for every shell that reads this file,
# including non-interactive ones (scripts, editors, agents), which never show a prompt and
# so never run the prompt hook of `mise activate`. Interactive shells add full activation
# further down; it keeps the shims on PATH behind the real tool directories.
# https://mise.jdx.dev/dev-tools/shims.html
if command -v mise >/dev/null 2>&1; then
    mise_bin=$(command -v mise)
elif [ -x "$HOME/.local/bin/mise" ]; then
    mise_bin="$HOME/.local/bin/mise"
fi
if [ -n "${mise_bin:-}" ]; then
    eval "$("$mise_bin" activate bash --shims)"
fi

# Everything below is for interactive shells only.
case $- in
    *i*) ;;
    *) return ;;
esac

# A TERM without a terminfo entry here (e.g. tmux-256color over ssh to an older host)
# breaks clear, less and vim: fall back to the closest entry every host has.
if ! infocmp "$TERM" >/dev/null 2>&1; then
    case $TERM in
        tmux* | screen*) TERM=screen-256color ;;
        *) TERM=xterm-256color ;;
    esac
fi

# History. Every command is appended to ~/.bash_history as soon as it finishes (`history -a`
# in PROMPT_COMMAND, below), so new shells see the commands of every tmux tab and a killed
# tab loses nothing. Running shells keep their own up-arrow history.
HISTCONTROL=ignoreboth # skip duplicates and commands starting with a space
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend
shopt -s checkwinsize

# Colours and aliases
if command -v dircolors >/dev/null 2>&1; then
    eval "$(dircolors -b)"
fi
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias dotfiles='/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME'

# Completion: Tab cycles through the candidates, Shift-Tab goes back.
if ! shopt -oq posix; then
    if [ -f /usr/share/bash-completion/bash_completion ]; then
        . /usr/share/bash-completion/bash_completion
    elif [ -f /etc/bash_completion ]; then
        . /etc/bash_completion
    fi
fi
bind 'set show-all-if-ambiguous on'
bind '"\C-i":menu-complete'
bind '"\e[Z":menu-complete-backward'

# mise: full activation for interactive shells (updates PATH and [env] at each prompt).
if [ -n "${mise_bin:-}" ]; then
    eval "$("$mise_bin" activate bash)"
fi
unset mise_bin

# Runs after mise's prompt hook, which `mise activate` put into PROMPT_COMMAND.
PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND;}history -a"

# Prompt: user@host:dir (git branch), then $ on its own line. Outside tmux the terminal
# title shows user@host: dir.
git_branch_suffix() { # " (branch)" inside a git repo, nothing elsewhere
    local branch
    branch=$(git branch 2>/dev/null | sed -n '/\* /s///p')
    if [ -n "$branch" ]; then
        printf ' (%s)' "$branch"
    fi
}
PS1='\[\e[01;32m\]\u@\h\[\e[00m\]:\[\e[01;34m\]\w\[\e[33m\]$(git_branch_suffix)\[\e[0m\]\n\$ '
case $TERM in
    xterm* | rxvt*) PS1="\[\e]0;\u@\h: \w\a\]$PS1" ;;
esac

if [ -f "$HOME/.bashrc.local" ]; then
    . "$HOME/.bashrc.local"
fi
