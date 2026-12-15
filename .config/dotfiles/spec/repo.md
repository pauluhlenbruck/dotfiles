# Spec: Repo

Scope: `.github/**`, `.config/AGENTS.md`, `.config/dotfiles/**`
Prefix: `REPO`

- **REPO-001** The repository is bare, at `~/.dotfiles`; its worktree is `$HOME`. Every file is
  tracked at its real path; there is no install or symlink step. Symlinks are tracked as
  symlinks. (→ D-010)
- **REPO-002** Only files listed by `ls-files` are managed. The bare repo's own config sets
  `core.excludesFile` to `~/.config/dotfiles/gitignore`, an allowlist that ignores everything
  under `$HOME` except what it opens; `status` shows untracked files in what it opens
  (`status.showUntrackedFiles` is unset or `normal`). (→ D-015)
- **REPO-003** Every tracked file works on every machine of a supported system (REPO-039). It
  finds `git` on `PATH`, never at a fixed path. Files true of one machine only (desktop and OS
  configs such as Omarchy, Hyprland, GTK, systemd units) are not tracked. (→ D-001)
- **REPO-004** Machine-specific values live in untracked `*.local` and `*.local.*` files that
  load after the tracked file they extend: `~/.bashrc.local`, `~/.config/git/config.local`,
  `~/.config/claude/AGENTS.local.md`, `~/.config/mise/config.local.toml`.
  `.config/dotfiles/install` creates each of them empty when it is missing and never changes one
  that exists. Tracked files are identical on every machine; other
  differences go through each tool's own conditionals (git `includeIf`, `uname` checks in
  `.bashrc`, SSH `Include`, mise `MISE_ENV` profiles and `os` filters). (→ D-001)
- **REPO-005** No secret is tracked in plain text. A tracked secret is SOPS- or age-encrypted and
  decrypted by mise; the age key is never tracked. gitleaks, with its default rules and
  redacted output, finds no secret in any commit of the history. (→ D-059)
- **REPO-006** Repository documentation is `~/.github/README.md`, the Markdown under
  `~/.config/dotfiles/` and the Neovim help files `~/.config/dotfiles/doc/*.txt` (REPO-038).
  Other tracked Markdown is agent input: `AGENTS.md` files, `CLAUDE.md` files that only import
  them, and skill `SKILL.md` files. (→ D-011, D-062)
- **REPO-007** Rules live in `~/.config/dotfiles/spec/`, reasons in
  `~/.config/dotfiles/decisions.md`, open work in Linear (REPO-019), and what people read in
  `~/.github/README.md` and the Neovim help `~/.config/dotfiles/doc/` (REPO-036, REPO-038), the
  diagrams as plain text in the help (REPO-015). Each fact has one home. The README and the
  help say in plain words what to do and link a spec rule where its conditions matter; they do
  not restate rules, and neither repeats what the other holds. Where a diagram and the spec
  disagree, the spec holds. (→ D-007, D-011, D-014, D-017, D-061, D-062)
- **REPO-008** Every tracked file falls in exactly one spec Scope; every Scope glob matches at
  least one tracked file.
- **REPO-009** Rule IDs are unique across the spec and use their file's Prefix; decision IDs
  (`## D-NNN` headings) are unique in `decisions.md`; every `(→ D-NNN)` names an entry in
  `decisions.md` that is not a tombstone. A tombstone is an entry whose heading is followed
  only by the line `Superseded by D-NNN.`, naming an entry that is not a tombstone, or
  `Withdrawn.`. (→ D-022, D-066)
- **REPO-010** `~/.config/dotfiles/check` runs the bats tests `.config/dotfiles/tests/*.bats`
  (REPO-042) of the checkout it lies in, `$HOME` or a worktree or clone, and fails when a test
  fails or bats prints a warning, naming it; a live test that skips outside `$HOME` (REPO-043)
  does not fail it. It leaves out the tests tagged `network` or `slow`, and those an
  `--exclude <tag>` names, and says how many; `--network` and `--slow` run them. Given a spec
  name such as `agents`, it runs only that spec's tests. A usage error or a missing tool exits
  2. However it ends, signals included, it leaves no temporary folder or worktree.
  (→ D-012, D-021, D-072, D-074, D-076)
