# Spec: Project templates

Scope: `.config/dev-templates/**`
Prefix: `TMPL`

- **TMPL-001** `dev-templates/` has one folder per language (python, rust, typescript) and
  `common/`. Each language folder holds an executable `setup-project.sh`, `scripts/`,
  `claude/settings.json` and `claude/hooks/`.
  Check: `cd .config/dev-templates && for l in python rust typescript; do test -x $l/setup-project.sh && test -d $l/scripts && test -d $l/claude/hooks && jq -e . $l/claude/settings.json >/dev/null || exit 1; done`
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
  Check (live): `for d in ruff ty oxfmt rustfmt; do test ! -e ".config/$d" || exit 1; done`
- **TMPL-006** Scripts and Claude Code hooks fail loudly when a project config or tool is
  missing, and never fall back to a global config or built-in defaults. A tool the project
  pins in a lockfile or toolchain file (ruff, ty, typescript, oxlint, oxfmt, the Rust
  toolchain) runs only from the project, never from `PATH`. A tool pinned only in the
  committed CI config (TMPL-014: cargo-nextest, cargo-deny, shellcheck, shfmt, jactionlint)
  MAY come from `PATH`. A hook skips quietly only when its language's marker file is absent.
  (→ D-004, D-028, D-042)
  Check: `! grep -rnE 'pnpm exec [a-z]' .config/dev-templates/typescript`
- **TMPL-007** Claude Code hooks exit 2 with the problem on stderr. Stop hooks block once; on
  the retry they report what remains as a `systemMessage` and exit 0. A Stop hook that finds
  jq missing exits 1 with the problem on stderr. (→ D-028)
- **TMPL-008** `scripts/check` is the one gate for people, agents and CI.
- **TMPL-009** Each language has a CI workflow template that runs `scripts/check`, with actions
  pinned by commit SHA and tools by exact version.
  Check: `cd .config/dev-templates && for l in python rust typescript; do ls $l/github/workflows/*.yml >/dev/null 2>&1 || { echo "no workflow: $l"; exit 1; }; done`
- **TMPL-010** Workflow templates pass jactionlint with the `pedantic` profile, and findings of
  every level fail. (→ D-036, D-037, D-039)
  Check: `jactionlint --no-online --profile pedantic --strict-exit .config/dev-templates/*/github/workflows/*.yml`
- **TMPL-011** Shell scripts follow the Google Shell Style Guide. `dev-templates/.shellcheckrc`
  is a symlink to `common/shellcheckrc`. (→ D-038)
  Check: `cd .config/dev-templates && test "$(readlink .shellcheckrc)" = common/shellcheckrc && f="common/scripts/* common/setup-lib.sh */scripts/* */claude/hooks/* */*.sh"; shellcheck --rcfile common/shellcheckrc $f && shfmt -i 2 -ci -bn -d $f`
- **TMPL-012** uv is the only tool that installs and runs Python for a project: the version
  comes from `.python-version` and `requires-python`, the virtualenv and dev tools from
  `uv.lock`. (→ D-009)
- **TMPL-013** A Rust project pins an exact toolchain channel, with clippy, rustfmt and
  rust-analyzer as components, in `rust-toolchain.toml`; rustup installs it on first use.
  (→ D-008)
  Check: `f=.config/dev-templates/rust/rust-toolchain.toml; grep -qE '^channel = "[0-9]+\.[0-9]+\.[0-9]+"$' $f && grep -qx 'components = \["clippy", "rustfmt", "rust-analyzer"\]' $f`
- **TMPL-014** Each workflow template pins by exact version the tools that a project's scripts
  run from `PATH`: cargo-nextest, cargo-deny, shellcheck and shfmt in
  `taiki-e/install-action`'s `tool:`, and jactionlint in the `jdx/jactionlint` action's
  `version`. (→ D-003)
  Check: `cd .config/dev-templates && for f in */github/workflows/*.yml; do for t in shellcheck cargo-nextest cargo-deny shfmt; do grep -qE "^ +tool: ([^ ]+,)?$t@[0-9]+\.[0-9]+\.[0-9]+(,|$)" $f || { echo "$f: unpinned $t"; exit 1; }; done; grep -A3 'uses: jdx/jactionlint@' $f | grep -qE '^ +version: "[0-9]+\.[0-9]+\.[0-9]+"$' || { echo "$f: unpinned jdx/jactionlint"; exit 1; }; done`
- **TMPL-015** Projects contain no `mise.toml` and use no `mise.local.toml`; the templates
  create neither.
  Check: `! grep -rlE 'mise(\.local)?\.toml' .config/dev-templates --include=setup-project.sh --include=setup-lib.sh`
- **TMPL-016** The `check` job is the same in every workflow template. (→ D-029)
  Check: `cd .config/dev-templates && j() { awk '/^  check:/ { f = 1 } f && /^  [^ ]/ && !/^  check:/ { exit } f && NF' "$1"; }; test -n "$(j python/github/workflows/python.yml)" && for l in rust typescript; do diff <(j python/github/workflows/python.yml) <(j $l/github/workflows/$l.yml) || exit 1; done`
- **TMPL-017** Each action is pinned to the same commit in every workflow template. (→ D-029)
  Check: `! grep -hoE 'uses: [^ ]+@[0-9a-f]+' .config/dev-templates/*/github/workflows/*.yml | sort -u | sed 's/@.*//' | uniq -d | grep .`
