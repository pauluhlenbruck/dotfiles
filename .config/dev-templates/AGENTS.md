# dev-templates

Copy-paste templates and global fallbacks for Python, Rust and TypeScript tooling.
Stack: Python (uv), Rust (system `rustc`/`cargo`, no rustup), TypeScript (bun + Node). No plain JS.

## Principles
- Strictest practical setup: everything on, then explicit, commented exclusions.
- This folder is the source of truth. Edit here, never the symlinks.
- Hooks are project-level only. Never add them to `~/.claude/settings.json`.
- No CLAUDE.md instructions for formatting/linting; hooks enforce it.

## Layout
- `python/ruff.toml`: `select = ["ALL"]` + conflict list. Symlinked to `~/.config/ruff/ruff.toml` (real global fallback; nvim LSP uses it).
- `python/basedpyright.toml`: snippet for `pyproject.toml`.
- `rust/rustfmt.toml`: symlinked to `~/.config/rustfmt/rustfmt.toml` (real global fallback).
- `rust/Cargo-lints.toml`: paste into `Cargo.toml`. clippy has no global fallback: `all+pedantic+nursery+cargo` + picked `restriction` lints. Never enable all of `restriction`.
- `typescript/prettierrc.json`: symlinked to `~/.config/prettier/prettierrc.json`. Prettier has no native global fallback; nvim and hooks pass `--config` when the project has none.
- `typescript/eslint.config.js`, `tsconfig.json`, `install-dev-deps.sh`: copy into projects. ESLint has no global fallback.
- `claude/settings.json`: template, deliberately invalid JSON (commented blocks). Uncomment the languages used, delete the rest and all comments, drop trailing commas.
- `claude/hooks/<lang>-<what>.sh`: one self-contained script per language and job; no dispatcher, no trigger in the name.

## Hooks
- Per edit (`PostToolUse`, `Edit|Write`): `python-format-lint.sh`, `rust-format.sh`, `typescript-format-lint.sh`. Fast, single file.
- Per turn (`Stop`): `python-typecheck.sh`, `rust-clippy.sh`, `typescript-typecheck.sh`. Whole project. clippy is Stop-only: no per-file mode, slow, and mid-edit code often doesn't compile.
- Exit 2 feeds stderr back to Claude. Stop hooks check `stop_hook_active` first to avoid loops.
- Skip rule: project config absent (no `pyproject.toml`/`Cargo.toml`/`tsconfig.json`/`eslint.config.*`) = quiet skip. Config present but binary missing, or `jq` missing = loud failure (exit 2; Stop hooks without `jq` exit 1).
- Prefer project-local binaries (`.venv/bin`, `node_modules/.bin`) over global ones.
- Tested only by feeding scripts simulated stdin, not yet in a live Claude Code session.

## Gotchas
- `bun add typescript` installs TS 7, which has no JS API and breaks typescript-eslint. Pin `typescript@~6`.
- `clippy::string_to_string` was removed upstream. Verify lint names against the installed clippy.
- Format-on-save in nvim: ruff and rust-analyzer via LSP, Prettier for JS/TS/JSON (`ts_ls` formatting disabled).