- **REPO-012** The bare repo's own config sets `core.hooksPath` to `~/.config/dotfiles/hooks`;
  `~/.config/git/config` does not set it, so project repos keep their own hooks.
- **REPO-013** After every pull, merge or rebase (not amend) the hooks run `mise install` in
  `$HOME`. A missing mise or a failed install exits non-zero with a message naming the command
  to run.
- **REPO-014** The hooks are POSIX sh; `check` is bash. All scripts under
  `~/.config/dotfiles/`, the bats tests and their helpers included, follow the Google Shell
  Style Guide.
- **REPO-015** The diagrams are plain text in the user manual's chapter `doc/dot_07.txt`,
  drawn by hand, and there are no diagrams anywhere else. They show the model: layers, scopes,
  owners and how they connect. Besides mise they name no tool, file or command, so they change
  only when the model does. (→ D-014)
- **REPO-016** The allowlist opens a whole folder only if nothing but the dotfiles writes to
  it, or if the folder's own tracked `.gitignore` is an allowlist; single files anywhere else.
  Every tracked `.gitignore` inside an opened folder is an allowlist: its first rule is `*`.
  It ignores `*.local` and `*.local.*` everywhere. One machine's exceptions go in the
  untracked `~/.dotfiles/info/exclude`. (→ D-015, D-032)
- **REPO-017** No tracked file is ignored, and `status` lists no untracked file.
- **REPO-018** Every block of the allowlist (lines separated by blank lines) starts with a
  comment saying what the block opens or ignores. The allowlist is the one description of what
  is tracked; the README links it and does not list tracked paths. (→ D-016)
- **REPO-019** Open work (planned changes, untested paths, ideas) lives as issues in the Linear
  team `DEV`, labeled `dotfiles`, the lowercase Prefix of each spec file it concerns
  (`mise`, `agent`, ...; the Housekeeping issue has none, REPO-040), plus `ci` when REPO-046
  says so. No tracked file holds a TODO or open-questions list. The GitHub repository has
  issues turned off. (→ D-017, D-085)
- **REPO-020** Every commit message has a line `Closes DEV-N` (the commit finishes issue N of
  team `DEV`) or `Part of DEV-N` (it advances it). The user MAY commit without one by
  setting `DOTFILES_NO_ISSUE=1` for that commit, which skips only the `commit-msg` check;
  Claude Code's settings deny it to agents (AGENT-017). (→ D-017, D-018)
- **REPO-021** The `commit-msg` hook in `~/.config/dotfiles/hooks/` rejects a message without a
  REPO-020 line and says what to add. It accepts any message when `DOTFILES_NO_ISSUE=1` is
  set. (→ D-018)
- **REPO-022** A change takes one of two routes, chosen when its work starts and kept in no
  label. Direct, the default: it is committed to `main` in `$HOME` after `check` exits 0, one
  change at a time. Pull request: it is built in a worktree (REPO-023) and reaches `main`
  through a GitHub pull request; a change takes it when its issue has the label `ci`
  (REPO-046) or the user asks for it to be worked in parallel. A change to what is only read
  from `$HOME` or has no file to branch is always direct: `.config/dotfiles/hooks/**`,
  `.config/dotfiles/gitignore`, `.config/agents/**`, `.config/claude/**`, `.config/mise/**`,
  and settings in an external service (Linear, GitHub). (→ D-020, D-085)
- **REPO-023** `$HOME` has `main` checked out. A change on the pull request route (REPO-022)
  is built on its issue's own branch, named by Linear's `gitBranchName`, in its own git
  worktree at `~/wt/dev-N`, which the allowlist ignores, and reaches `main` only through a
  GitHub pull request. (→ D-020, D-026)
