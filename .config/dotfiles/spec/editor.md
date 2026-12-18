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
- **NVIM-005** Copies to `+` and `*` go out through the terminal (OSC 52), inside and outside
  tmux, locally and over SSH; in tmux a `+` copy also becomes tmux's newest buffer. Outside SSH
  they are also written straight to the system clipboard (Wayland's, or macOS's), so a paste
  right after a copy reads it. The clipboard is never read with OSC 52.
- **NVIM-006** Lua follows `stylua.toml`.
- **NVIM-007** A headless start that installs the plugins from the lockfile leaves the
  lockfile unchanged, and a headless start prints nothing once the plugins are installed. In
  `$HOME` it runs `nvim`; in a worktree or clone, `.config/dotfiles/try nvim` (REPO-026).
  Every test that starts the checkout's Neovim, and so may install the plugins, carries the
  tags `network` and `slow` (REPO-042). (→ D-035, D-046)
- **NVIM-008** Saving a file formats it only with the formatter its project config selects
  (ruff, rustfmt through rust-analyzer, oxfmt, stylua); a file without that config is saved
  unformatted.
- **NVIM-009** The colour column sits one past the line limit set in the project config of the
  file's formatter (ruff `line-length`, rustfmt `max_width`, oxfmt `printWidth`, stylua
  `column_width`). A formatter config that sets no limit gives one warning line and no colour
  column; other filetypes have none. (→ D-034)
- **NVIM-010** Outside SSH, pasting `+` reads the system clipboard (Wayland's, or macOS's) and
  `*` reads Wayland's primary selection, or on macOS the clipboard. Over SSH, or where no
  clipboard is readable, `+` reads tmux's current buffer when Neovim runs in tmux. When neither
  is readable or the read fails, a paste returns this Neovim's last copy to that register. In
  tmux, copying an empty `+` register keeps tmux's buffers, and `+` reads empty until tmux has a
  new buffer. `vim.g.remote_clipboard_osc52 = false` turns off OSC 52 and reading and writing
  tmux's buffer.
- **NVIM-011** Plugins are updated only by `:packupdate` without `!`, its confirmation buffer
  reviewed and confirmed with `:write`, in `.config/dotfiles/try nvim` in the worktree of an
  issue that does nothing else. A commit whose lockfile change touches only `rev` fields changes
  no file outside `.config/nvim/**`. No other start of Neovim changes the lockfile, apart from
  plugin changes (NVIM-001). (→ D-047)
- **NVIM-012** Debuggers run from the project's own toolchain, never from a debugger or
  interpreter installed globally on `PATH`: Python's debugpy runs through
  `uv run --with debugpy` in the project's environment, and its tests through the project's
  pytest. (→ D-004)
- **NVIM-013** Neovim appends to its runtimepath the `dotfiles` folder next to its config
  folder, so `:help` finds the help files (REPO-038) of the checkout its config comes from. At
  startup, when `dotfiles/doc/tags` is missing or older than the `doc` folder or a file in it,
  Neovim regenerates it with `:helptags`; it prints nothing unless that fails. (→ D-062)
- **NVIM-014** `dotfiles/doc/tags` also tags every spec rule ID, opening its spec file at the
  rule, and every decision ID `D-NNN`, opening `decisions.md` at its heading, so `:help` and
  CTRL-] reach them; those files open as Markdown. Neovim also regenerates `doc/tags` when it is
  older than the `spec` folder, a file in it or `decisions.md`. (→ D-063)
