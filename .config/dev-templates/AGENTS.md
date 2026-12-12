# dev-templates

Per-language project templates for Python, Rust and TypeScript tooling. No global fallbacks.
Stack: Python (uv, Ruff, ty, pytest), Rust (rustup toolchain, cargo, clippy,
rustfmt, cargo-nextest, cargo-deny), TypeScript (Node, pnpm,
TypeScript 7, Oxlint, Oxfmt, Vitest). No plain JS. User-scope CLIs come from mise: `latest` in
`~/.config/mise/config.toml` (resolved in `mise.lock`), new machines via `~/.config/mise/bootstrap.sh`. Anything whose
version changes a result is pinned in the project, never in mise: Python via `requires-python`
and `.python-version` (uv installs it on first use), Rust via `rust-toolchain.toml`, Node via
`.node-version` and `packageManager`, and ruff, ty, typescript, oxlint and oxfmt via the lockfile.
mise's `idiomatic_version_file_enable_tools = ["node", "pnpm", "rust"]` makes mise follow those
files. There is no global Rust toolchain: `cargo` exists only inside a project whose
`rust-toolchain.toml` mise has installed (through rustup, which reads the file with or without
mise). Projects never need mise: cargo-nextest and cargo-deny are pinned in CI, collaborators
install them any way. A project pins any other tool outside a language ecosystem (just,
terraform, protoc, ...) itself, in this order of preference: as a language dev dependency, in
its committed CI config, or by stating the version in its README.

## Usage
- New project: create it (`uv init`, `mise exec rust@stable -- cargo new <name>`, `pnpm init`),
  then run
  `~/.config/dev-templates/<language>/setup-project.sh` in its root. That is the whole setup:
  dev dependencies, configs, `scripts/`, Claude Code hooks and settings, the CI
  workflow. Nothing is copied, uncommented or deleted by hand.
- Mixed repo (e.g. Rust + TypeScript): run each language's `setup-project.sh`. Each adds its
  `scripts/<language>/` and its hooks next to the others.
- Then `scripts/check` is the one gate for people, agents and CI.

## Principles
- Strictest setup (TMPL-018): every stable rule on, warnings fail, then explicit, commented
  exclusions.
- Rules as lint errors: a linter enforces what an instruction file only suggests.
- This folder is the source of truth; projects get copies, nothing here is used in place.
- Everything for one language lives in its folder; `common/` holds only what is
  language-agnostic and never edited per project, except `shellcheckrc`, which holds the
  project's own exceptions too.
- Setup scripts never overwrite a file the project has; they are safe to rerun. Template
  updates therefore do not reach existing projects on rerun.
- Hooks are project-level only. Never add them to `~/.config/claude/settings.json`.
- No CLAUDE.md instructions for formatting/linting; hooks enforce it.
- Every repo gets an AGENTS.md (commands, conventions, what not to touch) and `scripts/check`.
- Lint and format config is project scope only. There are no user-level configs
  (`~/.config/{ruff,ty,oxfmt,rustfmt}` must not exist: ruff, ty and rustfmt would read them),
  and no tool may run with its built-in defaults: scripts, hooks and nvim fail loudly (nvim:
  one warning line, tool not attached) when the project lacks the config.
- Projects carry their own config: CI and collaborators see only what the repo holds.
  Python: `[tool.ruff]` and `[tool.ty]` in `pyproject.toml` (or `ruff.toml`/`.ruff.toml`,
  `ty.toml`; ty ignores `.ty.toml`). Rust: `rust-toolchain.toml`, `rustfmt.toml`, the `[lints]` tables, `clippy.toml`,
  `deny.toml`, `.config/nextest.toml`, the CI workflow, a committed `Cargo.lock` (the scripts
  pass `--locked`), and `publish = false` unless published. TypeScript: the three configs.

## Layout
Each `<language>/` folder holds `setup-project.sh`, its config templates, `scripts/` (copied to
the repo's `scripts/<language>/`), `claude/settings.json` (valid JSON, merged into the repo's
`.claude/settings.json`) and `claude/hooks/` (copied to `.claude/hooks/`).

- `common/scripts/{check,fmt,lint,test}`: copied to the repo's `scripts/`. `check` = shellcheck
  (`--rcfile .shellcheckrc`, so a project without it fails) + shfmt on everything under `scripts/`,
  `jactionlint --no-online --profile pedantic --strict-exit` on the repository's workflows
  (TMPL-020), then `fmt --check`, `lint`, `test`. `fmt`, `lint`,
  `test` run `scripts/<language>/<same name>` for each language present, passing arguments on;
  none present = failure. Identical in every repo.