- **REPO-024** A pull request is squash-merged, and GitHub deletes its branch on merge. Its
  title follows the commit format (`<component>: <what> (<RULE-IDs>)`) and its description has
  the REPO-020 line; together they are the commit message on `main`. (→ D-020, D-026)
- **REPO-025** A new rule takes the next free ID of its Prefix, and a new decision the next
  free `D-NNN`, counted on the branch's base. Before a pull request merges, its branch is
  rebased on `main` and `check` runs; an ID that `main` has taken since is renumbered to the
  next free one on `main`, together with every reference to it in the branch and the pull
  request title. IDs on `main` are never renumbered or reused. (→ D-022)
- **REPO-026** `.config/dotfiles/try <tool> [<arg>...]` starts `nvim`, `tmux`, `herdr` or `bash`
  with the configs of the checkout it lies in, without changing `$HOME` or running servers; in
  `$HOME` it exits 2. Every tool uses the live mise. `nvim` reads `<root>/.config` and keeps
  plugins and state under `<root>/.local` and `<root>/.cache`. `tmux` and `herdr` run their own
  server named `try-<checkout folder>`. `bash` is a login shell with `HOME=<root>`. Claude Code
  has no `try`: `.config/agents/**` and `.config/claude/**` stay direct (REPO-022). (→ D-024)
- **REPO-027** Linear's GitHub integration has access to `pauluhlenbruck/dotfiles` only. It
  links branches (by Linear's branch name), commits (through the repo's push webhook) and pull
  requests to `DEV` issues, reading REPO-020 lines. Team `DEV`'s pull request and commit
  automation: PR drafted, and PR or commit open → In Progress; review request or activity →
  no action; merged → Done. A `Closes DEV-N` commit pushed to `main` sets issue N to Done.
  (→ D-025)
- **REPO-028** `.config/dotfiles/worktree start DEV-N <branch> [<title>]` leaves `<branch>`
  (from `main` if new) checked out at `~/wt/dev-N`, mise ignoring that checkout's
  `config.toml`, a temp folder `/tmp/wt/dev-N` only the user can open, and Claude Code working
  on the issue as the herdr agent `dev-N`, with that folder as `TMPDIR`, in a herdr workspace
  of its own; run again, it starts nothing twice. With `--no-agent` it leaves only the branch,
  the ignore and the temp folder, and needs no herdr. `worktree finish DEV-N` refuses unless
  the branch's pull request is merged (`--force` skips that and drops uncommitted changes),
  then removes all that `start` left, and the branch locally and on `origin`. Usage errors exit
  2. (→ D-026, D-065)
- **REPO-029** `.github/workflows/check.yml` runs the checkout's `.config/dotfiles/check` on
  GitHub Actions for every pull request to `main` and every push to `main`. mise installs the
  core tools (MISE-017), and no other, from the checkout's `mise.lock` (`--locked`), with mise
  itself at the `min_version` of `.config/mise/config.toml`; the job reads both from that file.
  The job runs `check`, then `check --network --slow editor` (NVIM-007), and fails unless both
  exit 0; its summary names every failed test and every test skipped as `live`. It runs twice:
  as `check` on `ubuntu-26.04` and as `check (macos-26)` on `macos-26`, where Homebrew first
  installs the `BREW_PACKAGES` of `.config/dotfiles/install`, as on a supported Mac
  (REPO-034). A step of `check` alone runs jactionlint's online rules on `check.yml`, `fresh.yml` (REPO-035) and the
  workflow templates with the job's token, `--online=strict` and `--strict-exit`, so a finding
  or a skipped lookup fails the job.
  Actions are pinned by commit SHA, and the workflow passes jactionlint with the `pedantic`
  profile, findings of every level failing. (→ D-030, D-035, D-036, D-037, D-039, D-040,
  D-041, D-086)
