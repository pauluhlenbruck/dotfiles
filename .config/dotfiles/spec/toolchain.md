# Spec: Toolchain

Scope: `.config/mise/**`
Prefix: `MISE`

- **MISE-001** On the system scope, mise is the only tool installed outside a package manager.
  The OS package manager provides the packages that `.config/dotfiles/install` lists for it in
  a variable `<MANAGER>_PACKAGES` (e.g. `APT_PACKAGES`), one per package manager of the
  supported systems (REPO-039), and besides them only MISE-015's tools. The script installs no
  package that is not in its variable. (→ D-057)
- **MISE-015** Besides MISE-001's packages, only these optional system tools come from the OS
  package manager, and only on machines that use them: Podman, the rootless container engine
  (apt: `podman`, `uidmap`, `passt`). Each tool's reason is in the linked decision. None is a
  user-level binary in MISE-004's sense, and `.config/dotfiles/install` installs none of them.
  (→ D-053)
- **MISE-003** mise updates itself.
- **MISE-004** Every user-level binary (base tools of each language, editor and its language
  servers, CLI utilities, check tools, multiplexers, coding agents) is declared in
  `config.toml` or, untracked, in `config.local.toml`. None is installed with apt, `npm -g`,
  `pip`, `cargo install` or `uv tool install`.
- **MISE-017** `config.toml` declares the core tools, which the dotfiles' checks, Neovim, the
  coding agents, the multiplexers and the Python, TypeScript and Rust templates need: `node`,
  `pnpm`, `uv`, `cargo-nextest`, `cargo-deny`, `jq`, `yq`, `shellcheck`, `shfmt`, `bats`,
  `gitleaks`, `jactionlint`, `gh`, `neovim`, `tree-sitter`, `ripgrep`, `fzf`, `stylua`,
  `lua-language-server`, `npm:bash-language-server`, `npm:yaml-language-server`,
  `npm:vscode-langservers-extracted`, `marksman`, `taplo`, `claude`, `herdr` and `tmux`.
  (→ D-077)
- **MISE-018** Every other tool is an extra: in `config.toml` below the line `# Extras` when it
  is tracked, otherwise in `config.local.toml`. An extra needs no rule, decision or manual
  entry, and no tracked file needs it to work. MISE-005's version rule does not apply to it.
  (→ D-077)
- **MISE-019** `mise use -g <tool>` changes no line of `config.toml` but adds the tool's own
  below `# Extras`: `[tools]` has the line `# Extras`, and in every table the keys with the
  same dotted prefix (e.g. `self_update.`) stand together, as mise writes them. (→ D-077)
- **MISE-005** Every core tool (MISE-017) is `"latest"` (node: `"lts"`). A core tool whose
  upgrade can break a tracked config MAY have an exact version instead; its line then ends with
  a `# pin: <reason>` comment. An extra (MISE-018) MAY have any version. (→ D-002, D-077)
- **MISE-006** `config.toml` declares no Python and no Rust toolchain; repositories pin them.
  (→ D-003, D-008, D-009)
- **MISE-007** `mise.lock` records resolved versions for `linux-x64` and `linux-arm64`, and a
  second `mise lock -g -p linux-x64,linux-arm64` leaves it unchanged. `config.toml`,
  `mise.lock` and `locks/` change together.
- **MISE-009** mise follows a repository's `.node-version`, `packageManager` and
  `rust-toolchain.toml`, and activates a uv project's `.venv` once the project is trusted.
- **MISE-010** rustup is installed by mise the first time a repository with `rust-toolchain.toml`
  needs it, and from then on updates itself. (→ D-008, D-055)
- **MISE-016** `mise install`, run from a shell that reads `~/.bashrc`, in a Rust or TypeScript
  repository under `$HOME` follows its version files (MISE-009) and leaves `mise.lock`
  unchanged: the global config's root is `~/.config/mise`, not `$HOME` (SHELL-003). (→ D-056)
- **MISE-011** The cargo-nextest, cargo-deny, shellcheck, shfmt and uv versions in `mise.lock`
  equal those pinned in the CI workflow templates.
- **MISE-012** `mise doctor` reports no problems.
- **MISE-013** `config.toml` sets `min_version`, no newer than the running mise. When
  `mise.lock` is regenerated on a newer mise, or a change relies on a newer mise feature,
  `min_version` is raised to the running mise's version.
- **MISE-014** `mise up`, `mise install` and `mise lock` resolve `latest` and `lts` only to
  releases at least 7 days old, and mise updates itself only to such a release. A tool that
  needs a younger release (e.g. a security fix) MAY have its exact version, with a
  `# pin: <reason>` comment, until that release is 7 days old. (→ D-043)
