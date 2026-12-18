# shellcheck shell=bash
# Prompt for interactive bash, sourced by ~/.bashrc (SHELL-009, D-094).
# Starship draws it from starship.toml next to this file: user@host:dir (git
# branch), the project's runtime versions, then $ on its own line. Outside tmux
# the terminal title shows user@host: dir (D-058).

export STARSHIP_CONFIG="${HOME}/.config/bash/starship.toml"

if command -v starship >/dev/null 2>&1 \
  && starship_init="$(starship init bash)"; then
  eval "${starship_init}"
  unset starship_init
  # Runs after Starship has set PS1 (its hook wraps PROMPT_COMMAND[0]).
  # shellcheck disable=SC2016 # the title's PS1 is expanded at each prompt, not now
  case "${TERM}" in
    xterm* | rxvt*) PROMPT_COMMAND+=('PS1="\[\e]0;\u@\h: \w\a\]${PS1}"') ;;
    *) ;; # other terminals get no window title
  esac
else
  # A missing tool fails loudly: mise installs starship (MISE-017).
  echo 'prompt.bash: starship is missing or failed; run mise install' >&2
  PS1='\u@\h:\w\n\$ '
fi
