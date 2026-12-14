# Spec: Repo

Scope: `.github/**`, `.config/AGENTS.md`, `.config/dotfiles/**`
Prefix: `REPO`

- **REPO-001** The repository is bare, at `~/.dotfiles`; its worktree is `$HOME`. Every file is
  tracked at its real path; there is no install or symlink step. Symlinks are tracked as
  symlinks. (→ D-010)
  Check (live): `test "$(/usr/bin/git --git-dir="$HOME/.dotfiles" config --get core.bare)" = true`
- **REPO-002** Only files listed by `ls-files` are managed. The bare repo's own config sets
  `core.excludesFile` to `~/.config/dotfiles/gitignore`, an allowlist that ignores everything
  under `$HOME` except what it opens; `status` shows untracked files in what it opens
  (`status.showUntrackedFiles` is unset or `normal`). (→ D-015)
  Check (live): `test "$($DOTFILES_GIT config --local --get core.excludesFile)" = '~/.config/dotfiles/gitignore' && [[ "$($DOTFILES_GIT config --get status.showUntrackedFiles)" =~ ^(normal)?$ ]]`
- **REPO-003** Every tracked file works on any Linux or Unix machine. Files true of one machine
  only (desktop and OS configs such as Omarchy, Hyprland, GTK, systemd units) are not tracked.
  (→ D-001)
  Check: `! $DOTFILES_GIT ls-files | grep -E '^\.config/(hypr|omarchy|gtk-[0-9.]+|systemd|uwsm|walker|waybar)/'`
- **REPO-004** Machine-specific values live in untracked `*.local` files that load after the
  tracked file they extend: `~/.bashrc.local`, `~/.config/git/config.local`,
  `~/.config/claude/AGENTS.local.md`. Tracked files are identical on every machine; other
  differences go through each tool's own conditionals (git `includeIf`, `uname` checks in
  `.bashrc`, SSH `Include`, mise `MISE_ENV` profiles and `os` filters). (→ D-001)
  Check: `! $DOTFILES_GIT ls-files | grep -E '\.local(\.[a-z]+)?$'`
- **REPO-005** No secret is tracked in plain text. A tracked secret is SOPS- or age-encrypted and
  decrypted by mise; the age key is never tracked. gitleaks, with its default rules and
  redacted output, finds no secret in any commit of the history. (→ D-059)
  Check: `GIT_DIR="$($DOTFILES_GIT rev-parse --absolute-git-dir)" GIT_WORK_TREE=. gitleaks git --redact --no-banner --log-level warn .`
- **REPO-006** Repository documentation is `~/.github/README.md`, the Markdown under
  `~/.config/dotfiles/` and the Neovim help files `~/.config/dotfiles/doc/*.txt` (REPO-038).
  Other tracked Markdown is agent input: `AGENTS.md` files, `CLAUDE.md` files that only import
  them, and skill `SKILL.md` files. (→ D-011, D-062)
  Check: `! $DOTFILES_GIT ls-files '*.md' | grep -vE '^\.github/README\.md$|^\.config/dotfiles/|(^|/)(AGENTS|CLAUDE|SKILL)\.md$'`
- **REPO-007** Rules live in `~/.config/dotfiles/spec/`, reasons in
  `~/.config/dotfiles/decisions.md`, usage in the user manual, Neovim help in
  `~/.config/dotfiles/doc/` (REPO-038), with `~/.github/README.md` as the front page
  (REPO-036), the maintenance workflow in the maintenance guide, the same help's chapters
  `doc/dot_10.txt` onwards, the diagrams as plain text in the manual (REPO-015), open work in
  Linear (REPO-019). The README, the manual and the maintenance guide describe in plain words
  and do not restate spec rules. Where a diagram and the spec disagree, the spec holds.
  (→ D-007, D-011, D-014, D-017, D-061, D-062)
- **REPO-008** Every tracked file falls in exactly one spec Scope; every Scope glob matches at
  least one tracked file.
