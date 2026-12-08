# shellcheck shell=bash
# ~/.bash_profile: read by bash login shells instead of ~/.profile.
# Style: Google Shell Style Guide (shfmt -i 2 -ci -bn).
# Sets PATH first, then runs the interactive setup in ~/.bashrc.

case ":${PATH}:" in
  *":${HOME}/.local/bin:"*) ;;
  *) PATH="${HOME}/.local/bin:${PATH}" ;;
esac
export PATH

if [[ -f "${HOME}/.bashrc" ]]; then
  # shellcheck source=/dev/null
  . "${HOME}/.bashrc"
fi