- `common/setup-lib.sh`: sourced by the setup scripts: `copy_if_missing`, `install_scripts`
  (also copies `.shellcheckrc` and `.github/jactionlint.yaml`), `install_claude` (adds the
  language's hook entries to an existing `.claude/settings.json` with `jq`, skipping entries
  already there).
- `common/shellcheckrc`: copied as `.shellcheckrc`. `enable=all` (every optional check),
  `external-sources=true`, and each check turned off with its reason. `.shellcheckrc` here
  links to it, so the templates are checked with the file their projects get, and shellcheck
  follows `setup-lib.sh` from the setup scripts.
- `common/jactionlint.yaml`: copied as `.github/jactionlint.yaml`; the dotfiles'
  `~/.github/jactionlint.yaml` links to it. A 7-day release cooldown for actions: CI's online
  run fails a younger pin, `jactionlint update` picks only older releases, pinned by SHA
  (TMPL-022, D-048). An exception is a `# jactionlint ignore=action-release-cooldown` comment
  on the `uses:` line, its reason in the line above; CI reports it once the release has aged.
- `<language>/scripts/{fmt,lint,test}`: assume their language; no detection. A missing config
  or tool fails loudly. Bash with `set -euo pipefail`; past ~30 lines, move logic to Python
  run with uv.
- `python/setup-project.sh`: `uv add --dev ruff ty pytest` (uv.lock pins them), appends
  `ruff.toml` and `ty.toml` to `pyproject.toml` as `[tool.ruff]` / `[tool.ty]` unless present.
- `python/scripts/dev-tool`: runs a tool via `uv sync --locked`, then only the project venv's
  binary, so a stale or missing `uv.lock` or a tool missing from the dev dependencies fails
  loudly instead of falling back to a global copy (plain `uv run ruff` would silently use it).