- **REPO-009** Rule IDs are unique across the spec and use their file's Prefix; decision IDs
  (`## D-NNN` headings) are unique in `decisions.md`; every `(→ D-NNN)` names an entry in
  `decisions.md` that is not a tombstone. A tombstone is an entry whose heading is followed
  only by the line `Superseded by D-NNN.`, naming an entry that is not a tombstone, or
  `Withdrawn.`. (→ D-022, D-066)
- **REPO-010** `~/.config/dotfiles/check` checks REPO-008 and REPO-009, runs every `Check:`
  line and prints one line per finding, then runs the bats tests `.config/dotfiles/tests/*.bats`
  (REPO-042) with bats' own output, and exits 1 if a `Check:` line or a test fails. Given a
  spec file name (`agents` or `agents.md`), it runs only that file's `Check:` lines and
  `tests/agents.bats`, if there is one; REPO-008 and REPO-009 are always checked;
  `--no-checks` runs no `Check:` line and no test. It exits 2 on an unknown spec name, or when
  the spec folder or a tool it needs, bats included, is missing. It checks the checkout it lies
  in, two folders above its own (its root): `$HOME` with the bare repo, or a worktree or clone
  with that checkout's own git dir. Outside `$HOME` it runs no `Check (live):` line and prints
  `live` for each, and the live tests skip themselves (REPO-043); it exits 3 when nothing
  failed but a live line or a live test was not run. (→ D-012, D-021, D-072)
  Check: `test -x .config/dotfiles/check && { .config/dotfiles/check --no-checks no-such-spec >/dev/null 2>&1; test $? = 2; } && d=$(mktemp -d) && $DOTFILES_GIT worktree add -q --detach "$d/w" HEAD && { "$d/w/.config/dotfiles/check" --no-checks >/dev/null; r=$?; $DOTFILES_GIT worktree remove --force "$d/w"; rm -rf "$d"; test $r = 0; }`
  Check: `d=$(mktemp -d) && $DOTFILES_GIT worktree add -q --detach "$d/w" HEAD && { cp .config/dotfiles/check "$d/w/.config/dotfiles/check"; printf -- '- **MUX-999** t\n  Check: \x60false\x60' >>"$d/w/.config/dotfiles/spec/multiplexers.md"; "$d/w/.config/dotfiles/check" multiplexers | grep -qx 'FAIL  check: MUX-999: false'; r=$?; $DOTFILES_GIT worktree remove --force "$d/w"; rm -rf "$d"; test $r = 0; }`
- **REPO-012** The bare repo's own config sets `core.hooksPath` to `~/.config/dotfiles/hooks`;
  `~/.config/git/config` does not set it, so project repos keep their own hooks.
  Check (live): `test "$($DOTFILES_GIT config --local --get core.hooksPath)" = '~/.config/dotfiles/hooks' && ! git config --file .config/git/config --get core.hooksPath`
- **REPO-013** After every pull, merge or rebase (not amend) the hooks run `mise install` in
  `$HOME`. A missing mise or a failed install exits non-zero with a message naming the command
  to run.
- **REPO-014** The hooks are POSIX sh; `check` is bash. All scripts under
  `~/.config/dotfiles/`, the bats tests and their helpers included, follow the Google Shell
  Style Guide.
  Check: `f=".config/dotfiles/hooks/* .config/dotfiles/check .config/dotfiles/try .config/dotfiles/worktree .config/dotfiles/worktree-test .config/dotfiles/upgrade .config/dotfiles/tests/*.bats .config/dotfiles/tests/helpers.bash"; shellcheck --rcfile .config/dotfiles/.shellcheckrc $f && shfmt -i 2 -ci -bn -d $f`
- **REPO-015** The diagrams are plain text in the user manual's chapter `doc/dot_07.txt`,
  drawn by hand, and there are no diagrams anywhere else. They show the model: layers, scopes,
  owners and how they connect. Besides mise they name no tool, file or command, so they change
  only when the model does. (→ D-014)
  Check: `test ! -e .config/dotfiles/diagrams && ! $DOTFILES_GIT ls-files | grep -qiE '\.(d2|svg|png|mmd|dot)$'`
