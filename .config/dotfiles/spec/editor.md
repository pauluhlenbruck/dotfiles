# Spec: Editor

Scope: `.config/nvim/**`
Prefix: `NVIM`

- **NVIM-001** Plugins are installed with `vim.pack` and pinned in `nvim-pack-lock.json`; a
  plugin change changes the lockfile in the same commit.
- **NVIM-002** Plugin build steps (tree-sitter parser updates, the telescope-fzf-native `make`)
  run on installs from the lockfile on a fresh machine as well as on updates. A headless start
  waits until the tree-sitter parsers are installed. (→ D-035)
- **NVIM-003** Linters, formatters and their language servers (ruff, ty, rust-analyzer, tsc,
  oxlint, oxfmt, stylua) attach only under their project config. All but stylua run only from
  the project (`.venv/bin`, `node_modules/.bin`, the project toolchain's rustup proxy), never
  from `PATH`; stylua runs from mise. A missing config or binary gives one warning line and no
  attach. Outside a uv project, ruff and ty run via `uvx`. (→ D-004, D-033)
- **NVIM-004** Editor-only language servers from mise (bashls, yamlls, jsonls, marksman, taplo,
  lua_ls) never format; bashls runs neither shellcheck nor shfmt.
- **NVIM-005** Copies reach the local Wayland clipboard and attached terminals (OSC 52). The
  clipboard is never read with OSC 52.
- **NVIM-006** Lua follows `stylua.toml`.
  Check: `stylua --check .config/nvim/lua .config/nvim/init.lua`
- **NVIM-007** A headless start that installs the plugins from the lockfile leaves the
  lockfile unchanged, and a headless start prints nothing once the plugins are installed. In
  `$HOME` it runs `nvim`; in a worktree or clone, `.config/dotfiles/try nvim` (REPO-026).
  (→ D-035, D-046)
  Check: `r=$(pwd -P); if [ "$r" = "$(cd ~ && pwd -P)" ]; then n=(nvim); else n=(.config/dotfiles/try nvim); fi; l=.config/nvim/nvim-pack-lock.json; c=$(mktemp); trap 'rm -f "$c"' EXIT; cp "$l" "$c"; timeout 600 "${n[@]}" --headless +qa >/dev/null 2>&1; o=$(timeout 60 "${n[@]}" --headless +qa 2>&1); test -z "$o" && diff -u "$c" "$l"`
- **NVIM-008** Saving a file formats it only with the formatter its project config selects
  (ruff, rustfmt through rust-analyzer, oxfmt, stylua); a file without that config is saved
  unformatted.
- **NVIM-009** The colour column sits one past the line limit set in the project config of the
  file's formatter (ruff `line-length`, rustfmt `max_width`, oxfmt `printWidth`, stylua
  `column_width`). A formatter config that sets no limit gives one warning line and no colour
  column; other filetypes have none. (→ D-034)
- **NVIM-010** Inside tmux, over SSH or in herdr, pasting the `+` register reads tmux's current
  buffer when Neovim runs in tmux and either over SSH or without a Wayland clipboard; otherwise
  `+` reads the Wayland clipboard and `*` its primary selection. When no clipboard is readable or
  the read fails, a paste returns this Neovim's last copy to that register. In tmux, copying an
  empty `+` register keeps tmux's buffers, and `+` reads empty until tmux has a new buffer.
  `vim.g.remote_clipboard_osc52 = false` turns off reading and writing tmux's buffer.
  Check: `d=$(mktemp -d); trap 'tmux -S "$d/s" kill-server 2>/dev/null; rm -rf "$d"' EXIT; t() { tmux -S "$d/s" -f /dev/null "$@"; }; r() { TMUX="$d/s,1,0" WAYLAND_DISPLAY= SSH_TTY= SSH_CONNECTION= HERDR_PANE_ID= nvim --clean --headless --cmd 'set rtp^=.config/nvim' -c 'lua require("remote_clipboard").setup()' -c "$1" +qa 2>&1; }; g='lua io.write(vim.fn.getreg("+"))'; t new-session -d && t set-buffer one && a=$(r "$g") && r 'call setreg("+", "")' && b=$(r "$g") && c=$(t show-buffer) && t set-buffer two && e=$(r "$g") && test "$a/$b/$c/$e" = one//one/two`
- **NVIM-011** Plugins are updated only by `:packupdate` without `!`, its confirmation buffer
  reviewed and confirmed with `:write`, in `.config/dotfiles/try nvim` in the worktree of a `DEV`
  issue that does nothing else. A commit whose lockfile change touches only `rev` fields changes
  no file outside `.config/nvim/**`. No other start of Neovim changes the lockfile, apart from
  plugin changes (NVIM-001). (→ D-047)
  Check: `l=.config/nvim/nvim-pack-lock.json; for c in $($DOTFILES_GIT log --format=%H -- $l); do $DOTFILES_GIT show --format= $c -- $l | grep '^[-+] ' | grep -qv '"rev":' && continue; o=$($DOTFILES_GIT diff-tree --root --no-commit-id --name-only -r $c | grep -v '^\.config/nvim/'); [ -z "$o" ] || { printf '%s: %s\n' $c "$o"; exit 1; }; done`
- **NVIM-012** Debuggers run from the project's own toolchain, never from a debugger or
  interpreter installed globally on `PATH`: Python's debugpy runs through
  `uv run --with debugpy` in the project's environment, and its tests through the project's
  pytest. (→ D-004)
- **NVIM-013** Neovim appends to its runtimepath the `dotfiles` folder next to its config
  folder, so `:help` finds the help files (REPO-038) of the checkout its config comes from. At
  startup, when `dotfiles/doc/tags` is missing or older than the `doc` folder or a file in it,
  Neovim regenerates it with `:helptags`; it prints nothing unless that fails. (→ D-062)
  Check: `r=$(pwd -P); if [ "$r" = "$(cd ~ && pwd -P)" ]; then n=(nvim); else n=(.config/dotfiles/try nvim); fi; d=.config/dotfiles/doc; h() { timeout 600 "${n[@]}" --headless -c 'help dotfiles' -c 'lua io.write(vim.uv.fs_realpath(vim.fn.expand("%:p")))' +qa 2>&1; }; rm -f $d/tags && test "$(h)" = "$r/$d/dotfiles.txt" && test -f $d/tags && touch -d 2000-01-01 $d/tags && test "$(h)" = "$r/$d/dotfiles.txt" && test $d/tags -nt $d/dotfiles.txt`
- **NVIM-014** `dotfiles/doc/tags` also tags every spec rule ID, opening its spec file at the
  rule, and every decision ID `D-NNN`, opening `decisions.md` at its heading, so `:help` and
  CTRL-] reach them; those files open as Markdown. Neovim also regenerates `doc/tags` when it is
  older than the `spec` folder, a file in it or `decisions.md`. (→ D-063)
  Check: `r=$(pwd -P); if [ "$r" = "$(cd ~ && pwd -P)" ]; then n=(nvim); else n=(.config/dotfiles/try nvim); fi; d=.config/dotfiles; h() { timeout 600 "${n[@]}" --headless -c "help $1" -c 'lua io.write(vim.uv.fs_realpath(vim.fn.expand("%:p")), ":", vim.bo.filetype, ":", vim.fn.getline("."))' +qa 2>&1; }; h dotfiles >/dev/null && touch $d/decisions.md && a=$(h REPO-036) && b=$(h D-061) && [[ "$a" == "$r/$d/spec/repo.md:markdown:- **REPO-036** "* && "$b" == "$r/$d/decisions.md:markdown:## D-061 "* ]] && test $d/doc/tags -nt $d/decisions.md`
