# shellcheck shell=bash
# Prompt for interactive bash, sourced by ~/.bashrc.
# user@host:dir (git branch), then $ on its own line. Outside tmux the terminal
# title shows user@host: dir.

# Prints " (branch)" inside a git repo (short commit hash when detached),
# nothing elsewhere.
git_branch_suffix() {
  local branch
  branch="$(git symbolic-ref --short -q HEAD 2>/dev/null \
    || git rev-parse --short -q HEAD 2>/dev/null)"
  if [[ -n "${branch}" ]]; then
    printf ' (%s)' "${branch}"
  fi
}

PS1='\[\e[01;32m\]\u@\h\[\e[00m\]:\[\e[01;34m\]\w'
PS1+='\[\e[33m\]$(git_branch_suffix)\[\e[0m\]\n\$ '
case "${TERM}" in
  xterm* | rxvt*) PS1="\[\e]0;\u@\h: \w\a\]${PS1}" ;;
  *) ;; # other terminals get no window title
esac