- **REPO-030** `pauluhlenbruck/dotfiles` has one active ruleset, `main`, on the default branch.
  It requires a pull request merged by squash only and the status checks `check`,
  `templates` (REPO-045), `install (ubuntu:latest)`, `install (debian:latest)`,
  `install (archlinux:latest)`, `install (fedora:latest)` and `install (macos-latest)` (REPO-035)
  from GitHub Actions, passing on a branch up to date with `main`. Its one bypass actor is the Repository admin
  role in mode `always`, so direct commits (REPO-022) are pushed to `main` from `$HOME`. The repository offers "Update branch" on pull requests.
  Its tests read GitHub's API and are tagged `network` (REPO-042); without `gh` logged in, or
  without admin access to the repository, they fail with a message that names what is missing.
  (→ D-031, D-051, D-075)
- **REPO-031** Every linter the dotfiles' own checks run (the bats tests and
  `.github/workflows/check.yml`: shellcheck, jactionlint) runs at its strictest as
  TMPL-018 defines it. Each exception is named with its reason in the tool's config file, or,
  for an option left off in a test, in the decision that rule links.
  Formatters (shfmt, stylua) run in check mode. (→ D-037, D-038)
- **REPO-032** Every jactionlint call in a bats test passes `--no-online`:
  `check` never queries the GitHub API for jactionlint and needs no token for it. (→ D-040)
- **REPO-033** Every action that `.github/workflows/check.yml` and the workflow templates pin is
  a release at least 7 days old, unless its `uses:` line carries
  `# jactionlint ignore=action-release-cooldown` and the comment line above it gives the
  reason. `.github/jactionlint.yaml` is a symlink to
  `.config/dev-templates/common/jactionlint.yaml` (TMPL-022), and the online jactionlint step
  of `check.yml` (REPO-029) selects `action-release-cooldown` and `unused-ignore`. (→ D-048)
- **REPO-034** `.config/dotfiles/install` sets up a machine of every supported system
  (REPO-039) with the one command the README gives (REPO-036). It is POSIX sh and asks nothing
  but `sudo`'s password. On any other system, on any failure and on a signal it exits non-zero,
  names the next step and leaves no temporary file. Run as root through `sudo`, it refuses
  unless `DOTFILES_ALLOW_ROOT=1`. When it succeeds, MISE-001's packages are installed;
  the user's login shell is bash;
  `~/.dotfiles` is a bare clone of `$DOTFILES_REPO` configured as REPO-002 and REPO-012 say,
  with `$DOTFILES_REF` checked out and, when that is a branch, tracking `origin/<branch>`;
  whatever stood in the checkout's way, and everything in `~/.claude` but `child-logs/`
  (AGENT-002), is moved, all or nothing, into a new `~/.dotfiles-backup/<timestamp>/`, so
  `status` lists no untracked file; mise comes from a pinned release whose installer matched a
  pinned sha256, and `mise install` and `mise doctor` passed; REPO-004's machine-local files
  exist; and with no git identity set, it prints the commands that set one. It changes nothing
  when `~/.dotfiles` is a clone of another repo; a second run changes no file, beyond giving a
  branch its missing upstream. With `DOTFILES_DRY_RUN=1` it changes nothing and lists the
  packages and paths it would install and move. (→ D-049, D-050, D-060, D-065, D-081, D-086)
- **REPO-035** `.github/workflows/fresh.yml` tests `.config/dotfiles/install` on pull requests
  and pushes to `main`, weekly and by hand: one job per system of its matrix, with no checkout
  and no action. A Linux job runs in a container of the system's image, as a new user with
  passwordless `sudo`; the macOS job runs on GitHub's `macos-latest` runner, as the runner user
  with the Homebrew its image ships, and runs every command as that user through `sudo` with
  only the system's folders on `PATH`. Each job pipes the commit's
  install script to `sh`, with `DOTFILES_REPO` and `DOTFILES_REF` naming the branch under test,
  and fails unless `sudo sh` is refused (REPO-034), `~/.dotfiles` is at that commit and
  `pull --ff-only` works, `check` passes in a login shell with no live skip (off `main` leaving
  out REPO-023), and `mise install` in new Rust and TypeScript projects leaves `mise.lock`
  unchanged (MISE-016). Each job is a required status check of REPO-030; the workflow passes
  jactionlint's `pedantic` profile. (→ D-051, D-055, D-056, D-060, D-065, D-086)
