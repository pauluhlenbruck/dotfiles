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
- **NVIM-007** A headless start prints nothing once the plugins are installed from the
  lockfile. In `$HOME` it runs `nvim`; in a worktree or clone, `.config/dotfiles/try nvim`
  (REPO-026). (→ D-035)
  Check: `r=$(pwd -P); if [ "$r" = "$(cd ~ && pwd -P)" ]; then n=(nvim); else n=(.config/dotfiles/try nvim); fi; timeout 600 "${n[@]}" --headless +qa >/dev/null 2>&1; test -z "$(timeout 60 "${n[@]}" --headless +qa 2>&1)"`
- **NVIM-008** Saving a file formats it only with the formatter its project config selects
  (ruff, rustfmt through rust-analyzer, oxfmt, stylua); a file without that config is saved
  unformatted.
- **NVIM-009** The colour column sits one past the line limit set in the project config of the
  file's formatter (ruff `line-length`, rustfmt `max_width`, oxfmt `printWidth`, stylua
  `column_width`). A formatter config that sets no limit gives one warning line and no colour
  column; other filetypes have none. (→ D-034)