- **REPO-016** The allowlist opens a whole folder only if nothing but the dotfiles writes to
  it, or if the folder's own tracked `.gitignore` is an allowlist; single files anywhere else.
  Every tracked `.gitignore` inside an opened folder is an allowlist: its first rule is `*`.
  It ignores `*.local` and `*.local.*` everywhere. One machine's exceptions go in the
  untracked `~/.dotfiles/info/exclude`. (→ D-015, D-032)
  Check: `grep -qx '\*\.local' .config/dotfiles/gitignore && grep -qx '\*\.local\.\*' .config/dotfiles/gitignore`
  Check: `for f in $($DOTFILES_GIT ls-files | grep -E '(^|/)\.gitignore$'); do test "$(grep -vE '^[[:space:]]*(#|$)' "$f" | head -n 1)" = '*' || { echo "$f: first rule is not *"; exit 1; }; done`
- **REPO-017** No tracked file is ignored, and `status` lists no untracked file.
  Check (live): `test -z "$($DOTFILES_GIT ls-files -ci --exclude-standard)" && ! $DOTFILES_GIT status --porcelain | grep -q '^??'`
- **REPO-018** Every block of the allowlist (lines separated by blank lines) starts with a
  comment saying what the block opens or ignores. The allowlist is the one description of what
  is tracked; the README links it and does not list tracked paths. (→ D-016)
  Check: `awk 'NF && !seen && !/^#/ {print FILENAME":"FNR": block does not start with a comment: "$0; bad=1} {seen=NF>0} END {exit bad}' .config/dotfiles/gitignore`
- **REPO-019** Open work (planned changes, untested paths, ideas) lives as issues in the Linear
  team `DEV`, labeled `dotfiles`, the lowercase Prefix of each spec file it concerns
  (`mise`, `agent`, ...; the Housekeeping issue has none, REPO-040), and exactly one label of
  the group `lane` (REPO-022). No tracked
  file holds a TODO or open-questions list. The GitHub repository has issues turned off.
  (→ D-017, D-020)
- **REPO-020** Every commit message has a line `Closes DEV-N` (the commit finishes issue N of
  team `DEV`) or `Part of DEV-N` (it advances it). The user MAY commit without one by
  bypassing the hook (`--no-verify`); an agent MUST NOT. (→ D-017, D-018)
- **REPO-021** The `commit-msg` hook in `~/.config/dotfiles/hooks/` rejects a message without a
  REPO-020 line and says what to add. (→ D-018)
  Check: `h=.config/dotfiles/hooks/commit-msg; d=$(mktemp -d); printf 'x\n' >$d/a; printf 'x\n\nPart of DEV-1\n' >$d/b; ! $h $d/a 2>/dev/null && $h $d/b; r=$?; rm -r $d; exit $r`
- **REPO-022** An issue's lane is `live` if what it changes is only read from `$HOME` or has
  no file to branch, so a worktree can't hold it: `.config/dotfiles/hooks/**`,
  `.config/dotfiles/gitignore`, `.config/agents/**`, `.config/claude/**`, `.config/mise/**`,
  or settings in an external service (Linear, GitHub). Otherwise it is `worktree`. The
  Housekeeping issue is `live` (REPO-040). (→ D-020, D-068)
- **REPO-023** `$HOME` has `main` checked out. A `worktree` issue is built on its own branch,
  named by Linear's `gitBranchName`, in its own git worktree at `~/wt/<gitBranchName>`, which
  the allowlist ignores, and reaches `main` only through a GitHub pull request. `live` issues
  are committed to `main` in `$HOME`, one at a time. (→ D-020, D-026)
  Check (live): `test "$($DOTFILES_GIT symbolic-ref --short HEAD)" = main`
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
  has no `try`: `.config/agents/**` and `.config/claude/**` stay `live` (REPO-022). (→ D-024)
  Check: `r=$(pwd -P); if [ "$r" = "$(cd ~ && pwd -P)" ]; then .config/dotfiles/try bash -c true 2>/dev/null; test $? = 2; else test "$(.config/dotfiles/try bash -c 'echo "$HOME"')" = "$r"; fi`
