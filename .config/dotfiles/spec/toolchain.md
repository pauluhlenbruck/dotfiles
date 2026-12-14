# Spec: Toolchain

Scope: `.config/mise/**`
Prefix: `MISE`

- **MISE-001** On the system scope, mise is the only tool installed outside a package manager.
  The OS package manager provides the packages that `.config/dotfiles/install` lists for it in
  a variable `<MANAGER>_PACKAGES` (e.g. `APT_PACKAGES`), one per package manager of the
  supported systems (REPO-039), and besides them only MISE-015's tools. The script installs no
  package that is not in its variable. (→ D-057)
  Check: `f=.config/dotfiles/install; grep -qE "^readonly [A-Z]+_PACKAGES='[a-z0-9 .+-]+'$" $f && ! sed -n '/^install_packages() {$/,/^}$/p' $f | grep -E '^\s*for ' | grep -vqE '^\s*for p in \$\{[A-Z]+_PACKAGES\}; do$' && grep -qE '^install_packages\(\) \{$' $f && ! grep -E 'missing="\$\{missing\}' $f | grep -vqF 'missing="${missing} ${p}"' && ! grep -E '^\s*as_root ' $f | grep -vqE '\$\{missing\}|^\s*as_root [a-z-]+ update '`
- **MISE-015** Besides MISE-001's packages, only these optional system tools come from the OS
  package manager, and only on machines that use them: Podman, the rootless container engine
  (apt: `podman`, `uidmap`, `passt`). Each tool's reason is in the linked decision. None is a
  user-level binary in MISE-004's sense, and `.config/dotfiles/install` installs none of them.
  (→ D-053)
  Check: `! grep -qwE 'podman|uidmap|passt' .config/dotfiles/install`
- **MISE-003** mise updates itself.
  Check: `grep -qx 'self_update.auto = true' .config/mise/config.toml`
- **MISE-004** Every user-level binary (base tools of each language, editor and its language
  servers, CLI utilities, check tools, multiplexers, coding agents) is declared in
  `config.toml`. None is installed with apt, `npm -g`, `pip`, `cargo install` or
  `uv tool install`.
- **MISE-005** Every tool in `config.toml` is `"latest"` (node: `"lts"`). A tool whose upgrade
  can break a tracked config MAY have an exact version instead; its line then ends with a
  `# pin: <reason>` comment. (→ D-002)
  Check: `! sed -n '/^\[tools\]/,/^\[/p' .config/mise/config.toml | grep -vE '^\s*(#|\[|$)' | grep -vE '= "latest"|^node = "lts"|# pin: .+'`
- **MISE-006** `config.toml` declares no Python and no Rust toolchain; repositories pin them.
  (→ D-003, D-008, D-009)
  Check: `! sed -n '/^\[tools\]/,/^\[/p' .config/mise/config.toml | grep -qE '^"?(python|rust)"? ='`
- **MISE-007** `mise.lock` records resolved versions for `linux-x64` and `linux-arm64`, and a
  second `mise lock -g -p linux-x64,linux-arm64` leaves it unchanged. `config.toml`,
  `mise.lock` and `locks/` change together.
  Check: `grep -q 'platforms\.linux-x64' .config/mise/mise.lock && grep -q 'platforms\.linux-arm64' .config/mise/mise.lock`
- **MISE-009** mise follows a repository's `.node-version`, `packageManager` and
  `rust-toolchain.toml`, and activates a uv project's `.venv` once the project is trusted.
  Check: `grep -qx 'idiomatic_version_file_enable_tools = \["node", "pnpm", "rust"\]' .config/mise/config.toml && grep -qx 'python.uv_venv_auto = true' .config/mise/config.toml`
- **MISE-010** rustup is installed by mise the first time a repository with `rust-toolchain.toml`
  needs it, and from then on updates itself. (→ D-008, D-055)
  Check: `grep -qF 'dev-templates/rust/rust-toolchain.toml' .github/workflows/fresh.yml`
- **MISE-016** `mise install`, run from a shell that reads `~/.bashrc`, in a Rust or TypeScript
  repository under `$HOME` follows its version files (MISE-009) and leaves `mise.lock`
  unchanged: the global config's root is `~/.config/mise`, not `$HOME` (SHELL-003). (→ D-056)
  Check: `w=.github/workflows/fresh.yml; grep -qF 'mise.lock changed: mise install in a Rust repository' $w && grep -qF 'mise.lock changed: mise install in a TypeScript repository' $w`
- **MISE-011** The cargo-nextest, cargo-deny, shellcheck, shfmt and uv versions in `mise.lock`
  equal those pinned in the CI workflow templates.
  Check: `MISE_GLOBAL_CONFIG_FILE=.config/mise/config.toml .config/dev-templates/common/check-pins.sh >/dev/null`
- **MISE-012** `mise doctor` reports no problems.
  Check (live): `mise doctor >/dev/null 2>&1`
- **MISE-013** `config.toml` sets `min_version`, no newer than the running mise. When
  `mise.lock` is regenerated on a newer mise, or a change relies on a newer mise feature,
  `min_version` is raised to the running mise's version.
  Check (live): `v="$(sed -n 's/^min_version = "\(.*\)"$/\1/p' .config/mise/config.toml)"; r="$(mise version | cut -d' ' -f1)"; test -n "$v" && test "$(printf '%s\n' "$v" "$r" | sort -V | tail -n1)" = "$r"`
- **MISE-014** `mise up`, `mise install` and `mise lock` resolve `latest` and `lts` only to
  releases at least 7 days old, and mise updates itself only to such a release. A tool that
  needs a younger release (e.g. a security fix) MAY have its exact version, with a
  `# pin: <reason>` comment, until that release is 7 days old. (→ D-043)
  Check: `grep -qx 'minimum_release_age = "7d"' .config/mise/config.toml && grep -qx 'self_update.minimum_release_age = "7d"' .config/mise/config.toml && ! grep -qE '^(install_before|minimum_release_age_excludes) =' .config/mise/config.toml`