- **REPO-036** `~/.github/README.md` is the repository's front page, written for the owner, in
  at most 60 lines: what the dotfiles are, that they are the owner's personal setup, which
  others fork instead of installing as it is and which takes no pull requests from other
  repositories, the supported systems, the install command, which
  runs without editing, and links to the help, the spec and the decisions. Only the README
  gives the owner's install command and the list of supported systems. The help has two
  parts, each a set of chapters linked from the table of contents `doc/dotfiles.txt`: the user
  manual, `doc/dot_0N.txt`, how anyone who installed the dotfiles uses, upgrades and adapts
  them, with no word of the owner's workflow (`DEV-`, Linear, routes, worktrees); and the
  maintenance guide, `doc/dot_1N.txt`, the steps the owner takes by hand, linking the spec rules
  and agent skills that govern them. The README links `doc/dotfiles.txt`, the chapter with the
  tag `dotfiles-installation`, which lists what the install changes on a machine, and the
  chapter with the tag `dotfiles-after-installing`; every relative link in the README, `.txt` targets
  included, names a path in the checkout. Which chapter holds what is not a rule.
  (→ D-061, D-062)
- **REPO-037** The `pre-commit` hook in `~/.config/dotfiles/hooks/` runs gitleaks on the staged
  changes with redacted output and rejects the commit when it finds a secret. A missing
  gitleaks exits non-zero with a message naming the command to run. (→ D-059)
- **REPO-038** The Neovim help files are `~/.config/dotfiles/doc/*.txt`, written in vimdoc as
  `:help help-writing` describes. Neovim's tree-sitter `vimdoc` parser finds no error in them,
  `:helptags` finds no duplicate tag, no help tag is also a spec rule ID or decision ID, every
  `|link|` and `'option'` link names a tag of these files, a spec rule or decision (NVIM-014)
  or a tag of Neovim's own help, and no line is wider than 78 columns. `doc/dotfiles.txt`
  defines the tag `dotfiles`, the table of contents. `doc/tags` is generated (NVIM-013) and
  never tracked. (→ D-062, D-063)
- **REPO-039** The supported systems are Debian, Ubuntu, Arch Linux, Fedora and their
  derivatives, and macOS 26 and later on Apple silicon with Homebrew installed in
  `/opt/homebrew`. Fedora's derivatives are the systems whose `/etc/os-release` names `fedora` in
  `ID_LIKE`, but not Red Hat Enterprise Linux and its rebuilds (`rhel` in `ID` or `ID_LIKE`)
  nor Amazon Linux (`ID=amzn`). A supported Linux system running in WSL2 on Windows is
  supported as that system; Fedora's Atomic desktops (`/run/ostree-booted`) are not supported,
  a `toolbox` container on them is. No other tracked file lists the supported systems but the
  README's list of them (REPO-036). Elsewhere a file speaks of the supported systems in
  general, linking this rule or the README's list where a reader needs it, and names a system
  only for a fact true of that system, such as its package names, a CI image or a version it
  ships. (→ D-065, D-079, D-086)
- **REPO-040** Team `DEV` has at most one open `dotfiles` issue titled `Housekeeping`,
  labeled `dotfiles` only. A housekeeping change changes nothing
  in `.config/dotfiles/spec/` or `.config/dotfiles/decisions.md`, adds no tracked file, and
  changes neither `.config/dotfiles/install` nor `.github/**`. It belongs to the Housekeeping
  issue and takes the direct route (REPO-022), with a line `Part of DEV-N` naming that issue
  and no outcome comment. Only the user closes the Housekeeping issue. (→ D-068)