- **REPO-027** Linear's GitHub integration has access to `pauluhlenbruck/dotfiles` only. It
  links branches (by Linear's branch name), commits (through the repo's push webhook) and pull
  requests to `DEV` issues, reading REPO-020 lines. Team `DEV`'s pull request and commit
  automation: PR drafted, and PR or commit open → In Progress; review request or activity →
  no action; merged → Done. A `Closes DEV-N` commit pushed to `main` sets issue N to Done.
  (→ D-025)
- **REPO-028** `.config/dotfiles/worktree` works on the bare repo `~/.dotfiles`, wherever it
  lies, and drives the running herdr session (`--session <name>` picks another).
  `worktree start DEV-N <branch> [<title>]` leaves `<branch>` (created from `main` if missing)
  checked out at `~/wt/<branch>`, with mise ignoring the worktree's
  `.config/mise/config.toml`, open in the herdr workspace `DEV-N <title>` under a parent
  workspace `dotfiles` on `~/.dotfiles`, and Claude Code running as the herdr agent `dev-N` in
  the workspace's `.config` with the task `Work on DEV-N with the dotfiles-change skill.`; run
  again, it reuses all of these and starts no second agent. `worktree finish <branch>` refuses
  unless the branch's pull request is merged (`--force` skips that and drops uncommitted
  changes), then removes the worktree, mise's ignore of its config, its herdr workspace and
  agent, the local branch, a remote branch still on `origin`, and empty folders under `~/wt`;
  the parent workspace `dotfiles` stays. Usage errors exit 2. (→ D-026, D-065)
  Check: `w=.config/dotfiles/worktree; test -x $w && { $w >/dev/null 2>&1; test $? = 2; } && { $w start >/dev/null 2>&1; test $? = 2; } && { $w finish >/dev/null 2>&1; test $? = 2; }`
  Check: `.config/dotfiles/worktree-test`
- **REPO-029** `.github/workflows/check.yml` runs the checkout's `.config/dotfiles/check` on
  GitHub Actions for every pull request to `main` and every push to `main`. mise installs the
  tools the `Check:` lines and the bats tests need, bats included, from the checkout's `mise.lock` (`--locked`), with mise itself
  at the `min_version` of `.config/mise/config.toml`. The job fails unless `check` exits 0 or
  3; its summary names every failed `Check:` line and test, and every rule whose line printed
  `live` or whose test skipped as live. A step of the `check` job runs
  jactionlint's online rules on `check.yml`, `fresh.yml` (REPO-035) and the workflow templates
  with the job's token,
  `--online=strict` and `--strict-exit`, so a finding or a skipped lookup fails the job.
  Actions are pinned by commit SHA, and the workflow passes jactionlint with the `pedantic`
  profile, findings of every level failing. (→ D-030, D-036, D-037, D-039, D-040, D-041)
  Check: `w=.github/workflows/check.yml; jactionlint --no-online --profile pedantic --strict-exit $w && test "$(yq '.on | keys | sort | join(" ")' $w)" = 'pull_request push' && test "$(yq '[.on[].branches[]] | join(" ")' $w)" = 'main main' && test "$(yq '.jobs.check.steps[] | select(.id == "mise") | .with.version' $w)" = "$(sed -nE 's/^min_version = "(.*)"$/\1/p' .config/mise/config.toml)" && yq -e '.jobs.check.steps[] | select(.id == "mise") | .with.install_args | test("^--locked ")' $w >/dev/null && yq -e '.jobs.check.steps[] | select(.id == "jactionlint-online") | ((.env.GITHUB_TOKEN == "${{ github.token }}") and (.run | (test("--online=strict") and test("--online-token-env=GITHUB_TOKEN") and test("--strict-exit"))))' $w >/dev/null`
