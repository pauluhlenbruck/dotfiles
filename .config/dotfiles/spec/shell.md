# Spec: Shell

Scope: `.bash_profile`, `.bashrc`, `.config/bash/**`, `.config/readline/**`
Prefix: `SHELL`

- **SHELL-001** Bash login shells read `~/.bash_profile`, which puts `~/.local/bin` first on
  `PATH`, then Homebrew's `/opt/homebrew/bin` and `/opt/homebrew/sbin` where they exist, each
  once, ahead of every other folder, and then sources `~/.bashrc`. (→ D-087)
- **SHELL-002** Every shell that reads `~/.bashrc`, interactive or not, gets the mise shims on
  `PATH`; interactive shells also get full `mise activate bash`. A clean login shell finds the
  mise tools.
- **SHELL-003** Programs started from a shell that reads `~/.bashrc`, interactive or not, find
  the dotfiles' choices in their environment: readline programs read
  `~/.config/readline/inputrc`, mise's global config root is `~/.config/mise`, and programs that
  open an editor for you (git, readline's `v`, `crontab -e`) open Neovim. (→ D-056)
- **SHELL-004** Interactive shells load `~/.config/bash/aliases.bash`, then
  `~/.config/bash/prompt.bash`, then `~/.bashrc.local` last if it exists.
- **SHELL-005** The `dotfiles` function runs `git --git-dir=$HOME/.dotfiles --work-tree=$HOME`
  with its arguments, except for `help` (SHELL-012), `check` (SHELL-017) and `upgrade`
  (SHELL-018), and completes like `git`. It runs the `git` on `PATH`, not a shell function or
  alias of that name.
- **SHELL-006** Interactive shells append each command, except repeats and commands starting
  with a space, to `~/.bash_history` as soon as it finishes, with a timestamp.
- **SHELL-007** A `TERM` without a terminfo entry falls back to `screen-256color` (for `tmux*`
  and `screen*`) or `xterm-256color`.
- **SHELL-008** Readline uses vi editing mode; the cursor is a bar in vi insert mode and a block
  in normal mode, and the prompt shows no mode text. In every readline program, Tab cycles through completions and Shift-Tab cycles back in vi insert mode; the
  distro's `/etc/inputrc` bindings stay in effect in the emacs keymap.
- **SHELL-009** Starship draws the prompt from `~/.config/bash/starship.toml`: `user@host:dir`,
  the git branch (short hash when detached), inside a project the version of each runtime
  Starship finds for it, and `$` on its own line. Its runtimes are every Starship module whose
  default format shows a version, except `package`. On `xterm*` and `rxvt*` terminals the
  prompt also sets the terminal title to `user@host: dir`, as Debian's default `~/.bashrc`
  does. Without `starship` on `PATH`, the shell warns on stderr and the prompt is
  `user@host:dir` and `$` on its own line. (→ D-058, D-094)
- **SHELL-010** Bash dotfiles follow the Google Shell Style Guide.
- **SHELL-011** Interactive shells not in POSIX mode load the system's bash-completion
  (`/usr/share/bash-completion/bash_completion`, else `/etc/bash_completion`, else
  `/opt/homebrew/share/bash-completion/bash_completion`) when one exists. (→ D-087)
- **SHELL-012** `dotfiles help` opens the help tag `dotfiles` (REPO-038) in Neovim as the only
  window; `dotfiles help <topic>` opens the tag `<topic>`. (→ D-064)
- **SHELL-013** Interactive shells with `fzf` on `PATH` load its key bindings (Ctrl-R history,
  Ctrl-T files, Alt-C directories) and its `**` completion, after the system's bash-completion
  (SHELL-011). Tab keeps its SHELL-008 binding.
- **SHELL-014** Interactive shells not in POSIX mode on a system with `/etc/bashrc` (Fedora)
  run it once, before their own settings. Interactive shells remove the terminal-title command
  that Fedora's `/etc/bashrc` or Arch Linux's `/etc/bash.bashrc` puts in `PROMPT_COMMAND`,
  wherever it stands there; the title is SHELL-009's. Every other `PROMPT_COMMAND` entry stays.
  (→ D-080)
- **SHELL-015** In bash's vi normal mode, `Y` copies the whole line to the system clipboard
  through the terminal (OSC 52). Outside SSH, where the system clipboard can be read
  (`wl-paste`, `pbpaste`), `p` and `P` paste it after and before the cursor; otherwise they keep
  readline's own paste.
- **SHELL-016** On WSL, when `WAYLAND_DISPLAY` names a socket that does not exist and WSLg's
  socket `/mnt/wslg/runtime-dir/wayland-0` does, every shell that reads `~/.bashrc` sets
  `WAYLAND_DISPLAY` to that path, so Wayland programs (`wl-paste`, `wl-copy`) reach WSLg.
- **SHELL-017** `dotfiles check` runs `~/.config/dotfiles/check` with the arguments after
  `check` and exits with its status. (→ D-064)
- **SHELL-018** `dotfiles upgrade` runs `~/.config/dotfiles/upgrade` with the arguments after
  `upgrade` and exits with its status. (→ D-064)