- **REPO-041** `.config/dotfiles/upgrade tools` runs only in `$HOME` and stops, changing
  nothing, while a tracked file under `.config/mise/` has uncommitted changes. It runs
  `mise up` (never `--bump`) and `mise install`, locks as MISE-007 says and fails when the
  second lock changes a file, and runs `check-pins.sh` (MISE-011). `upgrade actions` runs only
  outside `$HOME`, in a worktree or clone: it applies `jactionlint update` to `check.yml` and
  the workflow templates, then runs that checkout's `check-pins.sh`. Both stop at the first
  failing step, exit 1 then, and end with the changed files and what is left to review by
  hand, a `min_version` older than the running mise included (MISE-013), which they never edit.
  They never stage or commit. Usage errors, the wrong checkout and a missing tool exit 2. (→ D-069)
- **REPO-042** The bats tests are `.config/dotfiles/tests/<spec>.bats`, one file per spec file
  that has tests, named after it, and their one helper file `tests/helpers.bash`, which every
  test file loads with `load helpers`. Every test carries a `# bats test_tags=` line with at
  least one rule ID, and every rule ID among its tags names a rule of the spec file its test
  file is named after. A test's name starts with `<RULE-ID>: `, naming one of its rule-ID tags.
  A test that needs the network also carries the tag `network`; one that takes more than a few
  seconds also carries the tag `slow`.
  The tests use no bats library (bats-support, bats-assert, bats-file). A test reads tracked
  files by their path from the root, so a worktree tests its own branch. A test that reads
  anything outside the checkout (`$HOME`, global git config, the bare repo) calls `require_live`
  first. A rule whose check needs both gets one test of each kind. (→ D-072, D-074)
- **REPO-043** `tests/helpers.bash` starts every test in the checkout's root, the folder three
  above it, and gives it `$DOTFILES_ROOT`, the root's git command `$DOTFILES_GIT`,
  `require_live`, which skips the test with the reason `live` unless the root is `$HOME`, and
  `temp_worktree`, which adds a detached worktree of `HEAD` under `$BATS_TEST_TMPDIR` and prints its path. The
  helpers' `teardown` removes every worktree `temp_worktree` added, also when the test failed
  or bats was interrupted with SIGINT. The helpers require bats 1.5.0 (`bats_require_minimum_version`), so
  tests use `run !` and `run -N` without a warning. (→ D-072, D-076)
- **REPO-044** No tracked text file has a conflict marker line left from a merge or rebase: a
  line that starts with `<<<<<<<`, `|||||||` or `>>>>>>>` followed by a space or the line's
  end, or a line that is exactly `=======`. Longer runs of the same character, such as the
  help files' `=` separator lines, are not markers.
- **REPO-045** The job `templates` of `.github/workflows/check.yml` runs on the same events as
  the job `check` (REPO-029). When the pull request, or the push to `main`, changes a path
  under `.config/dev-templates/` or `.config/mise/`, or `.config/dotfiles/check`,
  `.config/dotfiles/tests/templates.bats`, `.config/dotfiles/tests/helpers.bash` or
  `check.yml`, it runs the checkout's `.config/dotfiles/check --network --slow templates`
  (D-074) and fails unless `check` exits 0. mise installs the core tools as in the job `check`.
  When nothing of these changed, it passes without installing a tool. (→ D-030, D-075)
- **REPO-046** A `dotfiles` issue whose change might not work the same on every supported
  system (REPO-039) has the label `ci`: CI must check it before it reaches `main`, so it takes
  the pull request route (REPO-022). An issue that changes a path REPO-022 keeps direct never
  has it. (→ D-020)
- **REPO-047** The `pre-push` hook in `~/.config/dotfiles/hooks/` refuses a push to `main` from
  a linked worktree of the repo and says to open a pull request instead (AGENT-013, REPO-023);
  a push from the main working tree, such as `$HOME`, passes. (→ D-082)
