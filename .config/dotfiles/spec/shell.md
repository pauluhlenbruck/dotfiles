# Spec: Shell

Scope: `.bash_profile`, `.bashrc`, `.config/bash/**`, `.config/readline/**`
Prefix: `SHELL`

- **SHELL-001** Bash login shells read `~/.bash_profile`, which puts `~/.local/bin` on `PATH`
  once and then sources `~/.bashrc`.
- **SHELL-002** Every shell that reads `~/.bashrc`, interactive or not, gets the mise shims on
  `PATH`; interactive shells also get full `mise activate bash`. A clean login shell finds the
  mise tools.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'command -v uv nvim' >/dev/null`
- **SHELL-003** Every shell that reads `~/.bashrc` exports `CLAUDE_CONFIG_DIR=$HOME/.config/claude`
  and `INPUTRC=$HOME/.config/readline/inputrc`.
  Check (live): `test "$(env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'echo "$CLAUDE_CONFIG_DIR"')" = "$HOME/.config/claude" && test "$(env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'echo "$CLAUDE_CONFIG_DIR"' </dev/null 2>/dev/null)" = "$HOME/.config/claude"`
- **SHELL-004** Interactive shells load `~/.config/bash/aliases.bash`, then
  `~/.config/bash/prompt.bash`, then `~/.bashrc.local` last if it exists.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'complete -p dotfiles && bind -q menu-complete' </dev/null >/dev/null 2>&1`
- **SHELL-005** The `dotfiles` alias runs `/usr/bin/git --git-dir=$HOME/.dotfiles
  --work-tree=$HOME` and completes like `git`.
- **SHELL-006** Interactive shells append each command to `~/.bash_history` as soon as it
  finishes, with a timestamp.
- **SHELL-007** A `TERM` without a terminfo entry falls back to `screen-256color` (for `tmux*`
  and `screen*`) or `xterm-256color`.
- **SHELL-008** In every readline program, Tab cycles through completions and Shift-Tab cycles
  back; the distro's `/etc/inputrc` bindings stay in effect.
- **SHELL-009** The prompt shows `user@host:dir`, the git branch (short hash when detached), and
  `$` on its own line.
- **SHELL-010** Bash dotfiles follow the Google Shell Style Guide.
  Check: `f=".bashrc .bash_profile .config/bash/*.bash"; shellcheck --rcfile .config/dotfiles/.shellcheckrc $f && shfmt -i 2 -ci -bn -d $f && for x in $f; do bash -n "$x" || exit 1; done`
