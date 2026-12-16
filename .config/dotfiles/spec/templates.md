# Spec: Project templates

Scope: `.config/dev-templates/**`
Prefix: `TMPL`

- **TMPL-001** `dev-templates/` has one folder per language (python, rust, typescript) and
  `common/`. Each language folder holds an executable `setup-project.sh`, `scripts/`,
  `claude/settings.json` and `claude/hooks/`.
- **TMPL-002** `setup-project.sh` runs in a project's root. It copies a template only where
  the project has no such file, and changes an existing file only by adding what it lacks
  (dependencies, config tables, hook entries, `publish = false`, `packageManager`) and by
  sorting `package.json` with oxfmt; it never changes or removes an existing entry. A second
  run changes nothing.
- **TMPL-003** Templates are copied once and never used in place: nothing in a project reads
  `~/.config/dev-templates/`.
- **TMPL-004** A project set up from the templates passes its `scripts/check` with nothing from
  `~/.config` and without mise. Everything whose version changes a result (toolchain, lint and
  format tools, their configs) is pinned and committed in the project. (→ D-003)
- **TMPL-005** No user-level lint or format config exists: `~/.config/ruff`, `~/.config/ty`,
  `~/.config/oxfmt` and `~/.config/rustfmt` are absent. (→ D-003)
- **TMPL-006** Scripts and Claude Code hooks fail loudly when a project config or tool is
  missing, and never fall back to a global config or built-in defaults. A tool the project
  pins in a lockfile or toolchain file (ruff, ty, typescript, oxlint, oxfmt, the Rust
  toolchain) runs only from the project, never from `PATH`. A tool pinned only in the
  committed CI config (TMPL-014: cargo-nextest, cargo-deny, shellcheck, shfmt, jactionlint)
  MAY come from `PATH`. A hook skips quietly only when its language's marker file is absent.
  (→ D-004, D-028, D-042)
- **TMPL-007** Claude Code hooks exit 2 with the problem on stderr. Stop hooks block once; on
  the retry they report what remains as a `systemMessage` and exit 0. A Stop hook that finds
  jq missing exits 1 with the problem on stderr. (→ D-028)
- **TMPL-008** `scripts/check` is the one gate for people, agents and CI.
- **TMPL-009** Each language has a CI workflow template that runs `scripts/check`, with actions
  pinned by commit SHA and tools by exact version.
- **TMPL-010** Workflow templates pass jactionlint with the `pedantic` profile, and findings of
  every level fail. (→ D-036, D-037, D-039)
- **TMPL-011** Shell scripts follow the Google Shell Style Guide. `dev-templates/.shellcheckrc`
  is a symlink to `common/shellcheckrc`. (→ D-038)
- **TMPL-012** uv is the only tool that installs and runs Python for a project: the version
  comes from `.python-version` and `requires-python`, the virtualenv and dev tools from
  `uv.lock`. (→ D-009)
- **TMPL-013** A Rust project pins an exact toolchain channel, with clippy, rustfmt and
  rust-analyzer as components, in `rust-toolchain.toml`; rustup installs it on first use.
  (→ D-008)
- **TMPL-014** Each workflow template pins by exact version the tools that a project's scripts
  run from `PATH`: cargo-nextest, cargo-deny, shellcheck and shfmt in
  `taiki-e/install-action`'s `tool:`, and jactionlint in the `jdx/jactionlint` action's
  `version`. (→ D-003)
- **TMPL-015** Projects contain no `mise.toml` and use no `mise.local.toml`; the templates
  create neither.
- **TMPL-016** The `check` job is the same in every workflow template. (→ D-029)
- **TMPL-017** Each action is pinned to the same commit in every workflow template. (→ D-029)
- **TMPL-018** Every linter and type checker the templates set up (ruff, ty, rustc and clippy
  lints, oxlint, tsc, shellcheck, jactionlint) runs at its strictest: every stable rule, group
  and strictness option it offers is on, and any finding fails the check, warnings included.
  Each one left off is named in the tool's config with a comment giving the reason; a group
  whose rules contradict each other (clippy and oxlint `restriction`) is such an exception, with
  rules picked from it one by one. Unstable groups (clippy and oxlint `nursery`, ruff preview)
  MAY stay off. Formatters (ruff format, rustfmt, oxfmt, shfmt) run in check mode and fail on
  any difference. (→ D-037, D-038)
- **TMPL-019** Before `scripts/check`, the `check` job of each workflow template runs the
  `jdx/jactionlint` action (step `id: jactionlint`) with jactionlint's online rules
  (`online: strict`, `strict-exit: true`), so a finding or a skipped lookup fails the job. The
  action states its jactionlint `version`, which matches `mise.lock` (`common/check-pins.sh`
  compares them). A following step puts the directory of the action's `executable` output on
  `GITHUB_PATH`; it and the `scripts/check` step run when the job is not cancelled and that
  output is set. `scripts/check` never runs jactionlint online. (→ D-040, D-041, D-042)
- **TMPL-020** `scripts/check` lints the repository's workflows offline with
  `jactionlint --no-online --profile pedantic --strict-exit`, after the shell gates. A missing
  jactionlint, or a repository without workflows, fails the check. (→ D-042)
- **TMPL-021** `dev-templates/AGENTS.md` is the agents' guide to changing the templates
  (principles, layout, hooks, how to test a change). The `dotfiles-new-project` skill holds the
  steps for setting up a new project from them and the gotchas such a project meets;
  `~/.config/agents/AGENTS.md` points to the skill.
- **TMPL-022** `common/jactionlint.yaml` sets `rules.action-release-cooldown.days` and
  `update.cooldown-days` to 7 and `update.freeze` to true; `setup-project.sh` copies it to the
  project's `.github/jactionlint.yaml`. The `jdx/jactionlint` step of each workflow template
  (TMPL-019) selects `action-release-cooldown` and `unused-ignore`, so a pin to a release
  younger than 7 days fails the job unless its `uses:` line carries
  `# jactionlint ignore=action-release-cooldown`, and that comment fails it once the release
  has aged. (→ D-048)
- **TMPL-023** The templates are an optional starter for a new project and a reference for a
  strict setup. `setup-project.sh` is for a project that is being created, not for bringing an
  existing project up to date, and no script carries template changes into a project: after
  setup the project owns its copies. (→ D-073)
