# The slow checks

Step 2.2 of `dotfiles-change`. Run each that applies:

- `mise/config.toml` or `mise.lock` changed: `mise install`, then
  `mise lock -g -p linux-x64,linux-arm64,macos-arm64` twice; the second run leaves
  `mise.lock` unchanged (MISE-007). Raise `min_version` to `mise version` when `mise lock`
  ran on a newer mise or the change relies on a newer feature, and pin the same version and
  its installer's sha256 in `.config/dotfiles/install` (MISE-013). Run
  `~/.config/dev-templates/common/check-pins.sh`. Upgrade with plain `mise up`, never
  `--bump`.
- `dev-templates/` changed: `check --network --slow templates`, which sets up throwaway
  projects with the real tools and runs their `scripts/check` (TMPL-002, TMPL-004, D-074);
  see "Testing changes here" in `~/.config/dev-templates/AGENTS.md`.
- `nvim/` changed: `check --network --slow editor`, whose tests start the checkout's Neovim
  and install its plugins on the first run (NVIM-007, D-035); for plugin, LSP or treesitter
  changes also `:checkhealth`.