- **REPO-030** `pauluhlenbruck/dotfiles` has one active ruleset, `main`, on the default branch.
  It requires a pull request merged by squash only and the status checks `check`,
  `install (ubuntu:26.04)` and `install (archlinux:latest)` (REPO-035) from GitHub Actions,
  passing on a branch up to date with `main`. Its one bypass actor is the Repository admin
  role in mode `always`, so `live` commits are pushed to `main` from `$HOME`. The repository offers "Update branch" on pull requests. (→ D-031, D-051)
  Check (live): `r=repos/pauluhlenbruck/dotfiles; id=$(gh api $r/rulesets --jq '[.[] | select(.target == "branch")] | if length == 1 and .[0].name == "main" then .[0].id else empty end') && gh api $r/rulesets/$id | jq -e '.enforcement == "active" and .conditions.ref_name.include == ["~DEFAULT_BRANCH"] and .bypass_actors == [{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always"}] and any(.rules[]; .type == "pull_request" and .parameters.allowed_merge_methods == ["squash"]) and any(.rules[]; .type == "required_status_checks" and .parameters.strict_required_status_checks_policy and (.parameters.required_status_checks | sort_by(.context)) == [{"context": "check", "integration_id": 15368}, {"context": "install (archlinux:latest)", "integration_id": 15368}, {"context": "install (ubuntu:26.04)", "integration_id": 15368}])' >/dev/null && gh api $r --jq .allow_update_branch | grep -qx true`
- **REPO-031** Every linter the dotfiles' own checks run (the spec's `Check:` lines and
  `.github/workflows/check.yml`: shellcheck, jactionlint) runs at its strictest as TMPL-018
  defines it. Each exception is named with its reason in the tool's config file, or, for an
  option left off in a `Check:` line, in the decision that rule links. Formatters (shfmt,
  stylua) run in check mode. (→ D-037, D-038)
  Check: `grep -qx 'enable=all' .config/dotfiles/.shellcheckrc && ! grep -hE '^ *Check( \(live\))?: ' .config/dotfiles/spec/*.md | grep -oE '(shfmt|stylua) [^;&|]*' | grep -vE '^shfmt .* -d |^stylua --check '`
- **REPO-032** Every jactionlint call in a `Check:` line passes `--no-online`: `check` never
  queries the GitHub API for jactionlint and needs no token for it. (→ D-040)
  Check: `! grep -hE '^ *Check( \(live\))?: ' .config/dotfiles/spec/*.md | grep -oE 'jactionlin[t] [^;&|]*' | grep -v -- '--no-online'`
- **REPO-033** Every action that `.github/workflows/check.yml` and the workflow templates pin is
  a release at least 7 days old, unless its `uses:` line carries
  `# jactionlint ignore=action-release-cooldown` and the comment line above it gives the
  reason. `.github/jactionlint.yaml` is a symlink to
  `.config/dev-templates/common/jactionlint.yaml` (TMPL-022), and the online jactionlint step
  of `check.yml` (REPO-029) selects `action-release-cooldown` and `unused-ignore`. (→ D-048)
  Check: `w=.github/workflows/check.yml; test "$(readlink .github/jactionlint.yaml)" = ../.config/dev-templates/common/jactionlint.yaml && yq -e '.jobs.check.steps[] | select(.id == "jactionlint-online") | .run | (test("--select=([a-z-]+,)*action-release-cooldown(,|\s|$)") and test("--select=([a-z-]+,)*unused-ignore(,|\s|$)"))' $w >/dev/null`
