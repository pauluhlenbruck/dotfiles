# dev-templates

Copy-paste templates and global fallbacks for Python, Rust and TypeScript tooling.
Stack: Python (uv, Ruff, ty, pytest), Rust (rustup toolchain, cargo), TypeScript (Node, pnpm,
TypeScript 7, Oxlint, Oxfmt, Vitest). No plain JS. Runtimes and global CLIs come from mise:
pins in `~/.config/mise/conf.d/dotfiles.toml`, new machines via `~/.config/mise/bootstrap.sh`.
Python versions are the exception: uv owns them, never mise. Projects pin via `requires-python`
and `.python-version`; the global default is `~/.config/uv/.python-version` (bootstrap installs it).

## Principles
- Strictest practical setup: everything on, then explicit, commented exclusions.
- Rules as lint errors: a linter enforces what an instruction file only suggests.
- This folder is the source of truth. Edit here, never the symlinks.
- Hooks are project-level only. Never add them to `~/.claude/settings.json`.
- No CLAUDE.md instructions for formatting/linting; hooks enforce it.
- Every repo gets an AGENTS.md (commands, conventions, what not to touch) and `scripts/check`.
- Every Python project carries its own ruff and ty config in `pyproject.toml` (`[tool.ruff]`, `[tool.ty]`), copied from `python/ruff.toml` and `python/ty.toml`. The user-level fallbacks in `~/.config` exist only on dev machines: without project config, CI and other people lint with the loose defaults and pass code that fails locally. Done by hand per project; no script writes it.

## Layout
- `python/ruff.toml`: `select = ["ALL"]` + conflict list. Symlinked to `~/.config/ruff/ruff.toml` (real global fallback; nvim LSP uses it).
- `python/ty.toml`: `all = "error"`. Symlinked to `~/.config/ty/ty.toml`, which ty reads as user-level config in every project; project `[tool.ty]` settings override it per key.
- `python/install-dev-deps.sh`: run in a project after `uv init`; adds ruff, ty and pytest as dev dependencies so `uv.lock` pins them. The global ruff/ty from mise are only a fallback for files outside projects.
- `rust/rustfmt.toml`: symlinked to `~/.config/rustfmt/rustfmt.toml` (real global fallback).
- `rust/Cargo-lints.toml`: paste into `Cargo.toml`. clippy has no global fallback: `all+pedantic+nursery+cargo` + picked `restriction` lints. Never enable all of `restriction`.
- `typescript/oxlintrc.json`: copy as `.oxlintrc.json`. All categories but `nursery`/`restriction`, picked `restriction` rules, type-aware via `oxlint-tsgolint`. Never enable all of `restriction`: it contradicts itself. No global fallback.
- `typescript/oxfmtrc.json`: copy as `.oxfmtrc.json`. Symlinked to `~/.config/oxfmt/oxfmtrc.json`; oxfmt has no native global fallback, so nvim and hooks pass `-c` when the project has no config.
- `typescript/tsconfig.json`, `install-dev-deps.sh`: run the script in a project after `pnpm init`; it installs deps and copies the three configs if missing.
- `scripts/{check,fmt,lint,test}`: copy into a repo's `scripts/`. `check` = shellcheck + shfmt on `scripts/`, then `fmt --check`, `lint`, `test`. Each runs only the languages whose project file exists; delete unused blocks. Python tools run via `dev_tool`: `uv sync --locked`, then only the project venv's binary, so a stale or missing `uv.lock` or a tool missing from the dev dependencies fails loudly instead of falling back to a global copy (plain `uv run ruff` would silently use the global one). Bash with `set -euo pipefail`; past ~30 lines, move logic to Python run with uv.
- `claude/settings.json`: template, deliberately invalid JSON (commented blocks). Uncomment the languages used, delete the rest and all comments, drop trailing commas.
- `claude/hooks/<lang>-<what>.sh`: one self-contained script per language and job; no dispatcher, no trigger in the name.

## Hooks
- Per edit (`PostToolUse`, `Edit|Write`): `python-format-lint.sh`, `rust-format.sh`, `typescript-format-lint.sh`. Fast, single file.
- Per turn (`Stop`): `python-typecheck.sh` (ruff + ty), `rust-clippy.sh`, `typescript-typecheck.sh` (tsc + oxlint). Whole project. clippy is Stop-only: no per-file mode, slow, and mid-edit code often doesn't compile.
- Exit 2 feeds stderr back to Claude. Stop hooks check `stop_hook_active` first to avoid loops.
- Skip rule: project config absent (no `pyproject.toml`/`Cargo.toml`/`tsconfig.json`/`.oxlintrc.json`) = quiet skip. Config present but binary missing, or `jq` missing = loud failure (exit 2; Stop hooks without `jq` exit 1).
- Prefer project-local binaries (`.venv/bin`, `node_modules/.bin`) over global ones.
- Tested by feeding scripts simulated stdin in sample projects, not yet in a live Claude Code session.

## Gotchas
- TypeScript 7 loads no `@types/*` by default: list them in `compilerOptions.types`, e.g. `["node"]`.
- oxlint lints `node_modules` when there is no `.gitignore`; the template's `ignorePatterns` prevents that.
- `clippy::string_to_string` was removed upstream. Verify lint names against the installed clippy.
- Format-on-save in nvim: ruff and rust-analyzer via LSP, oxfmt CLI for JS/TS/JSON. TS language server is TS 7's `tsc --lsp --stdio` (formatting disabled), plus `oxlint --lsp` for diagnostics.
