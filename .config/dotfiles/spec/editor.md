# Spec: Editor

Scope: `.config/nvim/**`
Prefix: `NVIM`

- **NVIM-001** Plugins are installed with `vim.pack` and pinned in `nvim-pack-lock.json`; a
  plugin change changes the lockfile in the same commit.
- **NVIM-002** Plugin build steps (tree-sitter parser updates, the telescope-fzf-native `make`)
  run on installs from the lockfile on a fresh machine as well as on updates.
- **NVIM-003** Linters, formatters and their language servers (ruff, ty, rust-analyzer, tsc,
  oxlint, oxfmt, stylua) attach only under their project config and run only from the project
  (`.venv/bin`, `node_modules/.bin`, the project toolchain's rustup proxy), never from `PATH`.
  A missing config or binary gives one warning line and no attach. Outside a uv project, ruff
  and ty run via `uvx`. (→ D-004)
- **NVIM-004** Editor-only language servers from mise (bashls, yamlls, jsonls, marksman, taplo,
  lua_ls) never format; bashls runs neither shellcheck nor shfmt.
- **NVIM-005** Copies reach the local Wayland clipboard and attached terminals (OSC 52). The
  clipboard is never read with OSC 52.
- **NVIM-006** Lua follows `stylua.toml`.
  Check: `stylua --check .config/nvim/lua .config/nvim/init.lua`
- **NVIM-007** A headless start prints nothing.
  Check (live): `test -z "$(timeout 60 nvim --headless +qa 2>&1)"`