- **REPO-034** `.config/dotfiles/install` sets up a machine of every supported system
  (REPO-039) with one command,
  `curl -fsSL https://raw.githubusercontent.com/pauluhlenbruck/dotfiles/main/.config/dotfiles/install | sh`.
  It is POSIX sh and asks nothing but `sudo`'s password. On any other system, on any failure
  and on `INT`, `TERM` or `HUP` it exits non-zero with a message that names the next step and
  leaves no temporary file. It refuses to run as root through `sudo` (`SUDO_USER` names a user
  other than `root`) unless `DOTFILES_ALLOW_ROOT=1`. When it succeeds, MISE-001's packages are
  installed; `~/.dotfiles` is a bare clone of `$DOTFILES_REPO` (default
  `https://github.com/pauluhlenbruck/dotfiles.git`), configured as REPO-002 and REPO-012 say,
  with `$DOTFILES_REF` (default `main`) checked out, and every file the checkout replaced, and
  `~/.gitconfig`, is listed and moved into a new `~/.dotfiles-backup/<timestamp>/`; mise is
  installed from one pinned release (`# pin:`) whose installer matched a pinned sha256 before
  it ran, and `mise install` and `mise doctor` passed; and when `~/.config/git/config.local`
  sets no git identity, the commands that set one are printed. When `~/.dotfiles` exists and
  is not a bare clone of the same repo, it changes nothing. A second run changes no file.
  (→ D-049, D-050, D-060, D-065)
  Check: `f=.config/dotfiles/install; test -x $f && shellcheck --rcfile .config/dotfiles/.shellcheckrc $f && shfmt -i 2 -ci -bn -d $f`
- **REPO-035** `.github/workflows/fresh.yml` tests `.config/dotfiles/install` on clean systems
  on every pull request to `main`, every push to `main`, weekly on `main` (`schedule`) and by
  hand (`workflow_dispatch`): one job per container image in its matrix (`ubuntu:26.04`,
  `archlinux:latest`), with no checkout and no action, as a new user with passwordless `sudo`
  and the job's token in `MISE_GITHUB_TOKEN`. The job pipes the commit's install script from
  `raw.githubusercontent.com` to `sh`, with `DOTFILES_REPO` and `DOTFILES_REF` naming the
  repository and the branch under test, and fails unless:
  `curl … | sudo sh` is refused as REPO-034 says and leaves no `/root/.dotfiles`;
  `HEAD` of `~/.dotfiles` is then the commit under test;
  `~/.config/dotfiles/check`, in a login shell, prints no `FAIL` but REPO-030's and, off
  `main`, REPO-023's, fails no bats test, and does not exit 3;
  `mise install` in a new Rust project (MISE-010) and in a new TypeScript project that pins a
  `node` and a `pnpm` older than the global ones gets their toolchains and leaves
  `~/.config/mise/mise.lock` unchanged (MISE-016).
  Its summary lists the failures. The workflow passes jactionlint with the `pedantic` profile.
  Each job of its matrix is a required status check of REPO-030.
  (→ D-051, D-055, D-056, D-060, D-065)
  Check: `w=.github/workflows/fresh.yml; jactionlint --no-online --profile pedantic --strict-exit $w && test "$(yq '.on | keys | sort | join(" ")' $w)" = 'pull_request push schedule workflow_dispatch' && test "$(yq '[.on.pull_request.branches[], .on.push.branches[]] | join(" ")' $w)" = 'main main' && yq -e '.on.schedule | ((length == 1) and (.[0].cron | test(" \* \* [0-6]$")))' $w >/dev/null && test "$(yq '.jobs.install.strategy.matrix.system | join(" ")' $w)" = 'ubuntu:26.04 archlinux:latest' && test "$(yq '.jobs.install.container.image' $w)" = '${{ matrix.system }}' && test "$(yq '[.jobs[].steps[] | select(has("uses"))] | length' $w)" = 0 && test "$(yq '[.jobs.install.steps[].id | select(.)] | join(" ")' $w)" = 'refuse-sudo install head check rust typescript' && test "$(yq '.jobs.install.steps[] | select(.id == "install") | .env.MISE_GITHUB_TOKEN' $w)" = '${{ github.token }}' && yq -e '.jobs.check.steps[] | select(.id == "jactionlint-online") | .run | contains(".github/workflows/fresh.yml")' .github/workflows/check.yml >/dev/null && for s in $(yq '.jobs.install.strategy.matrix.system[]' $w); do grep -qF "{\"context\": \"install ($s)\", \"integration_id\": 15368}" .config/dotfiles/spec/repo.md || exit 1; done`
