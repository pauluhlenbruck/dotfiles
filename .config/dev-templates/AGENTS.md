# dev-templates

Copy-paste templates and global fallbacks for Python, Rust and TypeScript tooling.
Stack: Python (uv, Ruff, ty, pytest), Rust (rustup toolchain, cargo, clippy,
rustfmt, cargo-nextest, cargo-deny), TypeScript (Node, pnpm,
TypeScript 7, Oxlint, Oxfmt, Vitest). No plain JS. Runtimes and global CLIs come from mise:
pins in `~/.config/mise/config.toml`, new machines via `~/.config/mise/bootstrap.sh`.
Python versions are the exception: uv owns them, never mise. Projects pin via `requires-python`
and `.python-version`, and uv installs that Python on first use. There is no user-scope default.
Rust: mise pins the global toolchain; each project pins its own in `rust-toolchain.toml`, which
rustup reads with or without mise. mise's `idiomatic_version_file_enable_tools = ["rust"]` makes
mise follow that file; without it mise's `RUSTUP_TOOLCHAIN` silently overrides it. Projects never
need mise: cargo-nextest and cargo-deny are pinned in CI, collaborators install them any way.

## Principles
- Strictest practical setup: everything on, then explicit, commented exclusions.
- Rules as lint errors: a linter enforces what an instruction file only suggests.
- This folder is the source of truth. Edit here, never the symlinks.
- Hooks are project-level only. Never add them to `~/.claude/settings.json`.
- No CLAUDE.md instructions for formatting/linting; hooks enforce it.
- Every repo gets an AGENTS.md (commands, conventions, what not to touch) and `scripts/check`.
- Every Rust project carries `rust-toolchain.toml`, the `[lints]` tables, `clippy.toml`, `deny.toml`, `.config/nextest.toml`, the CI workflow, a committed `Cargo.lock` (the scripts pass `--locked`), and `publish = false` unless it is published. Same reasoning as Python: CI and collaborators see only what the repo holds. `rust/setup-project.sh` writes all of it; `scripts/` and `.claude/` are still copied by hand.
- Every Python project carries its own ruff and ty config in `pyproject.toml` (`[tool.ruff]`, `[tool.ty]`), copied from `python/ruff.toml` and `python/ty.toml`. The user-level fallbacks in `~/.config` exist only on dev machines: without project config, CI and other people lint with the loose defaults and pass code that fails locally. Done by hand per project; no script writes it.

## Layout
- `python/ruff.toml`: `select = ["ALL"]` + conflict list. Symlinked to `~/.config/ruff/ruff.toml` (real global fallback; nvim LSP uses it).
- `python/ty.toml`: `all = "error"`. Symlinked to `~/.config/ty/ty.toml`, which ty reads as user-level config in every project; project `[tool.ty]` settings override it per key.
- `python/install-dev-deps.sh`: run in a project after `uv init`; adds ruff, ty and pytest as dev dependencies so `uv.lock` pins them. The global ruff/ty from mise are only a fallback for files outside projects.
- `rust/rustfmt.toml`: symlinked to `~/.config/rustfmt/rustfmt.toml` (real global fallback). Near rustfmt defaults; copying it into projects is optional.
- `rust/Cargo-lints.toml`: paste into `Cargo.toml` (workspace: `[workspace.lints.*]`, members `[lints] workspace = true`, which allows no member overrides). rustc lints, cargo's built-in `unused_dependencies`, clippy `all+pedantic+nursery+cargo` + picked `restriction` lints, incl. `allow_attributes[_without_reason]`: suppressions are `#[expect(lint, reason = "...")]`. Levels stay `warn`; checks deny warnings. Never enable all of `restriction`. No global fallback.
- `rust/clippy.toml`: lint options (unwrap/expect/panic/print allowed in tests; `avoid-breaking-exported-api = false`). Levels never go here.
- `rust/deny.toml`: cargo-deny policy: advisories (unmaintained, yanked), permissive licence allow list, wildcard and source bans. Unknown keys are errors, so keep it to keys the installed version knows.
- `rust/rust-toolchain.toml`: exact channel + clippy, rustfmt, rust-analyzer (editors start it through rustup's proxy, i.e. the project toolchain's copy). MSRV goes in `Cargo.toml` `rust-version`.
- `rust/nextest.toml`: copy as `.config/nextest.toml`. `ci` profile (no fail-fast, JUnit), selected in CI by `NEXTEST_PROFILE=ci`.
- `rust/setup-project.sh`: run in a project root after `cargo new`/`cargo init`; copies the configs and the workflow if missing, appends the lints (as `[workspace.lints.*]` in a workspace root), adds `publish = false`, creates `Cargo.lock`. Never overwrites; safe to rerun.
- `rust/check-pins.sh`: fails if the Rust pins drift apart: mise's `rust`, `cargo-nextest`, `cargo-deny`, `shellcheck`, `shfmt` against `rust-toolchain.toml` and `github/workflows/rust.yml`. Run after bumping any of them.
- `github/workflows/rust.yml`: copy as `.github/workflows/rust.yml`. Runs `scripts/check`; MSRV job (libraries only); weekly advisories job. Actions pinned by commit SHA, tools by exact version. Check with `actionlint` (not pinned: `mise exec aqua:rhysd/actionlint@<version> -- actionlint <file>`).
- `typescript/oxlintrc.json`: copy as `.oxlintrc.json`. All categories but `nursery`/`restriction`, picked `restriction` rules, type-aware via `oxlint-tsgolint`. Never enable all of `restriction`: it contradicts itself. No global fallback.
- `typescript/oxfmtrc.json`: copy as `.oxfmtrc.json`. Symlinked to `~/.config/oxfmt/oxfmtrc.json`; oxfmt has no native global fallback, so nvim and hooks pass `-c` when the project has no config.
- `typescript/tsconfig.json`, `install-dev-deps.sh`: run the script in a project after `pnpm init`; it installs deps (incl. vitest, which `scripts/test` runs) and copies the three configs if missing. Then run `scripts/fmt` once: oxfmt sorts the `package.json` that `pnpm init` wrote.
- `scripts/{check,fmt,lint,test}`: copy into a repo's `scripts/`. `check` = shellcheck + shfmt on `scripts/`, then `fmt --check`, `lint`, `test`. Each runs only the languages whose project file exists; delete unused blocks. Python tools run via `dev_tool`: `uv sync --locked`, then only the project venv's binary, so a stale or missing `uv.lock` or a tool missing from the dev dependencies fails loudly instead of falling back to a global copy (plain `uv run ruff` would silently use the global one). TypeScript runs `pnpm install --frozen-lockfile` before `pnpm exec`: a stale or missing `pnpm-lock.yaml` fails the same way. Bash with `set -euo pipefail`; past ~30 lines, move logic to Python run with uv.
- `claude/settings.json`: template, deliberately invalid JSON (commented blocks). Uncomment the languages used, delete the rest and all comments, drop trailing commas.
- `claude/hooks/<lang>-<what>.sh`: one self-contained script per language and job; no dispatcher, no trigger in the name.