- `python/ruff.toml`: `select = ["ALL"]` + conflict list, the strictness options that are off by default (flake8-bandit, flake8-builtins, flake8-type-checking) turned on. Written into `pyproject.toml` as `[tool.ruff]`.
- `python/ty.toml`: `all = "error"`, the strict `[analysis]` options on (`respect-type-ignore-comments = false`: only `# ty: ignore[rule]` suppresses). Written into `pyproject.toml` as `[tool.ty]`.
- `python/scripts/dev-tool` also refuses ruff or ty without their project config.
- `rust/setup-project.sh`: run after `cargo new`/`cargo init`; copies the configs and the workflow, appends the lints (as `[workspace.lints.*]` in a workspace root), adds `publish = false`, creates `Cargo.lock`.
- `rust/rustfmt.toml`: copied as `rustfmt.toml`; required (`scripts/rust/fmt`, the format hook and nvim refuse to run without it). Near rustfmt defaults.
- `rust/Cargo-lints.toml`: appended to `Cargo.toml` (workspace: `[workspace.lints.*]`, members `[lints] workspace = true`, which allows no member overrides). Every stable off-by-default rustc lint (those left off are named, with the reason; list them with `rustc -W help` inside a project), cargo's built-in `unused_dependencies`, clippy `all+pedantic+nursery+cargo` + picked `restriction` lints, incl. `allow_attributes[_without_reason]`: suppressions are `#[expect(lint, reason = "...")]`. Levels stay `warn`; checks deny warnings. Never enable all of `restriction`. Required, like `clippy.toml`: `scripts/rust/lint` and the clippy hook refuse to run without them.
- `rust/clippy.toml`: lint options (unwrap/expect/panic/print allowed in tests; `avoid-breaking-exported-api = false`; every option that widens a lint on, the rest named with the reason). Levels never go here.
- `rust/deny.toml`: cargo-deny policy: advisories (unmaintained, yanked), permissive licence allow list, wildcard and source bans. Unknown keys are errors, so keep it to keys the installed version knows.
- `rust/rust-toolchain.toml`: exact channel + clippy, rustfmt, rust-analyzer (editors start it through rustup's proxy, i.e. the project toolchain's copy). MSRV goes in `Cargo.toml` `rust-version`.
- `rust/nextest.toml`: copied as `.config/nextest.toml`. `ci` profile (no fail-fast, JUnit), selected in CI by `NEXTEST_PROFILE=ci`.
- `<language>/github/workflows/<language>.yml`: copied as `.github/workflows/<language>.yml`. Each runs `scripts/check` in a `check` job whose steps are the same in every template: shellcheck and shfmt always, then uv, pnpm + Node, the Rust toolchain + cargo tools each only when `pyproject.toml`, `package.json`, `Cargo.toml` exists, so any one workflow passes in a mixed repo (which may delete the duplicates). Toolchains come from the project (`.python-version`, `.node-version`, `packageManager`, `rust-toolchain.toml`). Before `scripts/check` the `jdx/jactionlint` action (`id: jactionlint`) runs jactionlint's online rules (only there: `scripts/check` never queries GitHub; TMPL-019), including the release cooldown of `.github/jactionlint.yaml` (TMPL-022); its `version` is the project's jactionlint pin, and the next step puts its `executable` on `GITHUB_PATH` for `scripts/check`'s offline run. Both steps run after a finding of the online rules, not after an earlier failure (D-042). `rust.yml` adds an MSRV job (libraries only) and a weekly advisories job. Actions pinned by commit SHA, tools by exact version. Every run step uses `shell: bash` (pipefail), every job has a `name:` equal to its ID (the status check name) and a `timeout-minutes`, runners are fixed images (D-039). Check with `jactionlint --no-online --profile pedantic --strict-exit <file>` (from mise; TMPL-010).
- `common/check-pins.sh`: fails if a tool version in a workflow template (install-action `tool@version`, setup-uv's and jdx/jactionlint's `version`) differs from `~/.config/mise/mise.lock`, or an action is pinned to different commits across templates. Run after every `mise up`, and after updating actions with `jactionlint update --apply` (7-day cooldown); keep the `check` job identical in all templates when changing it.
- `typescript/setup-project.sh`: run after `pnpm init`; `pnpm add -D typescript@7 oxlint oxlint-tsgolint oxfmt vitest`, copies the three configs, sorts `package.json` with oxfmt (pnpm writes keys in an order `oxfmt --check` rejects).
- `typescript/scripts/deps`: `pnpm install --frozen-lockfile`: a stale or missing `pnpm-lock.yaml` fails loudly, like `uv sync --locked`. `lint` requires `tsconfig.json` and `.oxlintrc.json`.
- `typescript/scripts/dev-tool`: runs `deps`, then a tool only from `node_modules/.bin`, so a tool missing from the devDependencies fails loudly instead of running a copy from PATH (plain `pnpm exec tsc` would silently use it). `fmt`, `lint` and `test` start every tool through it.
- `typescript/oxlintrc.json`: copied as `.oxlintrc.json`. All categories but `nursery`/`restriction`, picked `restriction` rules, every plugin but those for other stacks (jsdoc without its type rules), type-aware via `oxlint-tsgolint`. Never enable all of `restriction`: it contradicts itself. Required.
- `typescript/oxfmtrc.json`: copied as `.oxfmtrc.json`. Ignores `*.toml` (Rust/Python own it; oxfmt would restyle `Cargo.toml` and the Rust templates) and `.claude/` (Claude Code rewrites its settings). Required: `scripts/typescript/fmt`, the format hook and nvim refuse to run oxfmt without `.oxfmtrc.json`/`.oxfmtrc.jsonc`/`oxfmt.config.*` (exact names; a glob would accept backups).
- `typescript/tsconfig.json`: every strictness option on (incl. `isolatedDeclarations`, `skipLibCheck: false`); `types` must list the `@types` packages used.
- `<language>/claude/hooks/<language>-<what>.sh`: one self-contained script per job; the language prefix keeps names unique in a mixed repo's `.claude/hooks/`.

## Hooks
- Per edit (`PostToolUse`, `Edit|Write`): `python-format-lint.sh`, `rust-format.sh`, `typescript-format-lint.sh`. Fast, single file.
- Per turn (`Stop`): `python-typecheck.sh` (ruff + ty), `rust-clippy.sh`, `typescript-typecheck.sh` (tsc + oxlint). Whole project. clippy is Stop-only: no per-file mode, slow, and mid-edit code often doesn't compile.
- `rust-format.sh` takes the edition from `cargo metadata` (resolves `edition.workspace = true`). `rust-clippy.sh` runs `--workspace --all-targets --keep-going` with `CARGO_BUILD_WARNINGS=deny`, without `--locked` (an agent adding a dependency updates `Cargo.lock`).
- Exit 2 feeds stderr back to Claude. Stop hooks block once: when `stop_hook_active` is set (Claude is already retrying) they rerun the checks and report what remains to the user as JSON `systemMessage` with exit 0, so they cannot loop and never pass silently.
- Skip rule: language marker absent from the project root (no `pyproject.toml`/`Cargo.toml`/`package.json`) = quiet skip, so mixed repos work. Marker present but a tool's config missing (`[tool.ruff]`, `[tool.ty]`, `rustfmt.toml`, `clippy.toml`, `[lints]`, `tsconfig.json`, `.oxlintrc.json`, `.oxfmtrc.json`), binary missing, or `jq` missing = loud failure (exit 2; Stop hooks without `jq` exit 1). Never fall back to a global config or the tool's defaults.
- Only project-local binaries (`.venv/bin`, `node_modules/.bin`): the lockfile's version, never one from PATH. Missing = loud failure.