- **REPO-036** `~/.github/README.md` is the repository's front page, written for the owner, in
  at most 60 lines: a short summary of the dotfiles, the supported systems (for each, whether
  the install script supports it, CI tests it and it is in daily use), the install command,
  which runs without editing, a link to the help chapter `doc/dot_03.txt` on the steps after
  installing, and links to the other documents. The user manual is the Neovim help chapters
  `~/.config/dotfiles/doc/dot_01.txt` to `dot_07.txt`, each linked from the table of contents
  `doc/dotfiles.txt`: the approach behind the dotfiles, what the install script does, a short
  note on forking for someone who wants to use them for their own config, the steps after
  installing (tag `dotfiles-after-installing`), everyday use, upgrading, adapting them, how
  they fit together, and known limitations. `~/.config/dotfiles/manual.md` does not exist. How
  the owner maintains them (issues, lanes, worktrees, pull requests, the `commit-msg` hook,
  agent skills) is in the maintenance guide, the help chapters `doc/dot_10.txt` onwards, one
  per section, each linked from the second part of `doc/dotfiles.txt`;
  `~/.config/dotfiles/maintaining.md` does not exist. The README links `doc/dotfiles.txt` and
  `doc/dot_03.txt`; every relative link in the README, `.txt` targets included, names a path
  in the checkout.
  (→ D-061, D-062)
  Check: `r=.github/README.md; d=.config/dotfiles/doc; test ! -e .config/dotfiles/manual.md && test ! -e .config/dotfiles/maintaining.md && test -f $d/dot_10.txt && test "$(wc -l <$r)" -le 60 && grep -qF '](../.config/dotfiles/doc/dotfiles.txt)' $r && grep -qF '](../.config/dotfiles/doc/dot_03.txt)' $r && grep -qF '*dotfiles-after-installing*' $d/dot_03.txt && for f in $d/dot_0[1-7].txt $d/dot_1[0-9].txt; do grep -qF "|$(basename $f)|" $d/dotfiles.txt || exit 1; done`
  Check: `f=.github/README.md; for l in $(grep -oE '\]\([^)#]+' "$f" | cut -c3- | grep -vE '^[a-z]+:'); do test -e "$(dirname "$f")/$l" || { echo "$f: broken link $l"; exit 1; }; done`
- **REPO-037** The `pre-commit` hook in `~/.config/dotfiles/hooks/` runs gitleaks on the staged
  changes with redacted output and rejects the commit when it finds a secret. A missing
  gitleaks exits non-zero with a message naming the command to run. The user MAY skip it with
  `--no-verify`; an agent MUST NOT. (→ D-059)
  Check: `h="$PWD/.config/dotfiles/hooks/pre-commit"; d=$(mktemp -d); cd "$d" && git init -q && printf 'a\n' >a && git add a && "$h" >/dev/null 2>&1 && printf 'token = "ghp_%s"\n' "$(head -c 64 /dev/urandom | base64 | tr -dc A-Za-z0-9 | head -c 36)" >b && git add b && ! "$h" >/dev/null 2>&1; r=$?; rm -rf "$d"; exit $r`