- **TMPL-018** Every linter and type checker the templates set up (ruff, ty, rustc and clippy
  lints, oxlint, tsc, shellcheck, jactionlint) runs at its strictest: every stable rule, group
  and strictness option it offers is on, and any finding fails the check, warnings included.
  Each one left off is named in the tool's config with a comment giving the reason; a group
  whose rules contradict each other (clippy and oxlint `restriction`) is such an exception, with
  rules picked from it one by one. Unstable groups (clippy and oxlint `nursery`, ruff preview)
  MAY stay off. Formatters (ruff format, rustfmt, oxfmt, shfmt) run in check mode and fail on
  any difference. (→ D-037, D-038)
  Check: `t=.config/dev-templates; grep -qx 'enable=all' $t/common/shellcheckrc && grep -q '^shellcheck --rcfile .shellcheckrc ' $t/common/scripts/check && grep -qx 'select = \["ALL"\]' $t/python/ruff.toml && grep -qx 'all = "error"' $t/python/ty.toml && for g in all pedantic cargo; do grep -qx "$g = { level = \"warn\", priority = -1 }" $t/rust/Cargo-lints.toml || exit 1; done && grep -q '^CARGO_BUILD_WARNINGS=deny cargo clippy' $t/rust/scripts/lint && for c in correctness suspicious pedantic perf style; do grep -q "\"$c\": \"error\"" $t/typescript/oxlintrc.json || exit 1; done && grep -q '"denyWarnings": true' $t/typescript/oxlintrc.json && grep -q '"strict": true' $t/typescript/tsconfig.json && for o in '"allowUnreachableCode": false' '"allowUnusedLabels": false' '"isolatedDeclarations": true' '"skipLibCheck": false'; do grep -qF "$o" $t/typescript/tsconfig.json || exit 1; done && grep -qx '    "jsdoc",' $t/typescript/oxlintrc.json && grep -qx 'respect-type-ignore-comments = false' $t/python/ty.toml && for o in 'check-typed-exception = true' 'strict-checking = true' 'strict = true'; do grep -q "^$o" $t/python/ruff.toml || exit 1; done && for g in rust_2018_idioms future_incompatible rust_2018_compatibility rust_2021_compatibility rust_2024_compatibility; do grep -qx "$g = { level = \"warn\", priority = -1 }" $t/rust/Cargo-lints.toml || exit 1; done`
- **TMPL-019** Before `scripts/check`, the `check` job of each workflow template runs the
  `jdx/jactionlint` action (step `id: jactionlint`) with jactionlint's online rules
  (`online: strict`, `strict-exit: true`), so a finding or a skipped lookup fails the job. The
  action states its jactionlint `version`, which matches `mise.lock` (`common/check-pins.sh`
  compares them). A following step puts the directory of the action's `executable` output on
  `GITHUB_PATH`; it and the `scripts/check` step run when the job is not cancelled and that
  output is set. `scripts/check` never runs jactionlint online. (→ D-040, D-041, D-042)
  Check: `cd .config/dev-templates && for f in */github/workflows/*.yml; do grep -qE '^ +uses: jdx/jactionlint@[0-9a-f]{40} # v' $f && grep -qx '      - id: jactionlint' $f && grep -qx '          online: strict' $f && grep -qx '          strict-exit: true' $f && grep -qE '^          version: "[0-9.]+"$' $f && grep -q 'GITHUB_PATH' $f && test "$(grep -c "^      - if: \${{ !cancelled() && steps.jactionlint.outputs.executable != '' }}\$" $f)" = 2 && test "$(grep -n 'uses: jdx/jactionlint@' $f | cut -d: -f1)" -lt "$(grep -n '^        run: scripts/check$' $f | cut -d: -f1)" || exit 1; done && ! grep -rn -- '--online' common/scripts */scripts | grep -v -- '--no-online'`
- **TMPL-020** `scripts/check` lints the repository's workflows offline with
  `jactionlint --no-online --profile pedantic --strict-exit`, after the shell gates. A missing
  jactionlint, or a repository without workflows, fails the check. (→ D-042)
  Check: `grep -qx 'jactionlint --no-online --profile pedantic --strict-exit' .config/dev-templates/common/scripts/check`
- **TMPL-021** `dev-templates/AGENTS.md` is the agents' guide to the templates (usage, layout,
  hooks, how to test a change); `~/.config/agents/AGENTS.md` points to it.
  Check: `test -f .config/dev-templates/AGENTS.md && grep -qF '~/.config/dev-templates/AGENTS.md' .config/agents/AGENTS.md`
- **TMPL-022** `common/jactionlint.yaml` sets `rules.action-release-cooldown.days` and
  `update.cooldown-days` to 7 and `update.freeze` to true; `setup-project.sh` copies it to the
  project's `.github/jactionlint.yaml`. The `jdx/jactionlint` step of each workflow template
  (TMPL-019) selects `action-release-cooldown` and `unused-ignore`, so a pin to a release
  younger than 7 days fails the job unless its `uses:` line carries
  `# jactionlint ignore=action-release-cooldown`, and that comment fails it once the release
  has aged. (→ D-048)
  Check: `cd .config/dev-templates && f=common/jactionlint.yaml && grep -qx '    days: 7' $f && grep -qx '  cooldown-days: 7' $f && grep -qx '  freeze: true' $f && grep -qF 'copy_if_missing "${common}/jactionlint.yaml" .github/jactionlint.yaml' common/setup-lib.sh && for w in */github/workflows/*.yml; do grep -qE -- '--select=([a-z-]+,)*action-release-cooldown(,|$)' $w && grep -qE -- '--select=([a-z-]+,)*unused-ignore(,|$)' $w || exit 1; done`