## Rust checks and CI
- `scripts/rust/fmt`: `cargo fmt --all`. `scripts/rust/lint`: clippy (as the Stop hook, plus `--locked`), `cargo doc` with warnings denied (broken doc links), `cargo deny check` (a missing `deny.toml` fails). `scripts/rust/test`: `cargo nextest run` (no tests = failure, exit 4), then `cargo test --doc` when a library target exists (nextest can't run doctests).
- Tools: cargo-nextest and cargo-deny, installed globally by mise (`latest`) as prebuilt binaries. The scripts check presence, not version; CI is the gate.
- Offline: `CARGO_NET_OFFLINE=true scripts/check` (cargo's own switch) also runs cargo-deny `--offline` against its cached advisory database; with no cache it fails loudly.
- CI (`rust/github/workflows/rust.yml`): toolchain from `rust-toolchain.toml` (`rustup toolchain install`); tools via `taiki-e/install-action` at the versions `mise.lock` records; `Swatinem/rust-cache`; a weekly `cargo deny check advisories` (new advisories land without code changes); libraries keep the MSRV job, applications delete it. Optional: cargo-llvm-cov for coverage.
- Not in the stack: cargo-audit (cargo-deny covers advisories), cargo-udeps (nightly), cargo-machete and cargo-shear (cargo's built-in `unused_dependencies` caught more in tests), bacon (no prebuilt binaries; hooks cover the loop), miri (nightly; `unsafe_code` is forbidden by default).

## Testing changes here
- `shellcheck --rcfile common/shellcheckrc` and `shfmt -i 2 -ci -bn -d` (Google Shell Style Guide) on `common/scripts/*`, `common/setup-lib.sh` and every language's `scripts/*`, `setup-project.sh`, `claude/hooks/*` (and `common/check-pins.sh`): both silent.
- Run the changed language's `setup-project.sh` in a throwaway project (e.g. under `/tmp`), then `scripts/check` there must pass; rerun the setup to confirm it changes nothing. After changing `common/`, also test a mixed repo (two setups, one pre-existing `.claude/settings.json`).

## Gotchas
- TypeScript 7 loads no `@types/*` by default: list them in `compilerOptions.types`, e.g. `["node"]`.
- oxlint lints `node_modules` when there is no `.gitignore`; the template's `ignorePatterns` prevents that.
- oxfmt exits 2 for an explicit path its `ignorePatterns` exclude; the edit hook passes `--no-error-on-unmatched-pattern`.
- `clippy::string_to_string` was removed upstream, `module_name_repetitions` moved to `restriction`. Verify lint names and groups against the installed clippy: `clippy-driver rustc -W help` lists every group's members; an unknown name in `[lints]` only warns (caught by deny-warnings runs).
- Deny warnings with `CARGO_BUILD_WARNINGS=deny` + `--keep-going`, not `-- -D warnings`: the latter stops at the first failing crate of a workspace and hides the rest.
- CLIs: `print_stdout`/`print_stderr` stay on. Write with `writeln!(io::stdout().lock(), ...)?` and return `io::Result`: not linted, and a closed pipe is an error instead of a `println!` panic.
- cargo's `unused_dependencies` misses a test-only crate under `[dependencies]` when `--all-targets` builds the tests, and optional dependencies unless their feature is on.
- Format-on-save in nvim: ruff and rust-analyzer via LSP, oxfmt CLI for JS/TS/JSON, stylua CLI for Lua (lua_ls's own formatter is disabled because it differs from stylua). Every linter/formatter LSP (ruff, ty, rust-analyzer, tsc, oxlint) attaches only under its project config (`root_dir` in `nvim/lua/lsp.lua`), and so do oxfmt and stylua; a file without one gets a single warning line naming the missing configs. TS language server is TS 7's `tsc --lsp --stdio` (formatting disabled), plus `oxlint --lsp` for diagnostics. ruff, ty, tsc, oxlint and oxfmt run only from the project (`.venv/bin`, `node_modules/.bin`), never from PATH; a missing one is one warning and no attach. Outside a uv project (no `pyproject.toml`/`uv.lock`), ruff and ty run via `uvx`. Editor-only servers from mise (bashls, yamlls, jsonls, marksman, taplo) never format, and bashls runs neither shellcheck nor shfmt.