- **REPO-038** The Neovim help files are `~/.config/dotfiles/doc/*.txt`, written in vimdoc as
  `:help help-writing` describes. Neovim's tree-sitter `vimdoc` parser finds no error in them,
  `:helptags` finds no duplicate tag, no help tag is also a spec rule ID or decision ID, every
  `|link|` and `'option'` link names a tag of these files, a spec rule or decision (NVIM-014)
  or a tag of Neovim's own help, and no line is wider than 78 columns. `doc/dotfiles.txt`
  defines the tag `dotfiles`, the table of contents. `doc/tags` is generated (NVIM-013) and
  never tracked. (→ D-062, D-063)
  Check: `nvim --clean --headless --cmd 'set rtp^=.config/nvim' -c 'lua require("dotfiles_help").check(".config/dotfiles/doc")'`
  Check: `! $DOTFILES_GIT ls-files --error-unmatch .config/dotfiles/doc/tags >/dev/null 2>&1`
- **REPO-039** The supported systems are Debian, Ubuntu, Arch Linux and their derivatives.
  (→ D-065)
- **REPO-040** Team `DEV` has at most one open `dotfiles` issue titled `Housekeeping`,
  labeled `dotfiles` and `live` and with no Prefix label. A housekeeping change changes nothing
  in `.config/dotfiles/spec/` or `.config/dotfiles/decisions.md`, adds no tracked file, and
  changes neither `.config/dotfiles/install` nor `.github/**`. It belongs to the Housekeeping
  issue, whatever the lane of its files, and is committed to `main` in `$HOME` with a line
  `Part of DEV-N` naming that issue, after `check` exits 0, with no pull request and no outcome
  comment. Only the user closes the Housekeeping issue. (→ D-068)
- **REPO-041** `.config/dotfiles/upgrade tools` runs only in `$HOME` and stops, changing
  nothing, while a tracked file under `.config/mise/` has uncommitted changes. It runs
  `mise up` (never `--bump`) and `mise install`, locks as MISE-007 says and fails when the
  second lock changes a file, and runs `check-pins.sh` (MISE-011). `upgrade actions` runs only
  outside `$HOME`, in a worktree or clone: it applies `jactionlint update` to `check.yml` and
  the workflow templates, then runs that checkout's `check-pins.sh`. Both stop at the first
  failing step, exit 1 then, and end with the changed files and what is left to review by
  hand, a `min_version` older than the running mise included (MISE-013), which they never edit.
  They never stage or commit. Usage errors, the wrong checkout and a missing tool exit 2. (→ D-069)
  Check: `u=.config/dotfiles/upgrade; test -x $u && { $u >/dev/null 2>&1; test $? = 2; } && { $u nope >/dev/null 2>&1; test $? = 2; } && if [ "$(pwd -P)" = "$(cd ~ && pwd -P)" ]; then $u actions >/dev/null 2>&1; else $u tools >/dev/null 2>&1; fi; test $? = 2`
- **REPO-042** The bats tests are `.config/dotfiles/tests/<spec>.bats`, one file per spec file
  that has tests, named after it, and their one helper file `tests/helpers.bash`, which every
  test file loads with `load helpers`. Every test carries a `# bats test_tags=` line with at
  least one rule ID, and every rule ID among its tags names a rule of the spec file its test
  file is named after. A test's name starts with `<RULE-ID>: `, naming one of its rule-ID tags.
  The tests use no bats library (bats-support, bats-assert, bats-file). A test reads tracked
  files by their path from the root, so a worktree tests its own branch. A test that reads
  anything outside the checkout (`$HOME`, global git config, the bare repo) calls `require_live`
  first. A rule whose check needs both gets one test of each kind. (→ D-072)
- **REPO-043** `tests/helpers.bash` starts every test in the checkout's root, the folder three
  above it, and gives it `$DOTFILES_ROOT`, the root's git command `$DOTFILES_GIT` (REPO-010's,
  or the same derived from the root when bats runs without `check`), `require_live`, which
  skips the test with the reason `live` unless the root is `$HOME`, and `temp_worktree`, which
  adds a detached worktree of `HEAD` under `$BATS_TEST_TMPDIR` and prints its path. The
  helpers' `teardown` removes every worktree `temp_worktree` added, also when the test failed
  or bats was interrupted. The helpers require bats 1.5.0 (`bats_require_minimum_version`), so
  tests use `run !` and `run -N` without a warning. (→ D-072)