## Hooks
- Per edit (`PostToolUse`, `Edit|Write`): `python-format-lint.sh`, `rust-format.sh`, `typescript-format-lint.sh`. Fast, single file.
- Per turn (`Stop`): `python-typecheck.sh` (ruff + ty), `rust-clippy.sh`, `typescript-typecheck.sh` (tsc + oxlint). Whole project. clippy is Stop-only: no per-file mode, slow, and mid-edit code often doesn't compile.
- `rust-format.sh` takes the edition from `cargo metadata` (resolves `edition.workspace = true`). `rust-clippy.sh` runs `--workspace --all-targets --keep-going` with `CARGO_BUILD_WARNINGS=deny`, without `--locked` (an agent adding a dependency updates `Cargo.lock`).
- Exit 2 feeds stderr back to Claude. Stop hooks block once: when `stop_hook_active` is set (Claude is already retrying) they rerun the checks and report what remains to the user as JSON `systemMessage` with exit 0, so they cannot loop and never pass silently.
- Skip rule: project config absent (no `pyproject.toml`/`Cargo.toml`/`tsconfig.json`/`.oxlintrc.json`) = quiet skip. Config present but binary missing, or `jq` missing = loud failure (exit 2; Stop hooks without `jq` exit 1).
- Prefer project-local binaries (`.venv/bin`, `node_modules/.bin`) over global ones.
- Tested by feeding scripts simulated stdin in sample projects, not yet in a live Claude Code session.

## Rust checks and CI
- `scripts/fmt`: `cargo fmt --all`. `scripts/lint`: clippy (as the Stop hook, plus `--locked`), `cargo doc` with warnings denied (broken doc links), `cargo deny check` (a missing `deny.toml` fails). `scripts/test`: `cargo nextest run` (no tests = failure, exit 4), then `cargo test --doc` when a library target exists (nextest can't run doctests).
- Tools: cargo-nextest and cargo-deny, pinned globally in mise as prebuilt binaries. The scripts check presence, not version; CI is the gate.
- Offline: `CARGO_NET_OFFLINE=true scripts/check` (cargo's own switch) also runs cargo-deny `--offline` against its cached advisory database; with no cache it fails loudly.
- CI (`github/workflows/rust.yml`): toolchain from `rust-toolchain.toml` (`rustup toolchain install`); tools via `taiki-e/install-action` at the versions mise pins; `Swatinem/rust-cache`; a weekly `cargo deny check advisories` (new advisories land without code changes); libraries keep the MSRV job, applications delete it. Optional: cargo-llvm-cov for coverage.
- Not in the stack: cargo-audit (cargo-deny covers advisories), cargo-udeps (nightly), cargo-machete and cargo-shear (cargo's built-in `unused_dependencies` caught more in tests), bacon (no prebuilt binaries; hooks cover the loop), miri (nightly; `unsafe_code` is forbidden by default).

## Gotchas
- TypeScript 7 loads no `@types/*` by default: list them in `compilerOptions.types`, e.g. `["node"]`.
- oxlint lints `node_modules` when there is no `.gitignore`; the template's `ignorePatterns` prevents that.
- `clippy::string_to_string` was removed upstream, `module_name_repetitions` moved to `restriction`. Verify lint names and groups against the installed clippy: `clippy-driver rustc -W help` lists every group's members; an unknown name in `[lints]` only warns (caught by deny-warnings runs).
- Deny warnings with `CARGO_BUILD_WARNINGS=deny` + `--keep-going`, not `-- -D warnings`: the latter stops at the first failing crate of a workspace and hides the rest.
- CLIs: `print_stdout`/`print_stderr` stay on. Write with `writeln!(io::stdout().lock(), ...)?` and return `io::Result`: not linted, and a closed pipe is an error instead of a `println!` panic.
- cargo's `unused_dependencies` misses a test-only crate under `[dependencies]` when `--all-targets` builds the tests, and optional dependencies unless their feature is on.
- Format-on-save in nvim: ruff and rust-analyzer via LSP, oxfmt CLI for JS/TS/JSON, stylua CLI for Lua (only under a `stylua.toml`; lua_ls's own formatter is disabled because it differs from stylua). TS language server is TS 7's `tsc --lsp --stdio` (formatting disabled), plus `oxlint --lsp` for diagnostics.
