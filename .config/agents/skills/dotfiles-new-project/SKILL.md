---
name: dotfiles-new-project
description: "Set up a new Python, Rust or TypeScript project from the templates in ~/.config/dev-templates: strict lint, format and type-check configs, scripts/check, agent hooks and a CI workflow. Use when creating a project or adding one of these languages to a new repository. Not for updating an existing project, and not for changing the templates themselves."
---

# Setting up a new project from the templates

The templates are a starter for a project that is being created (TMPL-023). Never run
`setup-project.sh` to bring an existing project up to date: after setup the project owns its
copies, and a template change reaches it only when ported by hand.

## Steps

1. Create the project in a git repository with a `.gitignore` (`.venv/`, `node_modules/`,
   `target/`, as the language needs):
   - Python: `uv init`
   - Rust: `mise exec rust@stable -- cargo new <name>` (or `cargo init`). There is no global
     Rust toolchain; after setup, `cargo` is the one `rust-toolchain.toml` pins.
   - TypeScript: `pnpm init`. No plain JavaScript.
2. In the project's root, run `~/.config/dev-templates/<language>/setup-project.sh`. That is
   the whole setup: dev dependencies, configs, `scripts/`, Claude Code hooks and settings,
   the CI workflow. Copy, uncomment or delete nothing by hand. It never overwrites a file
   the project has; it says `left as is` for each one it skips.
3. Mixed repository (e.g. Rust + TypeScript): run each language's `setup-project.sh`. Each
   adds its `scripts/<language>/` and its hooks next to the others. Every language's
   workflow runs the full check, so all but one may be deleted; keep `rust.yml` in a Rust
   repository, since its `msrv` and `advisories` jobs exist only there.
4. Rust application: delete the `msrv` job from `.github/workflows/rust.yml`; a library keeps
   it and states its MSRV as `rust-version` in `Cargo.toml`. To publish on crates.io, delete
   `publish = false`.
5. Write the repository's `AGENTS.md`: commands, conventions, what not to touch. Leave out
   formatting and linting instructions; the hooks and `scripts/check` enforce them.
6. Run `scripts/check` until it exits 0, then commit everything, lockfiles included. From
   here on `scripts/check` is the one gate for people, agents and CI.

## Working in the project

- The project works without `~/.config` and without mise: everything whose version changes a
  result is pinned and committed in it (TMPL-004). Pin any further tool there too: as a
  language dev dependency, else in the CI config, else as a version stated in the README.
- No tool runs on defaults: a missing config, lockfile or tool makes the scripts, the hooks
  and nvim (NVIM-003, NVIM-004, NVIM-008 in `~/.config/dotfiles/spec/editor.md`) fail loudly
  or refuse. Restore the file; do not work around the refusal.
- Fix a lint finding in the code. Where an exception is right, make it explicit with its
  reason: `#[expect(lint, reason = "...")]` in Rust (`#[allow]` is itself linted),
  `# ty: ignore[rule]` in Python (`# type: ignore` does nothing).

## Gotchas

- TypeScript 7 loads no `@types/*` by default: list them in `compilerOptions.types`, e.g.
  `["node"]`.
- Rust CLIs: `print_stdout`/`print_stderr` stay on. Write with
  `writeln!(io::stdout().lock(), ...)?` and return `io::Result`: not linted, and a closed
  pipe is an error instead of a `println!` panic.
- cargo's `unused_dependencies` misses a test-only crate under `[dependencies]` when
  `--all-targets` builds the tests, and optional dependencies unless their feature is on.
- Rust tests need at least one test: `cargo nextest run` fails with none.
- Offline: `CARGO_NET_OFFLINE=true scripts/check`.

What each copied file does and why is in `~/.config/dev-templates/AGENTS.md` (Layout, Hooks,
Rust checks and CI), the guide for changing the templates.
