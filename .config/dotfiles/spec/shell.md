# Spec: Shell

Scope: `.bash_profile`, `.bashrc`, `.config/bash/**`, `.config/readline/**`
Prefix: `SHELL`

- **SHELL-001** Bash login shells read `~/.bash_profile`, which puts `~/.local/bin` on `PATH`
  once and then sources `~/.bashrc`.
- **SHELL-002** Every shell that reads `~/.bashrc`, interactive or not, gets the mise shims on
  `PATH`; interactive shells also get full `mise activate bash`. A clean login shell finds the
  mise tools.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'command -v uv nvim' >/dev/null`
- **SHELL-003** Every shell that reads `~/.bashrc` exports `CLAUDE_CONFIG_DIR=$HOME/.config/claude`,
  `INPUTRC=$HOME/.config/readline/inputrc` and `MISE_GLOBAL_CONFIG_ROOT=$HOME/.config/mise`.
  (→ D-056)
  Check (live): `test "$(env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'echo "$CLAUDE_CONFIG_DIR"')" = "$HOME/.config/claude" && test "$(env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'echo "$CLAUDE_CONFIG_DIR"' </dev/null 2>/dev/null)" = "$HOME/.config/claude" && test "$(env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'echo "$MISE_GLOBAL_CONFIG_ROOT"')" = "$HOME/.config/mise"`
- **SHELL-004** Interactive shells load `~/.config/bash/aliases.bash`, then
  `~/.config/bash/prompt.bash`, then `~/.bashrc.local` last if it exists.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'complete -p dotfiles && bind -q menu-complete' </dev/null >/dev/null 2>&1`
- **SHELL-005** The `dotfiles` function runs `/usr/bin/git --git-dir=$HOME/.dotfiles
  --work-tree=$HOME` with its arguments, except for `help` (SHELL-012), and completes like
  `git`.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'test "$(type -t dotfiles)" = function && dotfiles status >/dev/null' </dev/null >/dev/null 2>&1`
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'complete -p dotfiles' </dev/null 2>/dev/null | grep -q -- '-F __git_wrap__git_main dotfiles$'`
- **SHELL-006** Interactive shells append each command, except repeats and commands starting
  with a space, to `~/.bash_history` as soon as it finishes, with a timestamp.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'test "$HISTCONTROL" = ignoreboth && test -n "$HISTTIMEFORMAT" && [[ $PROMPT_COMMAND == *"history -a" ]]' </dev/null >/dev/null 2>&1`
- **SHELL-007** A `TERM` without a terminfo entry falls back to `screen-256color` (for `tmux*`
  and `screen*`) or `xterm-256color`.
- **SHELL-008** In every readline program, Tab cycles through completions and Shift-Tab cycles
  back; the distro's `/etc/inputrc` bindings stay in effect.
- **SHELL-009** The prompt shows `user@host:dir`, the git branch (short hash when detached), and
  `$` on its own line. On `xterm*` and `rxvt*` terminals it also sets the terminal title to
  `user@host: dir`, as Debian's default `~/.bashrc` does. (→ D-058)
- **SHELL-010** Bash dotfiles follow the Google Shell Style Guide.
  Check: `f=".bashrc .bash_profile .config/bash/*.bash"; shellcheck --rcfile .config/dotfiles/.shellcheckrc $f && shfmt -i 2 -ci -bn -d $f && for x in $f; do bash -n "$x" || exit 1; done`
- **SHELL-011** Interactive shells not in POSIX mode load the system's bash-completion
  (`/usr/share/bash-completion/bash_completion`, else `/etc/bash_completion`) when one exists.
  Check (live): `test ! -f /usr/share/bash-completion/bash_completion -a ! -f /etc/bash_completion || env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'test -n "${BASH_COMPLETION_VERSINFO[0]}"' </dev/null >/dev/null 2>&1`
- **SHELL-012** `dotfiles help` opens the help tag `dotfiles` (REPO-038) in Neovim as the only
  window; `dotfiles help <topic>` opens the tag `<topic>`. (→ D-064)
  Check: `. .config/bash/aliases.bash && nvim() { printf '%s\n' "$@"; } && test "$(dotfiles help)" = "$(printf '+help dotfiles\n+only')" && test "$(dotfiles help foo)" = "$(printf '+help foo\n+only')" && test "$(dotfiles --version)" = "$(/usr/bin/git --version)"`
- **SHELL-013** Interactive shells with `fzf` on `PATH` load its key bindings (Ctrl-R history,
  Ctrl-T files, Alt-C directories) and its `**` completion, after the system's bash-completion
  (SHELL-011). Tab keeps its SHELL-008 binding.
  Check (live): `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'command -v fzf >/dev/null || exit 0; bind -X | grep -q __fzf_history__ && bind -X | grep -q fzf-file-widget && declare -F _fzf_path_completion >/dev/null && bind -q menu-complete | grep -q "\\\\C-i"' </dev/null >/dev/null 2>&1`
