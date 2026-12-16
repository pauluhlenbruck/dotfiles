# dev-templates

Per-language project templates for Python, Rust and TypeScript tooling. No global fallbacks.
Stack: Python (uv, Ruff, ty, pytest), Rust (rustup toolchain, cargo, clippy, rustfmt,
cargo-nextest, cargo-deny), TypeScript (Node, pnpm, TypeScript 7, Oxlint, Oxfmt, Vitest). No
plain JS.

Anything whose version changes a result is pinned in the project, never in mise: Python via
`requires-python` and `.python-version` (uv installs it on first use), Rust via
`rust-toolchain.toml`, Node via `.node-version` and `packageManager`, and ruff, ty, typescript,
oxlint and oxfmt via the lockfile.
Projects never need mise: cargo-nextest and cargo-deny are pinned in CI, collaborators install
them any way.

There is no global Rust toolchain: `cargo` exists only inside a project whose
`rust-toolchain.toml` mise has installed (through rustup, which reads the file with or without
mise).

This file is for changing the templates. Setting up a new project from them, and what such a
project meets, is the `dotfiles-new-project` skill (TMPL-021).

## Principles
- Rules as lint errors: a linter enforces what an instruction file only suggests.
- Projects get copies; nothing here is used in place (TMPL-003).
- Everything for one language lives in its folder; `common/` holds only what is
  language-agnostic and never edited per project, except `shellcheckrc`, which holds the
  project's own exceptions too.
- The templates are an optional starter for a new project and a reference for a strict setup
  (TMPL-023). Setup scripts never overwrite a file the project has, so a second run changes
  nothing.
- Lint and format config is project scope only: no user-level configs (TMPL-005; ruff, ty and
  rustfmt would read them), and no tool runs with its built-in defaults (TMPL-006). The
  project's own configs, its lockfiles and its CI workflow are all that CI and collaborators
  see (TMPL-004). Python's may live in `pyproject.toml` or in `ruff.toml`/`.ruff.toml` and
  `ty.toml` (ty ignores `.ty.toml`).

## Layout
TMPL-001 names what a language folder holds. Each file's header comment says what the file does
and where `setup-project.sh` puts it; `common/setup-lib.sh` does the copying. Listed here is
only what no single file says.

- A required config is tested for in several places, with the same file names: the language's
  scripts (`dev-tool`, `fmt`, `lint`), its hooks and `~/.config/nvim/lua/lsp.lua` (TMPL-006).
  Change them together.
- `python/ruff.toml`, `python/ty.toml` and `rust/Cargo-lints.toml` are not copied but rewritten
  into the project's manifest: `setup-project.sh` prefixes every table header that starts a
  line, and drops the Python templates' leading comment block. Keep both shapes.
- `<language>/claude/settings.json` is plain JSON without comments: `install_claude` merges it
  with `jq`.
- `.shellcheckrc` here links to `common/shellcheckrc` (TMPL-011), so the templates are checked
  with the file their projects get.
- Workflows: the `check` job and each action's pin are the same in every template (TMPL-016,
  TMPL-017), so a change to one goes into all three. Tool versions follow `mise.lock`
  (TMPL-014, MISE-011); `common/check-pins.sh` compares them. The jactionlint steps are
  TMPL-019, TMPL-020 and TMPL-022. Lint one template with
  `jactionlint --no-online --profile pedantic --strict-exit <file>` (TMPL-010).
- `<language>/scripts/{fmt,lint,test}` assume their language, without detection. Bash with
  `set -euo pipefail`; past ~30 lines, move logic to Python run with uv.
- `<language>/claude/hooks/<language>-<what>.sh`: one self-contained script per job; the
  language prefix keeps names unique in a mixed repo's `.claude/hooks/`.

## Hooks
- Per edit (`PostToolUse`, `Edit|Write`): `python-format-lint.sh`, `rust-format.sh`, `typescript-format-lint.sh`. Fast, single file.
- Per turn (`Stop`): `python-typecheck.sh` (ruff + ty), `rust-clippy.sh`, `typescript-typecheck.sh` (tsc + oxlint). Whole project. clippy is Stop-only: no per-file mode, slow, and mid-edit code often doesn't compile.
- `rust-format.sh` takes the edition from `cargo metadata` (resolves `edition.workspace = true`). `rust-clippy.sh` runs `--workspace --all-targets --keep-going` with `CARGO_BUILD_WARNINGS=deny`, without `--locked` (an agent adding a dependency updates `Cargo.lock`).
- Exit codes, the one-time Stop block and the skip rule are TMPL-006 and TMPL-007.

## Rust checks and CI
- `scripts/rust/fmt`: `cargo fmt --all`. `scripts/rust/lint`: clippy (as the Stop hook, plus `--locked`), `cargo doc` with warnings denied (broken doc links), `cargo deny check` (a missing `deny.toml` fails). `scripts/rust/test`: `cargo nextest run` (no tests = failure, exit 4), then `cargo test --doc` when a library target exists (nextest can't run doctests).
- Tools: cargo-nextest and cargo-deny, installed globally by mise (`latest`) as prebuilt binaries. The scripts check presence, not version; CI is the gate.
- Offline: `CARGO_NET_OFFLINE=true scripts/check` (cargo's own switch) also runs cargo-deny `--offline` against its cached advisory database; with no cache it fails loudly.
- CI (`rust/github/workflows/rust.yml`): toolchain from `rust-toolchain.toml` (`rustup toolchain install`); tools via `taiki-e/install-action` at the versions `mise.lock` records; `Swatinem/rust-cache`; a weekly `cargo deny check advisories` (new advisories land without code changes). Optional: cargo-llvm-cov for coverage.
- Not in the stack: cargo-audit (cargo-deny covers advisories), cargo-udeps (nightly), cargo-machete and cargo-shear (cargo's built-in `unused_dependencies` caught more in tests), bacon (no prebuilt binaries; hooks cover the loop), miri (nightly; `unsafe_code` is forbidden by default).

## Testing changes here
- `shellcheck --rcfile common/shellcheckrc` and `shfmt -i 2 -ci -bn -d` (Google Shell Style Guide) on `common/scripts/*`, `common/setup-lib.sh` and every language's `scripts/*`, `setup-project.sh`, `claude/hooks/*` (and `common/check-pins.sh`): both silent.
- `~/.config/dotfiles/check --network --slow templates` (in a worktree: its own
  `.config/dotfiles/check`) sets up a throwaway project per language, and a mixed one with a
  pre-existing `.claude/settings.json`, with the real uv, pnpm and Rust toolchain. It runs each
  project's `scripts/check`, reruns the setup to confirm it changes nothing, and breaks the
  project on purpose (a missing config or tool, a lint finding, unformatted code) to confirm the
  check fails. The tests are the `network`/`slow` ones in `~/.config/dotfiles/tests/templates.bats`;
  extend them when a change adds behavior they do not cover (D-074).

## Gotchas
- oxlint lints `node_modules` when there is no `.gitignore`; the template's `ignorePatterns` prevents that.
- oxfmt exits 2 for an explicit path its `ignorePatterns` exclude; the edit hook passes `--no-error-on-unmatched-pattern`.
- Verify lint names and groups against the installed clippy: `clippy-driver rustc -W help` lists every group's members; an unknown name in `[lints]` only warns (caught by deny-warnings runs).
- Deny warnings with `CARGO_BUILD_WARNINGS=deny` + `--keep-going`, not `-- -D warnings`: the latter stops at the first failing crate of a workspace and hides the rest.
