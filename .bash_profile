# shellcheck shell=bash
# ~/.bash_profile: read by bash login shells instead of ~/.profile.
# Style: Google Shell Style Guide (shfmt -i 2 -ci -bn).
# Sets PATH first, then runs the interactive setup in ~/.bashrc.

# ~/.local/bin, then Homebrew's folders where they exist, go first on PATH, each
# once; ones already on PATH move to the front. On macOS, /etc/profile's
# path_helper puts the system's folders ahead of an inherited PATH (as in a tmux
# pane), where /bin/bash 3.2 would shadow Homebrew's bash (D-087).
for path_dir in /opt/homebrew/sbin /opt/homebrew/bin "${HOME}/.local/bin"; do
  if [[ "${path_dir}" == /opt/homebrew/* && ! -d "${path_dir}" ]]; then
    continue
  fi
  path_rest=":${PATH}:"
  while [[ "${path_rest}" == *":${path_dir}:"* ]]; do
    path_rest="${path_rest//:"${path_dir}":/:}"
  done
  path_rest="${path_rest#:}"
  path_rest="${path_rest%:}"
  PATH="${path_dir}${path_rest:+:${path_rest}}"
done
unset path_dir path_rest
export PATH

if [[ -f "${HOME}/.bashrc" ]]; then
  # shellcheck source=/dev/null
  . "${HOME}/.bashrc"
fi
