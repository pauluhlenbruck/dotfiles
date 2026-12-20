# Decisions

Why the dotfiles are as they are, as of now; git keeps how they got there. One entry per
decision, newest at the bottom: a heading with ID, the date it was first decided and a title,
then the decision, `Why:`, `Rejected:` and `Costs:` where they apply, and `Affects:` (spec rule
IDs).

A choice gets an entry only when it is not obvious or alternatives were argued about; a rule
that explains itself links none. A changed or reversed decision rewrites its own entry to what
holds now, without notes on what it said before. When another entry takes over a decision
whole, the old entry keeps its heading and one line, `Superseded by D-NNN.`; a decision dropped
with nothing in its place keeps `Withdrawn.`. Rules link only live entries (REPO-009). IDs are
never reused: a new entry takes the highest ID plus one (REPO-025).

## D-001 · 2026-12-10 · One tracked tree for every machine
Tracked configs are portable; anything true of one machine stays untracked in `*.local` files.
Portable means every machine of a supported system (REPO-039), not any Unix: only those are
installed and tested. Programs are found on `PATH`; `git` is run as `command git`, which skips
a shell function or alias of that name.
Why: the same checkout must work on every machine, not only today's (an Ubuntu server, Ubuntu
on WSL and Omarchy). A promise for systems nothing tests is one the spec cannot keep.
Rejected: `/usr/bin/git` (breaks where git lives elsewhere, such as Homebrew or NixOS, and
guards against nothing `command git` does not).
Affects: REPO-003, REPO-004, GIT-001, SHELL-005

## D-002 · 2026-12-10 · User-level tools track latest, mise.lock keeps machines in step
`config.toml` asks for `latest` by default; `mise.lock` records the resolved versions; upgrades
are plain `mise up`. A tool whose upgrade can break a tracked config (e.g. neovim) may be pinned
to an exact version, with the reason on its line; none is pinned today.
Why: this config is shared with no collaborator or CI, so most tools need no held-back version
and the lockfile alone keeps machines identical; a pin is for when an upgrade would need the
config adjusted first.
Affects: MISE-005, MISE-007

## D-003 · 2026-12-10 · What decides whether code passes belongs to the repository
Toolchains, lint and format tools, their configs and Claude Code hooks live only in each project.
Why: CI and collaborators see only what the repository holds, so a check must not depend on
anything in `~/.config`.
Affects: MISE-006, AGENT-004, TMPL-004, TMPL-005, TMPL-014

## D-004 · 2026-12-10 · No silent fallbacks
A missing project config or tool fails loudly; nothing runs with built-in defaults or from `PATH`.
Why: a check that quietly runs under other settings passes code CI would reject, so agent-made
changes could no longer be trusted.
Affects: NVIM-003, NVIM-012, TMPL-006

## D-005 · 2026-12-10 · Claude Code's user directory is ~/.config/claude
Superseded by D-092.

## D-006 · 2026-12-10 · mise is Claude Code's only updater
Claude Code's built-in updater is off (`DISABLE_AUTOUPDATER=1`).
Why: one owner per tool: `mise up` and `mise.lock` decide every user-level version.
Affects: AGENT-004

## D-007 · 2026-12-10 · Spec, decisions and README are separate
Rules go in `spec/`, reasons here, usage in the README.
Why: agents compare the spec (what should be) with the code (what is) and report drift; rules
mixed with rationale and usage cannot be checked one by one.
Affects: REPO-007

## D-008 · 2026-12-10 · rustup owns the Rust toolchain
Each project's `rust-toolchain.toml` picks the toolchain; rustup installs it. mise installs rustup
the first time it is needed and then leaves it alone: rustup updates itself.
Why: rustup reads `rust-toolchain.toml` with or without mise, so CI and collaborators get the
same toolchain from the repository alone.
Affects: MISE-006, MISE-010, TMPL-013

## D-009 · 2026-12-10 · uv is the only Python owner
uv installs the Python a project pins and manages its virtualenv and dev tools; mise provides uv
but no Python.
Why: one tool then governs a project's Python version, environment and dependencies from files
in the repository, and works without mise.
Affects: MISE-006, TMPL-012

## D-010 · 2026-12-10 · Skills live with the agent instructions
Skills sit in `~/.config/agents/skills/`, next to `AGENTS.md`; Claude Code reaches each one
through a relative symlink in `~/.claude/skills/`, other agents through one in
`~/.agents/skills/`.
Why: skills use the agent-neutral `SKILL.md` format, so they belong with the portable agent
material, not in Claude's state dir. Unlike `AGENTS.md`, a skill cannot be imported, so a
symlink is the only link; one per skill, because `~/.claude/skills/` also holds Claude's
own synced skills and those a desktop links there, and `~/.agents/skills/` skills other tools install, which must not land in
the tracked tree. `~/.agents/skills/` is the user-level folder the Agent Skills integration
guide names for sharing skills across agents, so one set of links serves every agent that
follows it.
Rejected: links in each named agent's own skills folder (one rule and test per agent, for
agents nobody here uses).
Affects: AGENT-003, AGENT-006, REPO-001

## D-011 · 2026-12-10 · The repo's own material lives in ~/.config/dotfiles
The spec, this log, the drift check and the hooks share `~/.config/dotfiles/`; `~/.github/`
keeps only the README.
Why: everything that describes or checks the repo sits in one visible folder under `~/.config`,
next to the script that reads it. The README stays in `~/.github/` because GitHub shows it as
the repository's front page from there without a README in `$HOME`.
Affects: REPO-006, REPO-007, REPO-036

## D-012 · 2026-12-10 · `check` is the gate, drift is the review
The script is `~/.config/dotfiles/check` (was `drift-check.sh`) and takes an optional spec
name; "drift" names only the `dotfiles-drift` skill. It runs the bats tests (D-072).
Why: the script is the fast gate run before every commit and the skill is the slow rule-by-rule
review; one word for both suggested they were the same. `check` matches the `scripts/check` gate
of projects made from dev-templates. A spec name re-checks one Scope after a fix without running
every test. The script stays in `~/.config/dotfiles/`, not in the skill: people and
`~/.config/AGENTS.md` run it directly.
Affects: REPO-010, REPO-014, AGENT-005

## D-013 · 2026-12-10 · Change steps live in a skill, rules in AGENTS.md
`~/.config/AGENTS.md` keeps the rules for changing the dotfiles; the `dotfiles-change` skill
holds the step-by-step procedure (checks, slow checks, staging, commit).
Why: `AGENTS.md` loads in every session in `~/.config`, while the procedure is needed only when
a change is made; a skill loads its body only when used.
Affects: AGENT-007

## D-014 · 2026-12-11 · Diagrams show only the model, as plain text in the manual
Two diagrams, layers × scopes and who owns what, sit in the manual's chapter "How it fits
together", drawn by hand as plain text. They name no tool besides mise and no file or command:
the language managers, the package manager and the setup script stand in for the tools.
Why: they show at a glance the model the spec only implies, one owner per layer and scope.
Every edit they needed while they named tools, files and commands came from a change to one of
those details, never to the model; without them they change only when the model does. Plain
text needs no renderer, diffs like the rest, and reads where the manual is read, in `:help`
and the terminal.
Rejected: D2 sources rendered to SVG (a tool in mise and CI, a render script and a stale-SVG
check, for pictures the manual cannot show); hand-written SVG (coordinates to edit, and a
second place for the overview); dropping the diagrams (the model would be visible nowhere).
Costs: no colour, and at most 78 columns.
Affects: REPO-007, REPO-015

## D-015 · 2026-12-11 · An allowlist instead of hiding untracked files
The bare repo's `core.excludesFile` is a tracked allowlist: it ignores all of `$HOME`, opens
whole folders that only the dotfiles write to and single files elsewhere, and ignores
`*.local` and `*.local.*` everywhere. `status` shows untracked files again. One machine's
stray files go in the untracked `info/exclude`.
Why: with `showUntrackedFiles=no`, a new file in a tracked folder that was never added was
invisible. Opening only folders the dotfiles own keeps what `status` shows meaningful; the
`.local` patterns match the names git, mise and Claude Code already use for machine-specific
files, so they need no ignore line of their own. The allowlist replaces git's global ignore for
this repo only; project repos keep `~/.config/git/ignore`.
Affects: REPO-002, REPO-016, REPO-017

## D-016 · 2026-12-11 · The allowlist describes what is tracked; the README only links it
Each block of the allowlist starts with a comment saying what it opens. No other document
lists the tracked folders.
Why: after D-015 the same folders were listed three times (allowlist, spec index, README
table). The allowlist is the list git enforces, so its comments are the description least
likely to go stale; a check can require a comment on every block, not that it is good.
Inline comments are not possible: in a gitignore, `#` starts a comment only at the start of a
line.
Affects: REPO-011, REPO-018

## D-017 · 2026-12-11 · Open work lives in the GitHub repository's issues
Planned changes, untested paths and ideas are issues of the dotfiles' GitHub repository, with
one label per spec Prefix, not a README section. GitHub closes an issue when a commit or merged
pull request that names it with `Closes #N` reaches `main`. An issue is open or closed, with no
status between; issues that belong together share a milestone. Only collaborators can create
issues. The issues written in Linear before the move stay there, read-only, and older commits
name them as `DEV-N`.
Why: open work is state (open, done, discussed), not what is, what should be or why, so it fits
none of spec, decisions or README, and a file-based list would need its own status format,
check and cleanup. Only the user and their agents may write it: since June 2026 a repository
setting, "Creation allowed by: Collaborators only", limits who creates issues on a public
repository; before, only interaction limits did, and they expire after at most six months.
Issues beside the code need no second service: agents reach them with `gh`, which they have
for pull requests anyway, and GitHub closes an issue on its commit with nothing to connect. The
repository holds only the dotfiles, so no label says so. An open pull request already shows
that an issue is in review, so no status is set by hand.
Rejected: Linear, used until the move (a second service, its GitHub app and webhook to set up
for the repo, a connection of its own for every agent, and statuses between open and done that
its automation set too early or an agent set by hand); a private backlog repository (issues
away from the code, and closing needs the `owner/repo#N` form); an in-repo `issues/` folder;
importing the Linear issues (their numbers would change, and old commits name the old ones).
Costs: depends on GitHub and the network. The setting limits who creates an issue, not who
comments on one. Issues and pull requests share one run of numbers, and `#N` overlaps the old
`DEV-N` numbers.
Affects: REPO-007, REPO-019, REPO-020

## D-018 · 2026-12-11 · Every change is linked to an issue
Every commit names an issue (`Closes #N` or `Part of #N`, D-017), and an agent names the
issue before it edits anything. A `commit-msg` hook in the bare repo rejects an unlinked
message.
Why: the link is a guard: an agent cannot start work nobody asked for without it showing up
as a new issue the user must agree to. A git hook applies to people and every agent alike;
global Claude Code hooks are ruled out (AGENT-004). The trace from a change to its reason and
discussion comes with the link but is not what must hold, so the user keeps a deliberate
escape for a manual fix: `DOTFILES_NO_ISSUE=1` makes the hook accept the message and skips
nothing else, so the `pre-commit` secret scan (REPO-037) still runs. Claude Code's settings
deny the variable to agents (AGENT-017), so the guard is enforced, not only written down.
Rejected: enforcing only agent commits by their `Co-Authored-By` trailer (agents differ in
trailers, some add none); a `check` over the history (finds an unlinked commit only after it
exists, and would flag the user's deliberate bypasses); `--no-verify` as the escape (it skips
every hook, gitleaks included, and a secret in a commit has leaked once pushed); an optional
issue line on direct commits (D-085: the guard would rest on the session alone).
Costs: an agent's one-line fix still needs an issue, the Housekeeping issue for a small one
(D-068); the history can hold unlinked manual
commits; the deny rule also refuses an agent's harmless command that only mentions the
variable.
Affects: REPO-020, REPO-021, AGENT-007, AGENT-008, AGENT-017

## D-019 · 2026-12-11 · Proposing an issue is a skill
The steps for finding or proposing an issue live in one skill, `dotfiles-issue`.
`~/.config/AGENTS.md` keeps the rules; `dotfiles-change`, `dotfiles-drift` and findings made
while working use the skill. The Claude allowlist and AGENT-003 open skill symlinks by the
pattern `skills/dotfiles-*` instead of naming each one.
Why: the steps were written out in both `~/.config/AGENTS.md` and `dotfiles-change`, and are
needed from three places. A skill gives them one source and a checklist an agent
follows. Naming every symlink made each new skill touch the
allowlist, AGENT-003 and its check; the pattern keeps the allowlist strict (only
`dotfiles-*`) without that.
Rejected: having `dotfiles-change` point to `~/.config/AGENTS.md` (removes the copy, but drift
and ad-hoc findings still have no procedure).
Costs: one more skill description loaded in every session; a stray `skills/dotfiles-*` entry
would be tracked without a spec change.
Affects: AGENT-003, AGENT-009

## D-020 · 2026-12-11 · Worktrees and pull requests for what needs them
A change on the pull request route (D-085) is built on its issue's own branch in a git
worktree outside `$HOME` and squash-merged into `main` through a GitHub pull request; `$HOME`
keeps `main` checked out, so a merge and pull is the deploy. A change that might not work the
same on every supported system, such as one to the install script or one that needs a clean
machine to test, has the label `ci` and always takes that route, so CI checks it before it
reaches `main`. What is only read from `$HOME`, or has no file to branch, is always committed
directly.
Why: the bare repo's only working tree is the live `$HOME`, so there is one shared index and
every edit goes live at once; parallel work needs separate checkouts. Some paths are only
read from `$HOME`, so a branch's copy never takes effect: the bare repo's `core.hooksPath`
and `core.excludesFile` name the live hooks and allowlist; `CLAUDE.md` imports the agent
instructions by an absolute path and agents run the live skills and settings; mise has one
shared install directory (`~/.local/share/mise`), so an upgrade changes every worktree's
tools. Settings in an external service (GitHub) have no files to branch. The install
script is an ordinary tracked file that nothing reads from `$HOME`, and every pull request runs
it on clean systems (D-088), so committing it straight to `main` would skip its only test.
Which changes need that is a judgement, so `ci` is set on the issue, not derived from paths.
Squash: every commit on `main` is a pull request head that passed `check`, and `main` reads as
one commit per issue.
Rejected: rebase-merge (keeps hook-checked messages, but commits between pull request heads
never ran `check`); merge commits (history no longer linear); committing clean-machine changes
straight to `main` (nothing tests them there).
Costs: GitHub writes the squash commit, so the `commit-msg` hook never sees its message; the
pull request title and description must carry it. A clean-machine change goes live only after
the CI jobs pass and the user merges it; a system outside the job matrix stays untested.
Affects: REPO-022, REPO-023, REPO-024, REPO-046, AGENT-005, AGENT-011

## D-021 · 2026-12-11 · `check` checks the checkout it lies in; live-only tests skip
`check` takes its root from its own location: `<root>/.config/dotfiles/check` checks `<root>`.
In `$HOME` it uses the bare repo; in a worktree or a clone it uses that checkout's own git dir.
A test that can only see the live system calls `require_live` and, outside `$HOME`, skips with
the reason `live`. A skip does not change `check`'s exit code; CI, which runs `check` in the `$HOME` it has just
installed (D-088), fails on any.
Why: worktrees (D-020) and clones need `check` to test a branch's files, with the
branch's own `check` and spec. Taking the root from the script's location gives that without
an option, and running the live `check` stays exactly as before. Some checks read state no
checkout holds (a clean login shell, global git config, the bare repo's config, `$HOME`
itself), so they can't speak for a branch; a named skip keeps them visible in bats' output.
A CI job is where a live skip would mean something broke (`check` not running as
`$HOME`), so only it fails on one.
Rejected: the root from the current directory (the live `check` would test a branch with a
script that may differ from the branch's own); a variable each live test reads itself
(boilerplate in every test); a separate exit code for unrun live tests (every caller had to
accept it, and bats' own exit code no longer passed through); failing the CI job on any
skip (a clean container can lack `/etc/inputrc` or a terminfo entry, which other tests skip on).
Costs: a live test only runs after the merge reaches `$HOME`.
Affects: REPO-010, REPO-035, REPO-043

## D-022 · 2026-12-11 · Branches renumber clashing IDs before the merge
A branch numbers its new rules and decisions from its base, as if it were alone. Before the
pull request merges, the branch is rebased on `main`; where `main` has taken one of its IDs
meanwhile, the branch renumbers its own. An ID becomes permanent once it is on `main`.
`check` also requires decision IDs to be unique, so a clash in `decisions.md` fails like one in
the spec.
Why: pull requests are squash-merged (D-020), so the branch's own commit messages, which may
name the old ID, never reach `main`; only the pull request title must be fixed. `check`
already fails on duplicate rule IDs, so a clash cannot slip through a rebase unnoticed. The
rebase and `check` before the merge are needed anyway, for `mise.lock`.
Rejected: reserving IDs in the issue when it is planned (a lookup across open issues,
and plans change); placeholders such as `SHELL-NEW` replaced at merge time (`check` would have
to accept them on branches and reject them on `main`, and links to a placeholder decision
are ambiguous).
Costs: an ID named in an issue comment or a pull request discussion before the merge may go
stale.
Affects: REPO-009, REPO-025

## D-023 · 2026-12-11 · Agents leave closing to commits and the user; every issue ends with an outcome comment
An agent never closes or reopens an issue. GitHub closes it when its closing commit or merged
pull request reaches `main` (D-017); the user closes one that is dropped, as not planned.
Claude Code's settings deny `gh issue close` to agents (AGENT-017). When the work is finished,
the agent writes a top-level `## Outcome` comment on the issue in a fixed shape.
`dotfiles-drift` reports an issue closed as completed without that comment, and one without a
`Closes #N` commit on `origin/main`.
Why: an issue closed by hand can be closed before its work is pushed, or at all; tying the
close to the commit on `origin/main` makes the state follow the code. Later issues build on
the results of earlier ones (DEV-20 reads its blockers' closing comments), so the result
must be written down where the issue is; a fixed first line lets drift find it. Every issue
gets one, not only blockers, because what blocks what changes after an issue closes, and a
rule without exceptions is simple to check. Agents use the user's `gh` login, so GitHub shows
every comment and close by an agent as the user's and drift cannot see who closed an issue; a
closed issue without its commit on `origin/main` is the observable sign of closing too early.
The deny rule enforces the prohibition instead of only writing it down (D-082).
Rejected: letting agents close issues after the commit (the state then depends on the agent
remembering to push); outcome comments only on issues that block others.
Costs: an issue with no commit (settings in an external service) needs `No commit` in its outcome
comment, or drift reports it, and only the user can close it. A closing commit pushed to `main`
closes its issue at once, also on the direct route. The deny rule stops `gh issue close`, not a
close through `gh api`.
Affects: AGENT-005, AGENT-007, AGENT-010, AGENT-011, AGENT-017

## D-024 · 2026-12-11 · Try a branch from its worktree
`<root>/.config/dotfiles/try <tool>` starts nvim, tmux, herdr or bash with the configs of the
checkout it lies in. It takes the root from its own location, like `check` (D-021), so a
branch's change to `try` is tried with the branch's own copy; in `$HOME` there is nothing to
try, and it refuses. nvim gets `XDG_CONFIG_HOME=<root>/.config` and its own data, state and
cache folders in the checkout; tmux and herdr each get their own server (`tmux -L`,
`herdr --session`); bash gets `HOME=<root>`. Every tool keeps the live mise
(`MISE_DATA_DIR`, `MISE_CONFIG_DIR`, `MISE_CACHE_DIR`, `MISE_STATE_DIR`).
Why: a branch's configs otherwise take effect only after the merge and pull. nvim's own
plugin folder makes it run the branch's `nvim-pack-lock.json` and keeps a lock change from
updating the live plugins. Own servers keep a tried tmux or herdr config away from the running
sessions. The bash files name their paths as `${HOME}/.config/...`, so only a different
`HOME` makes them read the branch's files. mise has one shared install folder (D-020), and
under another `HOME` or `XDG_DATA_HOME` it finds no tools. Claude Code reads its credentials
and state from untracked files in `CLAUDE_CONFIG_DIR`, so a checkout can't run it; it stays
`live` (REPO-022).
Rejected: sharing nvim's plugin folder with the live one (a branch would run the live plugins
or change them); `bash --rcfile` with the live `HOME` (the files would still source the live
snippets).
Costs: the first nvim start in a checkout downloads every plugin and parser. A `try bash`
shell lacks what lives in untracked files under `HOME`: the `dotfiles` alias's bare repo,
`~/.ssh`, the git identity in `config.local`, `~/.bashrc.local`; its history goes to
`<root>/.bash_history`. A herdr session stays under `~/.config/herdr/sessions/` until it is
deleted.
Affects: REPO-014, REPO-026

## D-025 · 2026-12-11 · Linear's GitHub integration moves issues; In Review stays manual
Withdrawn.

## D-026 · 2026-12-11 · A script starts and finishes worktree issues in herdr
`.config/dotfiles/worktree start` checks out an issue's branch `issue-N` at `~/wt/issue-N`,
opens a herdr workspace for it and starts Claude Code there with the issue as its task and
`TMPDIR` set to `/tmp/wt/issue-N`; `worktree finish` removes all of it after the pull request
merges. The `dotfiles-worktree` skill reads the issue, refuses the Housekeeping issue, and runs
the script. herdr groups the issue workspaces under a parent workspace on `~/.dotfiles`. Claude
starts in the machine's default permission mode, and nothing limits how many issues run at once.
`start --no-agent` leaves herdr and Claude Code out, for an issue worked without them.
GitHub deletes a pull request's branch on merge.
Why: the git and herdr steps are the same every time, so a script does them and can be checked;
only reading the issue and what blocks it needs an agent. The branch, the folder and the herdr
agent share one name made from the issue's number, so the script takes the number alone, and the
folders are short and flat. A worktree holds unpushed work for days and its path
keys the herdr workspace and Claude Code's project history, so it lives at a fixed place under
`$HOME`, which the allowlist ignores, not in `/tmp`, which may be cleared. Its temp folder holds
only what can be lost, so it lives in `/tmp` under the same name; sessions sharing `/tmp` itself
deleted each other's files (`rm -rf /tmp/bats-run-*` from one session broke the checks of
another). herdr's server runs git itself in a workspace's folder and ignores `GIT_DIR`, so it
finds the bare repo only from a workspace on `~/.dotfiles`, and opens worktrees only from there.
The worktree's `.config/mise/config.toml` looks like a project config to mise; ignoring it keeps
the live mise, as `try` does (D-024). Squash-merged branches never look merged to git, so
`finish` asks GitHub and deletes the branch with `-D`; GitHub's own deletion leaves only the
local branch to remove.
Rejected: `herdr worktree create` with `GIT_DIR` (herdr ignores it); a branch named
after the issue's title (a long name for what the number already says); the temp folder
inside the worktree (temporary files inside a git work tree); setting `CLAUDE_CODE_TMPDIR` too
(Claude Code's own scratch folders are per session already, and its socket path must stay
short); a skill with the commands inline (nothing to check); an enforced limit on parallel
issues (no need yet); leaving herdr out by itself when no session answers (it would hide a
stopped herdr from an owner who expects an agent).
Costs: the first Claude start in a worktree of `~/.dotfiles` asks whether to trust the repo's
worktrees, and the user answers that once by hand. `start` without `--no-agent` needs a running
herdr session.
Affects: REPO-014, REPO-023, REPO-024, REPO-028, AGENT-012

## D-027 · 2026-12-11 · A request to commit covers the push: a pull request, or `main`
On the pull request route, the user's request to commit covers the whole way to a pull request:
commit on the issue's branch, rebase on `origin/main`, `check`, push the branch, open the pull
request. The user reviews and merges it; agents never merge and never push to `main` from a
worktree. After the merge, `$HOME` pulls `main` fast-forward only and runs `check`, then
`worktree finish` removes the worktree. On the direct route the request covers the commit on
`main` in `$HOME` and its push; the agent asks once for both.
Why: nothing reaches `$HOME` before the user merges, so the pull request is the review point,
and asking a second time before the push adds a stop without adding a check. Rebasing on
`origin/main`, not the local `main`, tests the branch against what the merge will meet.
Fast-forward only keeps `$HOME`'s `main` identical to GitHub's and fails loudly when `$HOME`
holds unpushed commits. A direct commit passed `check` before it was made, and its issue
closes only once it is pushed (D-023), so a second question before that push adds a stop
without a check too.
Rejected: asking again before the push and the pull request; holding direct commits while an
open pull request touches the same Scope (the rebase and `check` before the merge catch
overlaps, REPO-025).
Costs: a branch pushed to the public repo is visible before review. A direct commit is public
as soon as it is made, with no moment to amend it first. A `$HOME` with unpushed direct
commits, such as the user's own, must push them before it can pull a merge.
Affects: AGENT-013

## D-028 · 2026-12-11 · Two narrow exceptions to no silent fallbacks
Tools that a project pins only in its CI config (cargo-nextest, cargo-deny, shellcheck, shfmt)
may run from `PATH`; the scripts check that they exist, not their version. A Stop hook that
finds jq missing exits 1, not 2.
Why: these tools have no lockfile in the project (TMPL-014), so nothing local could say which
version to require; CI runs the pinned version and is the gate, and collaborators install
them any way. A Stop hook needs jq to read `stop_hook_active`, the guard that stops it from
blocking again; without jq, exit 2 could block Claude in a loop. Exit 1 shows the error to the
user without blocking.
Rejected: comparing each tool's version with the CI pin (new code in every script, and it fails
for collaborators with another version); reading the guard with grep (the retry path still
needs jq for its JSON).
Costs: a local run may use another version of those four tools than CI, so CI can fail where
`scripts/check` passed. A Stop hook without jq checks nothing until jq is installed.
Affects: TMPL-006, TMPL-007

## D-029 · 2026-12-11 · One check job for every workflow template
The `check` job is the same in the Python, Rust and TypeScript workflow templates, and each
action is pinned to one commit in all of them.
Why: `scripts/check` checks every language in a repo, so each workflow sets up every toolchain
whose marker file exists; with one job, any one workflow passes in a mixed repo, which may
delete the others. One commit per action keeps a pin update to a single change.
Affects: TMPL-016, TMPL-017

## D-030 · 2026-12-12 · CI runs check on every pull request; live-only tests skip but are named
Superseded by D-088.

## D-031 · 2026-12-12 · A ruleset blocks merging a stale or red pull request; admins bypass it
Withdrawn.

## D-032 · 2026-12-12 · A folder with its own allowlist may be opened whole
The allowlist may open a whole folder that another tool also writes to, if the folder tracks
its own `.gitignore` and that file is an allowlist (`*`, then `!` entries). Every tracked
`.gitignore` inside an opened folder is such an allowlist.
Why: `~/.config/claude/` holds Claude Code's config next to its state and credentials. Its
own allowlist keeps the state out and lists the tracked files next to them, where AGENT-003
checks them. Requiring every nested `.gitignore` to start with `*` makes that safe by
construction: a nested ignore file can only narrow what the folder opens.
Rejected: opening the Claude config files one by one in the main allowlist (moves the list
away from the folder and duplicates AGENT-003's list in two allowlists).
Costs: a folder opened this way is safe only through its nested `.gitignore`; deleting that
file opens all of the folder's state to `status`.
Affects: REPO-016, AGENT-003

## D-033 · 2026-12-12 · Neovim runs stylua from mise
Neovim formats Lua with the stylua that mise installs, not with a copy in the project; it still
formats only under a project `stylua.toml`.
Why: Lua projects have no lockfile or standard place for their own tools, so nothing in the
project could say which stylua to run; the Lua these dotfiles format is Neovim's own config, and
`mise.lock` pins the stylua that NVIM-006's check runs.
Rejected: a project-local stylua (each Lua project would have to vendor a binary).
Costs: a Lua project outside the dotfiles is formatted with mise's stylua, which may differ from
the version its CI runs.
Affects: NVIM-003

## D-034 · 2026-12-12 · The colour column shows the project's line limit
Neovim reads each line limit from the open project's formatter config, not from copies of the
dev-templates' values.
Why: the column marks where the formatter that runs on save will wrap, and that formatter reads
the project's config; copies drift from it. A config without a limit falls back to the
formatter's built-in default, so the warning points at a config that is incomplete.
Affects: NVIM-009

## D-035 · 2026-12-12 · The NVIM-007 check installs the plugins, tagged network and slow
NVIM-007's check runs in every checkout and in CI, not only live. It starts nvim headless once
to install the plugins and parsers from the lockfile, ignoring the output, then checks that a
second headless start prints nothing. In `$HOME` it runs `nvim`, elsewhere `try nvim`, whose
plugins live in the checkout. A headless start waits for the tree-sitter parser installs.
Every test that starts the checkout's Neovim (NVIM-007, NVIM-013, NVIM-014) carries the tags
`network` and `slow`, so a plain `check` leaves it out everywhere, `$HOME` included;
`check --network --slow editor` runs them. CI runs them with every other test (D-088).
Why: a live-only check lets a pull request that breaks the nvim config pass CI. The check
installs the plugins itself so a fresh worktree or CI runner needs no setup step. Without the
wait, `+qa` ends the async parser downloads, and every later start begins them again and prints.
The tags: the first start in a checkout downloads and builds every plugin and parser, so an
untagged test made the first plain `check` of every new worktree need the network and take
minutes, against REPO-042. One rule for every checkout, rather than tags that only fit a
checkout without plugins.
Rejected: expecting the plugins installed (a fresh worktree fails until `try nvim` ran once, and
CI needs its own install step); waiting for the parsers in the check line only (it would copy
the language list from `pack.lua`); naming the tests an exception to REPO-042 (the first
`check` of a worktree would still need the network, only announced).
Costs: a plain `check` in `$HOME`, where the plugins are installed and the tests are fast and
offline, leaves them out too; a change to `nvim/` asks for `check --network --slow editor`. The
first such run in a fresh worktree or CI downloads the plugins and parsers and builds them
(network, make, a C compiler); a headless start on a new machine blocks until the parsers are
built.
Affects: NVIM-002, NVIM-007, NVIM-013, NVIM-014, REPO-029
## D-036 · 2026-12-12 · jactionlint replaces actionlint
mise installs `jactionlint`, the maintained fork of actionlint, and TMPL-010 and REPO-029 lint
workflows with it; its profile is D-039's.
Why: mise marks `actionlint` deprecated, and jactionlint checks everything actionlint did,
shellcheck on `run:` scripts included, plus security, policy and online rules.
Affects: TMPL-010, REPO-029

## D-037 · 2026-12-12 · Every linter runs at its strictest; exceptions are explicit
Every linter and type checker, in the templates and in the dotfiles' own checks, runs with every
stable rule, group and strictness option on, and warnings fail. What stays off is named in the
tool's config with its reason (for an option left off in a test, in that rule's decision).
Groups whose rules contradict each other are never enabled whole; their rules are picked. Unstable
groups (`nursery`, ruff preview) may stay off. Formatters have no strictness level: they run in
check mode. The agent principles state the same.
Why: a milder profile chosen per tool lets rules lapse unnoticed (jactionlint first ran at
`correctness` without breaking any rule), and an agent cannot tell a deliberate gap from a
forgotten one. With
everything on, each gap is written down where the tool reads it. Unstable groups change between
releases and report false positives, so requiring them would turn tool upgrades into lint work.
Rejected: "strictest practical", decided per tool (that is how a milder profile slipped in);
requiring unstable groups too.
Costs: more findings to fix and exceptions to maintain; on adoption, shellcheck's optional checks
alone report about 230 findings in the dotfiles and templates.
Affects: TMPL-018, REPO-031, TMPL-010, REPO-029

## D-038 · 2026-12-12 · shellcheck's config is a file in the repo, passed with `--rcfile`
shellcheck's optional checks are turned on by `enable=all` in a config file, with each check
turned off named below it and its reason. The dotfiles' file is `.config/dotfiles/.shellcheckrc`;
the bats tests pass it with `--rcfile`. The templates' file is `common/shellcheckrc`:
`setup-project.sh` copies it to the project as `.shellcheckrc`, and `scripts/check` passes it
with `--rcfile`. `dev-templates/.shellcheckrc` links to it, so the templates check themselves
with the file their projects get.
Why: with `--rcfile`, a missing file is an error; without it, shellcheck falls back to
`~/.shellcheckrc` or its defaults without a word. A `~/.shellcheckrc`, or a `.shellcheckrc` at
the repo's root (`$HOME`), would be found for every script under `$HOME` that has no config of
its own, so a project would be checked differently here than in CI (D-003).
Rejected: `-o all` in each command (the exceptions would be repeated in every command, their
reasons in a decision instead of next to them); `~/.shellcheckrc`.
Affects: REPO-031, SHELL-010, REPO-014, TMPL-011, TMPL-018

## D-039 · 2026-12-12 · Workflows pass jactionlint's `pedantic` profile with `--strict-exit`
TMPL-010 and REPO-029 run `jactionlint --profile pedantic --strict-exit`, as D-037 requires.
The workflows meet it this way:
- `defaults.run.shell: bash` in every workflow: GitHub then runs `bash -eo pipefail`, so a
  failing command before a pipe fails the step (`cargo metadata | jq` in the Rust template hid
  one).
- Every `if:` is wrapped in `${{ }}`. Every job has a `name:`, which is the status
  check that rulesets require, so changing it would break them: in the templates it is the
  job's ID, in `ci.yml` `ci (<system>)`, one per system of the matrix (REPO-035).
- Jobs run on `ubuntu-26.04`, the image `ubuntu-latest` already pointed to. jactionlint's
  `deprecated-runner-label` reports the label once GitHub announces its retirement, so a
  `mise up` that brings a newer jactionlint makes `check` fail before the image goes away.
- `timeout-minutes`: 10 for the dotfiles' `check` (it takes under a minute), 30 for the
  templates' `check` and `msrv`, 10 for `advisories`. GitHub's default of 360 minutes lets a
  hung job burn six hours; these values are many times a normal run, so they stop only hung
  jobs. A project whose check grows raises its own copy.
Off, with reasons: the four `opt-in` rules (`forbidden-uses`, `required-actions`,
`unreachable-required-check`, `timeout-too-long`) check against lists or limits a config file
sets; they have nothing to check without one, and a `timeout-too-long` limit would repeat the
timeouts above. The `online` rules run in CI only (D-040).
Why: `--strict-exit` is what makes warn- and info-level findings fail; without it `pedantic`
would only print them.
Rejected: ignore comments for the findings (each is fixed instead); pinning `ubuntu-24.04`
(the issue's suggestion: it would move CI to an older image than it ran on).
Costs: the runner image is upgraded by hand; every project copies the timeouts.
Affects: TMPL-010, REPO-029

## D-040 · 2026-12-12 · jactionlint's online rules run in CI only
One job of the dotfiles' `ci.yml` and the workflow templates' `check` job run jactionlint's
online rules (`--select` of the eight rules of the `online` profile that need no config) with
`--online=strict`, `--strict-exit` and the job's `GITHUB_TOKEN`, as a step of that job
(after `check` in the dotfiles, before `scripts/check` in the templates, D-042). The bats
tests pass `--no-online`.
Why: the online rules catch what no local lint can see (published advisories, commits that live
only in a fork, version comments that don't match the commit, archived or renamed repositories),
but they need the GitHub API and a token, and the dotfiles use SSH locally and keep no GitHub
token there. `--no-online` is needed because jactionlint goes online whenever
`JACTIONLINT_ONLINE` is set, and then takes `gh`'s token. `strict` makes a skipped lookup fail
instead of passing silently. The step is in a job that runs `check`, not a job of its own, so a
required status check covers it and TMPL-016 keeps it the same in every template.
`--select` leaves the offline rules to `check` and to projects' `scripts/check` (D-042);
`--profile pedantic` turns on `unpinnable-action`'s pedantic checks
(TMPL-018, REPO-031). The templates use the `jdx/jactionlint` action, which downloads the version
it is given, because projects don't use mise (TMPL-015).
Rejected: online rules in `check` with a token from `gh` (every machine would need a GitHub
token, and a check would depend on the network and the rate limit); a separate job (not covered
by the required status check).
Costs: a finding can appear without a change in the repository (a new advisory, an archived
repository), and fails the next run; a GitHub API outage or rate limit fails the job.
Affects: REPO-029, REPO-032, TMPL-010, TMPL-019

## D-041 · 2026-12-12 · No Actions lock file
The dotfiles and the workflow templates have no Actions lock file
(`.github/workflows/actions.lock`), and the online step does not select `actions-lock-drift`.
Why: the lock file is GitHub's alternative to a commit SHA in `uses:`. It keeps a tag in the
workflow and holds the commit beside it. Every action here is already pinned by its full commit
SHA with a version comment (TMPL-017), and the YAML line is that lock. The online rules
selected by D-040 already check that pin against GitHub: `impostor-commit` (the commit left the
history), `ref-version-mismatch` (the tag no longer names the commit), `repojacking` and
`archived-uses` (the repository changed owner, was renamed or taken over). A repository deleted
and created again under its name, which only the lock file's `repo_id` catches, can serve a
pinned commit only with the same content. The lock file also pins the actions that composite
actions use. Of the actions used here, only `jdx/jactionlint` and `taiki-e/install-action` are
composite: the first pins its one action by SHA, the second uses none.
Rejected: the lock file with `actions-lock-drift`. Its format is a GitHub technical preview,
pre-1.0, that may change without notice, and jactionlint reads only versions `v0.0.2` and
`v0.0.3`. Only the `gh actions-lock` extension writes it (jactionlint only prunes entries,
`jactionlint update` leaves it alone), so it would need a `gh` extension outside mise, and every
action bump would need two tools. It lies at the repository's root and lists that repository's
workflow paths, so the workflow templates cannot be locked where they are, and every project would
need `gh actions-lock` without mise (TMPL-015).
Revisit when the format reaches 1.x, or when an action used here runs another action by tag.
Affects: REPO-029, TMPL-019

## D-042 · 2026-12-12 · Projects lint their workflows offline in `scripts/check`
A project's `scripts/check` runs `jactionlint --no-online --profile pedantic --strict-exit` on
the repository, after the shell gates. In CI, the `jdx/jactionlint` action of the `check` job
runs before `scripts/check`: it downloads the jactionlint `version` it is given and runs the
online rules (D-040), a step puts the directory of its `executable` output on `GITHUB_PATH`,
and `scripts/check` runs with `if: ${{ !cancelled() && steps.jactionlint.outputs.executable != '' }}`.
Elsewhere jactionlint comes from `PATH` (mise on this machine), like shellcheck and shfmt.
Why: a workflow is code that the project's own check lints, for people and agents alike, not
only the online rules in CI. The action's `version` is the one pin in the project (TMPL-014: the
committed CI config), already compared with `mise.lock` by `check-pins.sh`, so no second pin is
added. The `if:` lets `scripts/check` run after a finding of the online rules, so both are
reported in one run, but not when an earlier step failed (the action is then skipped and its
output empty).
Rejected: a separate download step with its own version and checksum (a second pin to keep in
step); jactionlint as a dev dependency (only Python has one, from PyPI; Rust and TypeScript
projects would still need the CI pin); offline rules in the action's step (`scripts/check` would
not lint workflows, against TMPL-008).
Costs: the online rules run before `scripts/check`, so a GitHub API outage fails the job
first (the check still runs). If the action's output were empty after a failed lint,
`scripts/check` would be skipped; the job still fails.
Affects: TMPL-006, TMPL-019, TMPL-020

## D-043 · 2026-12-12 · mise installs only releases at least 7 days old
`config.toml` sets `minimum_release_age = "7d"` and `self_update.minimum_release_age = "7d"`:
`mise up`, `mise install` and `mise lock` pick for `latest` and `lts` only releases at least
7 days old, and mise updates itself only to such a release. The exception is an exact version
with `# pin: <reason>` naming why it can't wait (e.g. a security fix); mise never filters
exact versions. The pin goes back to `latest` once that release is 7 days old.
Why: the same 7 days as jactionlint's `action-release-cooldown` for actions. A compromised or
broken release is usually found and pulled within days, and once in `mise.lock` it reaches every
machine. With one number for both, the jactionlint that `mise.lock` holds, and so the templates' `jdx/jactionlint`
`version` (TMPL-019, `check-pins.sh`), is always old enough for CI's cooldown.
`minimum_release_age` is mise's setting for this; `install_before` is its deprecated alias.
Every tool's backend here gives release dates (checked with `mise ls-remote --json`), so none
is exempted silently.
Rejected: `minimum_release_age_excludes` for the exception (it exempts a tool for good and
leaves no reason on the tool's line); no cooldown for mise itself (it installs every other
tool).
Costs: every upgrade arrives a week late, a fix too unless it is pinned. `mise lock` keeps
existing entries, so turning the cooldown on downgrades nothing already locked.
Affects: MISE-005, MISE-014

## D-044 · 2026-12-12 · Dotfiles issues mark which block which
One issue blocks another when the other needs its result, or when both change the
same spec rule or the same part of a file, so working them in parallel would conflict. Sharing
a spec file is not enough. `dotfiles-issue` proposes such links along with a new issue, against
the open issues, and creates them as GitHub's blocked-by links only after the user agrees.
`dotfiles-worktree` refuses to start an issue while one that blocks it is open.
Why: worktree issues run in parallel; two that touch the same rule conflict at the rebase, and
one that needs another's result starts on the wrong base. DEV-50 had to be marked blocked by
DEV-49 by hand. GitHub's own link is what people already see, so no second record is kept.
Rejected: blocking on a shared spec file (most issues share `agents.md` or `repo.md`, which
would serialize nearly everything); a check in the `worktree` script (it reads no issues).
Costs: the links are only as good as the proposal; issues created before this rule, or edited
later, may lack them. Direct changes are worked one at a time in `$HOME` and are not refused.
Affects: AGENT-009, AGENT-012

## D-045 · 2026-12-12 · Drift reports missing blocking links and offers the link itself
`dotfiles-drift` reads every open issue and reports as Missing each pair that should
block each other by D-044 but has no link either way. For such a row it offers the link, not
an issue, and after the report adds each link the user agrees to.
Why: links go missing for issues created before D-044, edited later, or created by hand, and
`dotfiles-issue` only checks at creation. A link is a setting in GitHub, not a dotfiles change:
an issue to add it would be one more issue to close for a one-field edit. The criterion stays
in `dotfiles-issue` step 1.4, so both skills apply the same one.
Rejected: an issue per missing link (overhead with no change to the dotfiles); adding
links without asking (the criterion is a judgment, and a wrong link refuses a worktree start).
Costs: the report reads every open issue's body, one call each; the judgment of which issues
conflict is the agent's and can miss a pair or propose a wrong one.
Affects: AGENT-005

## D-046 · 2026-12-12 · The NVIM-007 check fails when the install changes the lockfile
The NVIM-007 check copies `nvim-pack-lock.json` before its two headless starts and fails when
the file differs afterwards, printing the diff.
Why: when a plugin's download from the lockfile fails, Neovim 0.13's `vim.pack` drops it from
the lockfile, installs it at the newest commit of its `version` and writes that commit back;
the headless starts print nothing, so the check passed while the plugins moved.
Rejected: `git diff --quiet` on the lockfile (an uncommitted lockfile change from a plugin
update would fail the check); changing `pack.lua` to refuse installs without a lockfile entry
(more config for a failure the check already shows).
Costs: an intended `vim.pack.update()` run inside the check's starts would also fail it; such
updates happen interactively, not in a headless `+qa`.
Affects: NVIM-007

## D-047 · 2026-12-12 · Plugins are updated in a worktree, one issue per update
Plugin updates run `:packupdate` in `.config/dotfiles/try nvim` in the worktree of an
issue of their own, reviewed in the confirmation buffer and confirmed with `:write`. The commit
changes the lockfile and only such config under `.config/nvim/` as the new versions require.
After the merge, the live Neovim takes the new revisions with `:packupdate ++lockfile`: a start
installs only missing plugins from the lockfile and leaves installed ones where they are.
Why: an update moves code that runs in the editor; in a worktree it is tried, checked by
NVIM-007 in CI and reviewed as a pull request before `$HOME` sees it, and reverting it reverts
one squash commit. An issue of its own keeps the update's diff free of unrelated changes, so
a broken plugin is traced to one commit. The check tells an update from a plugin change by the
lockfile diff: an update moves only `rev` fields, a plugin change also touches `src` or
`version` and may need spec or README changes.
Rejected: updating live in `$HOME` and committing to `main` (untested code in the working
editor, no CI before it lands); `:packupdate!` (skips the review of what changed).
Costs: the review and the `try` worktree are not checked mechanically; the check reads history,
so in the shallow CI clone it sees only the merge commit and enforces nothing; one issue and
pull request per update.
Affects: NVIM-011

## D-048 · 2026-12-12 · Actions are pinned only to releases at least 7 days old
The dotfiles' CI and the workflow templates' `check` job add `action-release-cooldown` and
`unused-ignore` to the `--select` of their online jactionlint run. One config file,
`dev-templates/common/jactionlint.yaml`, sets the cooldown to 7 days for the rule and for
`jactionlint update` (`update.cooldown-days`, `update.freeze`). Projects get a copy as
`.github/jactionlint.yaml`; the dotfiles' `.github/jactionlint.yaml` links to it, so both use
the same policy. Actions are updated with `jactionlint update --apply`, which picks only releases
past the cooldown. The exception is a `# jactionlint ignore=action-release-cooldown` comment on
the one `uses:` line, with the reason in the comment line above.
Why: a compromised action release is usually found and pulled within days, and a SHA pin
does not help when the pinned commit is the compromised one. 7 days is jactionlint's default
and long enough for that. The config file states the number instead of relying on the default
that `--select` alone falls back to, and `update` reads the same number, so updating cannot pick
a release that CI then fails. `unused-ignore` in the online run reports an exception once its
release has aged; offline runs leave it alone, because the rule did not run there.
Rejected: `--select` with the built-in default (the number would be implicit, and `update`
would need `--min-age` on every call); no exceptions (a security fix would wait a week).
Costs: an action update reaches CI a week later; a project created from the templates must keep
`.github/jactionlint.yaml`, or the rule falls back to jactionlint's default. The
`jdx/jactionlint` action's `version` follows `mise.lock` (TMPL-019), which holds only releases
at least 7 days old (D-043), so it passes this cooldown too.
Affects: REPO-029, REPO-033, TMPL-019, TMPL-022

## D-049 · 2026-12-12 · The install script runs mise doctor with mise and its shims on PATH
The install script puts mise's own directory and its shims directory
(`$MISE_DATA_DIR`, else `$XDG_DATA_HOME/mise`, else `~/.local/share/mise`, plus `/shims`) at
the front of `PATH` for its own process before it runs `mise doctor`. Every problem doctor then
reports fails the install.
Why: on a first install the script runs in a shell from before mise existed, and doctor
reports two problems that are always true there. mise is not activated, which the shims
directory on `PATH` satisfies; doctor suggests the shims itself for non-interactive setups. And
doctor runs `mise settings` as a subprocess found on `PATH`; with `~/.local/bin` not on it yet,
the spawn fails and doctor reports "failed to load settings: No such file or directory". Both
were found with `MISE_DEBUG=1` and a `HOME` holding only `.config/mise`; neither depends on
other parts of the dotfiles. With both directories on `PATH`, doctor checks what a new shell
after activation will see.
Rejected: filtering doctor's problems (e.g. from `mise doctor --json`; its `errors` leave out
the settings failure anyway): a pattern list could hide a real problem and breaks when mise
rewords one; ignoring doctor's exit status (REPO-034 would check nothing).
Costs: doctor no longer catches a `~/.bashrc` that fails to activate mise; MISE-012's live
check does, in an activated shell.
Affects: REPO-034

## D-050 · 2026-12-12 · One install script sets up a machine
`.config/dotfiles/install`, run with `curl … | sh`, does every step a new machine needs:
packages, bare clone, the repo's config, checkout, mise and its tools. There is no separate
bootstrap script and no step-by-step list to follow by hand. The package list lives only in
the script. Paths the checkout would
replace, and `~/.gitconfig`, move into a new timestamped folder under `~/.dotfiles-backup/`.
The paths come from `git ls-tree` of the ref to check out, not from `checkout`'s error
message. An existing `~/.dotfiles` that is a bare clone of the same repo is reused; one that is
not stops the script. `DOTFILES_REPO` and `DOTFILES_REF` let CI install a branch or a fork.
Why: steps run by hand were slow and easy to get wrong, and its package list could drift
from what the tools need. One script can be tested end to end in a clean container (DEV-54).
Two scripts would split one sequence that only makes sense in order, and the install has to
run before anything but `sh`, `curl` and `sudo` exists anyway; `.config/dotfiles/` holds it
because most of the work is the repo's own setup, and `.config/dotfiles/**` already holds
the repo's tooling. A new timestamped folder per run never overwrites an earlier backup.
`checkout`'s message is translated with the locale and may change wording; `ls-tree` is
neither. POSIX sh keeps BSD and macOS open, which ship no bash.
Rejected: a separate mise bootstrap script that the install calls (two entry points for
one setup); deleting blocking files (Omarchy's `.bash_profile` or a mise config may hold
something worth keeping); prompting before moving (stdin is the piped script).
Costs: a rerun after the checkout never switches branches or restores files; that stays with
`dotfiles` itself. It runs only on the supported systems (REPO-039); any other stops with a
message.
Affects: REPO-022, REPO-034

## D-051 · 2026-12-12 · CI runs on every pull request and weekly
`.github/workflows/ci.yml` runs on every pull request to `main`, every push to `main`, once a
week on `main`, and by hand.
Why: that tests every change on a clean machine, including changes to the install script itself
(D-020). A filter on paths would have to list everything the install reads (packages, the shell
files, mise, `check` itself) and would need an extra always-reporting job, because a skipped
required check stays pending. The weekly run catches `latest` tools and images breaking the
install between changes.
Rejected: only pull requests that touch certain paths or carry a label (the list of paths drifts, and a required check needs a gate job); only on `main` (a breaking
change is found after the merge).
Costs: GitHub turns a scheduled workflow off after 60 days without repository activity.
Affects: REPO-035

## D-052 · 2026-12-13 · Clean-machine changes go through a pull request
Superseded by D-020.

## D-053 · 2026-12-13 · Optional system tools are listed in MISE-015, not installed
A tool mise cannot install, beyond REPO-048's base packages, may come from the OS package
manager only once MISE-015 names it, with its packages; this decision records each one's
reason. `.config/dotfiles/install` does not install them; a machine that uses one installs it
by hand.
Podman: the rootless container engine for agentic work. mise's `podman` ships only
`podman-remote` on Linux, a client without an engine. The engine needs the setuid helpers
`newuidmap`/`newgidmap` (`uidmap`) and user-mode networking (`passt`), system packages that no
user-level installer can provide, so it is not a MISE-004 exception.
Why: a tracked list keeps every machine's system tools and their reasons in one place, which
the drift check can see. Not every machine needs a container engine, and setuid packages
deserve a deliberate install, so the install script stays at what every machine needs.
Rejected: widening REPO-048's package lists (every machine, and CI's
clean containers, would get a container engine it may not use); recording them only in
`AGENTS.local.md` (untracked, so nothing says which tools are allowed or why).
Costs: an optional tool is installed and upgraded by hand, and nothing checks that a machine
has it. Package names are recorded only for the package managers of machines that use the
tool.
Affects: MISE-001, MISE-004, MISE-015, REPO-048

## D-054 · 2026-12-13 · The README is for users; the maintenance workflow is in maintaining.md
Superseded by D-061.

## D-055 · 2026-12-13 · The fresh install also sets up Rust from rust-toolchain.toml
Before `check`, each CI job (REPO-035) runs `mise install` in a new directory holding the Rust
template's `rust-toolchain.toml`, on a machine with no `~/.rustup`, then builds a crate and runs
clippy, rustfmt and rust-analyzer.
Why: MISE-010 (mise installs rustup the first time a repository needs it) had never been tried
on a clean machine (DEV-2). A one-off test in clean `ubuntu:26.04` and `archlinux:latest`
containers showed it works; running it in every job keeps it verified when mise, rustup or the
template's channel change, which a one-off test cannot. The step runs before `check`, whose
template tests install rustup themselves (D-074).
Rejected: a one-off test recorded only on the issue (a later mise or rustup release can break
the bootstrap unnoticed); a separate workflow (a second required check for the same clean
machine).
Costs: about 30 seconds per job plus the toolchain download from `static.rust-lang.org`; a
failing Rust release server fails the required check.
Affects: REPO-035, MISE-010

## D-056 · 2026-12-13 · The global mise config's root is ~/.config/mise
Every shell that reads `~/.bashrc` exports `MISE_GLOBAL_CONFIG_ROOT=$HOME/.config/mise`.
Why: mise gives the global config `$HOME` as its root. For a repository under `$HOME` that has
only an idiomatic version file (`rust-toolchain.toml`, `.node-version`), the global config is then
the nearest config, so `mise install` there writes the repository's toolchain into the tracked
`mise.lock` (DEV-63). With the root in `~/.config/mise`, no repository lies under it: the global
lock records only the global tools, also when `mise lock -g` runs inside a repository. mise reads
this setting only from the environment, so `~/.bashrc` sets it.
Rejected: `tool_config.locked = true` in `config.toml` (installing a tool missing from the lock
and `mise up` fail, so every upgrade becomes `mise lock -g --bump` plus `mise install`, against
D-002); dropping `rust` from `idiomatic_version_file_enable_tools` (`.node-version` writes the
lock the same way, mise has no rustup tool, and rustup's toolchain auto-install is deprecated);
relocking after each repository setup; also setting it in `~/.config/environment.d` (DEV-65:
it reaches only systemd user sessions, not cron or editors started from Windows under WSL, so
MISE-016 holds only for shells that read `~/.bashrc` and says so).
Costs: a mise started without `~/.bashrc` (a GUI editor, cron) still uses `$HOME` as the root and
can write a repository's toolchain into `mise.lock`; `{{config_root}}` in `config.toml` would
mean `~/.config/mise` (none is used).
Affects: SHELL-003, MISE-016, REPO-035

## D-057 · 2026-12-13 · REPO-048's packages are the install script's lists
REPO-048 names no packages, and MISE-001 points to it. The OS package manager provides
exactly what `.config/dotfiles/install` lists in one `<MANAGER>_PACKAGES` variable per
supported package manager, and the script installs packages only from those variables.
REPO-048 has no test: a test would have to search the script's source (D-071), so the
`dotfiles-drift` review judges the rule from the script.
Why: the rule's old wording ("git, curl, make and a C toolchain with headers") left out
`ca-certificates`, `pkg-config` and the OpenSSL headers the script installs, so nobody could
tell whether they were allowed, and MISE-015 counts on REPO-048's list being exact (DEV-66).
D-050 already keeps the package list only in the script; a second copy in the spec would have
to be kept in step per package manager. A rule that names no package manager still holds when
another system is supported: it only needs a new variable in the same shape.
Rejected: listing the packages verbatim in REPO-048 (two copies of every list); naming the
package managers in the rule (each new system would change it).
Costs: adding a package to a list widens REPO-048 without a spec change; the pull request
diff of `install` is where it is reviewed. Nothing mechanical stops the script from installing
a package outside its variable; the review reads the loop of each package manager
(`for p in ${<MANAGER>_PACKAGES}`, `missing="${missing} ${p}"`, an install of `${missing}`
only), and a new package manager follows that pattern.
Affects: MISE-001, MISE-015, REPO-034, REPO-048

## D-058 · 2026-12-13 · The prompt keeps Debian's terminal title
On `xterm*` and `rxvt*` terminals the prompt sets the terminal title to `user@host: dir`, the
same escape and value as Debian's `/etc/skel/.bashrc`.
Why: `prompt.bash` replaces `PS1` completely, so the stock title is lost unless the new `PS1`
sets it again. With the same value as a stock system, terminal tabs and windows show which host
and directory each shell is in, which matters most over SSH. Those terminals understand the
OSC 0 escape; inside tmux `TERM` is `tmux-256color`, so the prompt leaves the title alone.
Affects: SHELL-009

## D-059 · 2026-12-13 · gitleaks guards REPO-005 at commit time and over the history
The bare repo's `pre-commit` hook runs gitleaks on the staged changes, and REPO-005's check runs
it over every commit of the history. Both use gitleaks' default rules and `--redact`.
Why: REPO-005 had no check, so a pasted token would have reached GitHub unnoticed. The hook
stops it before it becomes a commit, for people and agents alike (a global Claude Code hook is
ruled out, AGENT-004). The hook does not see everything: `--no-verify` skips it, and GitHub
writes the squash commit of a pull request. The history check in `check`, which CI runs on
every pull request and push, catches what got past it, and once a secret is in any commit it
has leaked, so the check scans every commit, not only the files as they are now. `--redact`
keeps a found secret out of terminals, CI logs and agent transcripts. The default rules found
nothing in the history when this was added, so there is no allowlist or baseline yet.
Rejected: a scan of the tracked files only (a secret removed in a later commit stays in the
history); pre-commit frameworks (a Python dependency and their own config for one hook);
detect-secrets and trufflehog (gitleaks is one static binary in mise's registry and has a
staged-changes mode built for hooks).
Costs: every commit in `$HOME` waits for a scan of its staged changes (well under a second), and
every `check` run scans the whole history (about 1.5 s for 130 commits, growing with it). CI
needs a full clone (`fetch-depth: 0`). A false positive is answered with a commented entry in
a gitleaks config or `.gitleaksignore`, decided per case.
Affects: REPO-005, REPO-029, REPO-037

## D-060 · 2026-12-13 · The install script guards its inputs and pins mise's installer
`.config/dotfiles/install` stops on a system REPO-039 does not support, and when it runs as
root through `sudo`; plain root (a container, root's own server) stays allowed, and
`DOTFILES_ALLOW_ROOT=1` overrides the guard. It installs mise with the `install.sh` of one pinned mise release from
GitHub Releases, checked against a pinned sha256. After the checkout it runs the checked-out
copy of itself once, which repeats every step (each is a no-op when done) and finishes. Exit
137 from `mise install` is explained as a likely out-of-memory kill. `INT`, `TERM` and `HUP`
exit through the `EXIT` trap, and every error message names the next step.
Why: `curl … | sudo sh` installed everything into `/root` without a word, and macOS or BSD
failed with "/etc/os-release is missing". The `mise.run` installer ran unchecked, at whatever
version it picked. That installer already checks the mise tarball against checksums built into
it, so pinning one release's `install.sh` by hash closes the chain; a pinned hash also rejects
an HTML error page or a truncated download. The version is pinned although tools are `latest`
(D-049) because it only bootstraps: `self_update.auto` then lifts mise to the latest release,
so the pin moves only when `min_version` rises past it. The piped script always came from
`main`, even when `DOTFILES_REF` named another ref; running the checked-out copy makes the ref's
own steps finish the job, in one file (D-050 rejected two entry points). dash runs no `EXIT`
trap on a signal, so Ctrl-C left the temporary installer behind.
Rejected: a CPU check (mise's installer detects the architecture and musl and rejects what it
cannot install); a wget fallback (curl fetches the script itself, and CI would never run the
fallback); colour output (`NO_COLOR` and TTY handling for a handful of lines, all prefixed
`install:`); verifying `install.sh.minisig` at install time (minisign is not installed yet).
Costs: raising the pinned version means a new hash, taken from the release asset and compared
with the digest GitHub lists for it. The checked-out copy runs the package check a second
time.
Affects: REPO-034, REPO-035

## D-061 · 2026-12-13 · The README is a front page; the help says each thing once
`~/.github/README.md` holds a short summary, the supported systems, the install command, what
the install script does and changes on a machine, how to install from a fork and
links to the other documents, in at most 120 lines, and it is the only place for all of
these. The dotfiles are the owner's personal setup: others fork
them instead of installing them as they are, and the README says so and lists what the
install changes on a machine. Its reader is the owner, installing on a new or
existing machine, so the install command runs as it is (the install script defaults to the
owner's repository). Everything about using the dotfiles once they are installed is in the user manual, which the owner's
workflow (issues, routes, worktrees) stays out of. The maintenance guide holds only the
steps the owner takes by hand (merging and deploying, worktrees, upgrades, forking); for the
conditions behind them (commit lines, routes, the Housekeeping issue, how tests are written) it
links the spec rule, which the agent skills follow. The spec names the documents and their
jobs, not their chapters. Both manuals are under `~/.config/dotfiles/`, in the form D-062
gives them.
Why: 60 of the first 138 commits touched the README or the help, mostly because the
maintenance guide restated rules the spec and the skills already held, and because REPO-036
listed the chapters and their topics, so moving a paragraph changed the spec. One home per fact
leaves a workflow change to the spec and the skills; a rule link (`:help REPO-023`) costs the
reader one keystroke. A visitor still learns at a glance what the repo is and whether it runs
on their system, and the workflow is still not part of using the dotfiles: a fork brings its
own tracker and review. The repository is public and its install is one line, so a stranger
who runs it gets the owner's `main`, hooks, agent settings and system upgrade; naming those
effects lets them choose to fork first. The manual is Neovim help, which nobody can open before
the install put it and Neovim on the machine, so everything a reader needs before and during
the install is in the README, which GitHub shows. The line cap, the check on the workflow's words and the check that the
install command appears only in the README keep the documents in their jobs; a link check
catches links a later move breaks.
Rejected: no change (the cost above stays); one or two help files instead of a file per
chapter (drops boilerplate, but the cost came from overlap, not from the file count); the
manual in `.github/` (REPO-006 keeps documentation other than the README under
`~/.config/dotfiles/`, next to what it describes, D-011); a GitHub wiki (not versioned with the
files, and outside `check`); the workflow in the README (the first thing a stranger scrolls
through) or in `.config/AGENTS.md` (agent input, and the owner reads the workflow too); a
setup others install as it is (it would need pull requests from forks to pass and the owner's
workflow to be a layer others switch off, for an audience nobody asked for); an install
chapter in the manual, with the README at 60 lines linking it (first choice; the chapter was
readable only as a raw help file on GitHub, and `:help` reached it only after the install it
describes).
Costs: the maintenance guide no longer reads on its own: the conditions are a link away. Past
installing, a reader follows a link, and `:help` has nothing on the install. Someone who runs the owner's install anyway gets the
owner's changes on their next pull.
Affects: REPO-007, REPO-036

## D-062 · 2026-12-13 · The manual is Neovim help, written in vimdoc
The user manual and the maintenance guide are Neovim help files in
`~/.config/dotfiles/doc/`, written by hand in vimdoc. `:help dotfiles` opens their table of
contents. Neovim puts `~/.config/dotfiles` on its runtimepath and regenerates `doc/tags`
when it is missing or stale; `doc/tags` is never tracked. `check` parses the files with
Neovim's own `vimdoc` parser, runs `:helptags` on a copy, resolves every link and holds lines
to 78 columns.
Why: the dotfiles are read where they are used, in a terminal with Neovim open. Help gives
tags, links, `gO` outlines and `:helpgrep` across chapters for free, the way Neovim's own user
manual reads. The runtimepath is derived from Neovim's config folder, so `try nvim` in a
worktree reads that checkout's help. Generating `doc/tags` on start keeps a generated file
out of the repository and out of every commit; `check` catches what `:helptags` would only
report at start. The 78 columns are Neovim's own convention: `:help help-writing` formats help
for a 'textwidth' of 78 so it fits a typical 80 x 24 terminal, and the help filetype sets
`textwidth=78`.
Rejected: vimdoc generated from Markdown (panvimdoc and the like: one more tool and build
step, generated text either tracked beside its source or missing on a fresh checkout, and
tags and links only as good as the converter); Markdown with help tags only (`:help` cannot
open Markdown, and the links would need a plugin); a range of chapter numbers per part,
`dot_0N` and `dot_1N` as in Neovim's own manual (it leaves gaps: between the parts, and
wherever a chapter goes).
Costs: GitHub shows the help files as plain text; vimdoc is a narrower format to write than
Markdown. A chapter added to or taken from the user manual renumbers the maintenance guide,
so links name tags, not chapter files, wherever they can.
Affects: REPO-006, REPO-007, REPO-036, REPO-038, NVIM-013

## D-063 · 2026-12-13 · Help tags point into the Markdown spec and decisions
When Neovim regenerates `doc/tags` (NVIM-013), it appends a tag for every spec rule ID and
every decision ID. A rule's tag opens its spec file at the `**PREFIX-NNN**` that starts the
rule; a decision's tag opens `decisions.md` at its `## D-NNN` heading. The help files link
them like any tag, `|REPO-036|`, and `check` resolves those links too.
Why: rule and decision IDs are how the help, commits and issues point at the why and the
what. `:help REPO-036` and CTRL-] reach them without leaving Neovim, while the spec and the
decisions stay the Markdown the agents and `check` read. A tag may name any file relative to
its tags file; Neovim opens it as a read-only help buffer and detects `markdown` from the
extension. Help's CTRL-] takes the whole word up to a blank, so a bare `D-061.` would look up
`D-061.`; a link names the tag exactly.
Rejected: the spec and decisions converted to vimdoc (a second copy, or a format agents and
`check` would have to parse); an autocmd for the filetype (Neovim already sets it); a plugin
for links in Markdown.
Costs: the tags are only as fresh as the last start of Neovim; a rule's tag finds the first
`**ID**` in its file, which is the rule itself (REPO-009).
Affects: REPO-038, NVIM-014

## D-064 · 2026-12-13 · `dotfiles help`, `check` and `upgrade` are the dotfiles' own
The `dotfiles` alias becomes a shell function. `dotfiles help [topic]` opens the dotfiles'
Neovim help (D-062) as the only window, and `dotfiles check` and `dotfiles upgrade` run
`$HOME`'s `check` and `upgrade` scripts; every other call passes its arguments to the bare
repo's git, and completion stays git's.
Why: the manual, the checks and the upgrade are found from where the dotfiles are used, under
the name already typed for them, without starting Neovim or remembering a path first. A
function can branch on its first argument; an alias cannot.
Rejected: a separate command such as `dotfiles-help` (one more name to remember); a git alias
or script on `PATH` (would need a tracked file outside the bash Scope and still not shadow
`git help`); completing `check` and `upgrade` (a wrapper around git's completion for two
words); `dotfiles install` (the install runs before the function exists) and
`dotfiles worktree` (would shadow `git worktree` for the bare repo).
Costs: `dotfiles help <command>` no longer shows git's help; `git help <command>` does. A
git command named `check` or `upgrade`, should git add one, would be out of reach of
`dotfiles`. `check`, `upgrade` and their arguments do not complete.
Affects: SHELL-005, SHELL-012, SHELL-017, SHELL-018

## D-065 · 2026-12-14 · Spec rules state contracts; steps live in code and tests
The rules for `worktree` (REPO-028), `install` (REPO-034), `ci.yml` (REPO-035) and the
`dotfiles-drift` skill (AGENT-005) state only what must hold: inputs, the state left behind,
refusals, idempotency and exit codes. The order of steps and how each is done live in the
script, the workflow or the skill. The supported systems are listed once, in REPO-039, and
again only in the README, as a plain list of their names. Every other file, the install
script's messages and the decisions included, speaks of the supported systems in general and
names a system only for a fact true of it.
Why: the long rules retold their code step by step, against the spec's own format ("not a
restatement of a line of code"), so every change to the script meant editing the rule too.
The supported systems were spread over the install rule, MISE-001, the install script, the
decisions, the help and the README, and adding one meant finding them all (DEV-125). Now it
changes REPO-039, the install script's package code, CI and the README's list. The README
names the systems and nothing else (DEV-166): derivatives, exceptions and the `toolbox` case
are REPO-039's, and which systems CI tests is the workflows' and the badges'.
Rejected: a README table with each system's status (install script, CI, daily use) and rows
for derivatives (it repeated REPO-039 and the workflows, and every CI change meant editing
it); keeping the steps for `worktree`, whose behavior no test covers beyond its usage exit
codes; prose in the spec does not test it.
Costs: details such as how `worktree start` recognises an agent herdr timed out on, or
`install` re-running its checked-out copy (D-060), are now only in the code and the decisions.
Affects: REPO-028, REPO-034, REPO-035, REPO-039, AGENT-005, MISE-001

## D-066 · 2026-12-14 · Decisions state what holds now; superseded ones leave a tombstone
An entry gets written only for a choice that is not obvious or was argued about. A changed or
reversed decision rewrites its own entry, without notes on what it said before. An entry that
another takes over whole keeps only its heading and `Superseded by D-NNN.`; one dropped with
nothing in its place keeps `Withdrawn.`. `check` fails on a spec link to a tombstone and on a
tombstone whose successor is missing or a tombstone itself.
Why: the log is read to learn why the dotfiles are as they are now. With a new entry for every
reversal, a reader followed chains of `Supersedes … in part` across entries written a day apart
and had to work out which half of each still held; git already keeps every earlier wording. A
tombstone keeps the ID taken, so nobody reuses it, and keeps its help tag and the mentions in
commits, pull requests and issues resolving to a line that names where the reason went.
Rejected: deleting superseded entries (a gap reads as a free ID, and old mentions point at
nothing); keeping them whole with a note (the reader still sorts out what holds); an entry for
every choice (most rules explain themselves).
Costs: a rewritten entry no longer shows how the decision changed; `git log -p` on
`decisions.md` does.
Affects: REPO-009

## D-067 · 2026-12-14 · Git defaults for the rebase workflow
The git config adds well-known defaults: rerere, `zdiff3` conflict markers and
`rebase.updateRefs` for conflicts; `push.autoSetupRemote` and `fetch.prune` for remotes;
`init.defaultBranch=main`. Taste settings: `diff.algorithm=histogram`,
`commit.verbose`, `branch.sort=-committerdate`, `help.autocorrect=prompt`.
Why: every pull request branch is rebased onto `main` before it merges (REPO-025), often more
than once; rerere replays a resolution already made, and the base in the markers shows what
each side changed. Merged branches are deleted on GitHub, so fetches prune them. All of these
work with git 2.39 (Debian 12), the oldest the install script gets.
Rejected: `rerere.autoUpdate` (a replayed resolution would be staged unseen).
Costs: a wrong resolution is replayed until `git rerere forget <path>` drops it;
`rebase.updateRefs` moves every branch that points into the rebased range.
Affects: none; the settings have no rule (→ D-084)
## D-068 · 2026-12-14 · Small changes go to a standing Housekeeping issue
A change that touches no spec rule or decision, adds no tracked file and leaves the install
script and the GitHub workflows alone is a housekeeping change. It takes the direct route
(D-085) as `Part of` one standing issue, `Housekeeping`: no new issue, no pull request, no
outcome comment. The user closes that issue when they like and opens the next.
`~/.config/AGENTS.md` keeps the rules and points to the skills instead of repeating their
steps.
Why: an alias or a typo cost the same issue, labels, blocking check and outcome comment as a
new feature, which made small fixes a chore. A housekeeping change still has an issue in
every commit message (the hook stays as it is), still passes `check` before it is committed,
and still needs a user's request, so D-018's guard against unrequested work holds.
A change that touches the spec has a reason worth its own issue; a new file needs a Scope; the
install script and the workflows are only tested by a pull request (D-020). Every session in
`~/.config` loads `~/.config/AGENTS.md`, and the skills it duplicated load anyway when a change
is made.
Rejected: changes that touch no rule skip the issue (breaks REPO-020 and lets agents start
unrequested work); one direct issue per small change (still one issue and its labels per
change).
Costs: housekeeping commits on `main` were not tested by a pull request's CI, only by the local
`check`; the Housekeeping issue gathers unrelated commits and has no outcome comment.
Affects: REPO-040, AGENT-007, AGENT-009, AGENT-011

## D-069 · 2026-12-14 · One script for the upgrade steps
`.config/dotfiles/upgrade tools` and `upgrade actions` run the upgrade steps that need no
judgment, stop at the first failure and say what is left to review; Neovim plugins stay manual.
`upgrade` alone means `tools`, in every checkout, and the `tools` summary names the upgrades it
leaves out.
`tools` refuses to start while `.config/mise/` has uncommitted changes, so its diff is only the
upgrade; other uncommitted work does not block it. It reports an old `min_version` but does not
raise it, and neither subcommand commits.
Why: a missed step (the second lock, `check-pins.sh`) only showed up later as a
failing check or CI run. `tools` changes the live mise, which is always direct, and `actions`
changes `.github/**` and the templates, which a worktree can test (REPO-022), so each refuses
the other's checkout. Raising `min_version` is right only when the lock ran on a newer mise or a change
needs a newer feature (MISE-013), which the script cannot tell. With `tools` as the default,
one command (`dotfiles upgrade`, SHELL-018) starts an upgrade and says what else there is.
Rejected: refusing on any uncommitted dotfile (blocks upgrades during unrelated work); only a
warning (mixes the upgrade with other changes in one diff); one subcommand for both (they
run in different checkouts); `:packupdate` in the script (it is interactive); a flag for
`actions` (the same split under another spelling); a script of its own for `actions` (most of
the script serves both); the default chosen by the checkout (one command with two meanings).
Costs: one more script to keep in step with the upgrade steps of the maintenance guide.
Affects: REPO-014, REPO-041

## D-070 · 2026-12-14 · tmux and herdr as equal partners
tmux and herdr stay fully configured side by side, each for its own kind of session: herdr for
orchestrating several agents, tmux for manual work and a single Claude Code tab. herdr keeps
tmux's default keys wherever it has an equivalent; both take the prefix `C-Space`. tmux over ssh starts from a plain terminal,
not from a herdr pane.
Why: both are used daily, so neither is a fallback that could shrink to a minimal config.
Shared keys let either be used without switching habits. `C-Space` is the owner's choice of
prefix. herdr has no send-prefix: inside a herdr pane, `C-Space` never reaches a nested tmux, so nesting them leaves that tmux without a
prefix.
Rejected: tmux as a small fallback for ssh (it is a daily driver); dropping tmux (NVIM-010
reads its buffer over ssh); herdr's own keys (two key sets for one habit); a second tmux
prefix `C-a` for nesting (no need while they are not nested).
Costs: the MUX rules cover two configs; herdr actions without a tmux equivalent may not take a
key tmux binds by default (MUX-006).
Affects: MUX-006, MUX-007

## D-071 · 2026-12-14 · Tests run things or read config, never wording
A test runs the thing its rule is about, reads a value from a config file, or tests that a
path, link or reference resolves. It never searches prose or script source for wording.
Rules about what an agent's skill says, and rules whose behavior only a slow test shows (the
install script in `ci.yml`), have no test or keep only their lint part; the
`dotfiles-drift` review judges them. Every test can run in CI (D-088): a rule about something
CI cannot reach has no test either. Workflows are config: their tests query them with yq, and
the steps they look for carry an `id:`; a step's `run:` script can be run with stand-ins for
the commands it calls.
Why: a grep for a phrase passes while the behavior is broken and fails when a sentence is
reworded, so it locks the wording without proving anything. A test CI leaves out runs only
when someone remembers to, on one machine, so it is no gate. A yq query does not depend on
indentation, quoting or comments, and can say which job and in which order.
Rejected: keeping the prose greps as anchors (they test that a word is there, not that the rule
holds); behavior tests for `install` and `upgrade` in a sandbox with stubbed `sudo`, `curl` and
`git` (much code, slow, and `ci.yml` already runs the real thing); grep on workflow YAML (it
breaks on layout and matches the wrong job); dropping the workflow checks (CI stays green when a
trigger, a system or an option is lost).
Costs: yq is one more tool in mise; yq's `==` does not compare lists,
so a list is joined and compared in the shell, and its `|` binds tighter than `and`, so the
`and` after a pipe needs parentheses. Options inside a `run:` script are still found by
substring.
Affects: AGENT-005, AGENT-007, AGENT-008, AGENT-009, AGENT-010, AGENT-011, AGENT-012,
AGENT-013, REPO-003, REPO-019, REPO-029, REPO-033, REPO-034, REPO-035, REPO-036, REPO-041,
MISE-001, MISE-010, MISE-015, MISE-016, TMPL-006, TMPL-014, TMPL-015, TMPL-016, TMPL-017,
TMPL-018, TMPL-019, TMPL-020, TMPL-022

## D-072 · 2026-12-14 · The checks are bats tests, run by `check`
The checks are bats tests, one file per spec file, `.config/dotfiles/tests/<spec>.bats`;
`check agents` runs `tests/agents.bats`. A test links to its rule by a
`# bats test_tags=<RULE-ID>` line only, and its name starts with the rule ID, so a failure names
the rule in bats' pretty and TAP output alike; the spec carries no marker. The tests use plain
bats and one tracked `tests/helpers.bash`: the root, its git command, the live skip and a
temporary worktree that `teardown` removes. `check` is a thin wrapper: it finds the root,
verifies its tools (exit 2 otherwise), runs bats with its own output (pretty on a terminal, TAP
otherwise) and exits with bats' exit code, or 1 when bats prints a warning, after which bats
itself exits 0. `--exclude <tag>` leaves out tests by tag, such as a rule ID, and the count of
left-out tests is printed; CI reads failures and live skips from the TAP lines.
Why: one-line `bash -c` commands in Markdown grew to hundreds of characters with their own
cleanup, no shared helpers and no lint; bats gives each check a name, a body that shellcheck
and shfmt read, `setup`/`teardown` for temporary worktrees, and output people and CI know. A
tag keeps the link next to the test without a second marker in the spec that could disagree.
The rule ID in the name costs nothing and makes a red line readable without the source.
Leaving a test out by tag, rather than grepping its failure out of the output, keeps the exit
code meaning what it says.
Rejected: a homemade test runner (bats already does it); bats-support, bats-assert and
bats-file (three more tools to pin for little gain over `run` and `[[ ]]`); a marker in the
spec naming its tests (two places to keep in step); bats' junit report for CI's summary (a
second format to parse where the TAP lines already name every failure and skip); passing bats'
own `--filter-tags` through (it would have to be merged with the network and slow filters).
Costs: bats is one more tool in mise and CI; shellcheck does not follow bats' `load`, so the
variables bats and the helpers set are written `${VAR:?}`; `check` reads bats' stderr to find
its warnings.
Affects: REPO-010, REPO-014, REPO-029, REPO-035, REPO-042, REPO-043

## D-073 · 2026-12-14 · The templates start a project and never update it
The dev-templates set up a new project once and otherwise serve as a reference for what a strict
project can have. A project owns its copies from then on; a template change reaches it only when
someone ports it by hand. A second run of `setup-project.sh` changing nothing (TMPL-002) is a
safety net, not an update path.
Why: the templates are a starting point, not a dependency. Each project grows its own exceptions
in its configs and may diverge in its scripts, so an update would have to merge into files the
project owns.
Rejected: an update script that overwrites the files no project edits (scripts, hooks) and shows
a diff for the configs (a second entry point to keep tested, for an update nobody asked for);
copier or cruft with three-way merges (every template restructured for it).
Costs: a fix to a template hook or script does not reach projects set up before it.
Affects: TMPL-002, TMPL-003, TMPL-023

## D-074 · 2026-12-14 · The template setup is tested with the real tools, left out by default
`tests/templates.bats` sets up a throwaway project per language, and one mixed project, with the
real uv, pnpm and Rust toolchain, runs its `scripts/check` and breaks it on purpose. These tests
need the network and take minutes, so they carry the tags `network` and `slow`, and `check` leaves
such tests out unless `--network` and `--slow` ask for them; it prints how many it left out, so
none is skipped silently. Two tags, not one: each names one property, and a slow test that needs
no network still runs offline with `--slow` alone. A wrapper on `PATH` records jactionlint's
arguments and then runs the real one, to show that `scripts/check` stays offline.
Why: what breaks a template is mostly the tools themselves: a renamed flag, a changed file
layout, a config key or lint name a new version rejects. Only the real tools catch that, and only
a real run shows that a fresh project passes its own gate (TMPL-004).
Rejected: stubs for uv, pnpm and cargo (fast and offline, but they test only what the stub
assumes, never read the configs, and need upkeep of their own); running them in every `check`
(minutes and a network for every small change).
Costs: they run only when asked, so `dotfiles-change` names them for every change to
`dev-templates/`; CI runs them on every run (D-088); the
first Rust run downloads a toolchain.
Affects: REPO-010, REPO-042, TMPL-002, TMPL-004, TMPL-006, TMPL-015, TMPL-018, TMPL-020, TMPL-022

## D-075 · 2026-12-14 · CI runs the template tests in their own job, when a change can break a template
Superseded by D-088.

## D-076 · 2026-12-14 · `check` removes the tests' worktrees, whatever stops it
`check` gives bats a temporary folder of its own (`TMPDIR`) and, from an exit trap, removes
every worktree registered under it and the folder; SIGINT, SIGHUP and SIGTERM end `check`
through that trap with 130, 129 and 143. The helpers' `teardown` still removes each test's
worktrees on a normal run and after SIGINT.
Why: bats traps only SIGINT; a closed terminal or pane (SIGHUP) or a `kill` (SIGTERM) ends its
processes before `teardown` runs, which left worktrees registered in the git dir. `check` is
outside bats and outlives it, and a folder of its own tells the run's worktrees from those of
other sessions (AGENT-015).
Rejected: traps for HUP and TERM in `tests/helpers.bash` (tried: bats' processes still die
before `teardown` finishes); removing `/tmp/bats-run-*` or pruning by pattern (could hit
another session's run).
Costs: bats run without `check` still leaks after SIGHUP and SIGTERM.
Affects: REPO-010, REPO-043

## D-077 · 2026-12-14 · Only the core tools are specified; extras need no reason
The tools above `# Extras` in `config.toml` are the core tools (MISE-017): what the dotfiles'
checks, Neovim, the coding agents, the multiplexers and the Python, TypeScript and Rust
templates need. Every other user-level tool is an extra, there because the user likes it or is
trying it out. An extra wanted on every machine is tracked in `config.toml` below `# Extras`;
one for a single machine goes in the untracked `config.local.toml`, which mise reads on top of
`config.toml` and locks in its own `mise.local.lock`, also untracked (REPO-016's `*.local.*`).
Why: the spec and the manual describe what the dotfiles need, not taste. If every tool had to
be justified, trying one out would cost a spec change, and reviews would remove tools only
because nothing tracked uses them.
Rejected: a reason or a tracked use for every tool (the cost above); the core's names in
MISE-017 and its test (two more lists kept by hand); `conf.d/*.toml` for untracked extras (the
allowlist would need an ignore rule for it; `config.local.toml` is ignored already).
`mise use -g` adds an extra the usual way: it appends the tool to the end of `[tools]`, which
is below `# Extras`, and rewrites the rest of the file only where it is not yet in mise's
order. mise writes keys with the same dotted prefix together, so `config.toml` keeps them
together (MISE-019); then the rewrite changes nothing else.
An extra may have any version: `mise use -g <tool>@3` writes `"3"`, and an extra's version is
the user's choice, not the dotfiles'. MISE-005 and its pin reasons hold for the core only.
Costs: `config.toml` is the only list of the core (MISE-017), so a core tool removed by
mistake is reported only by the tests and CI steps that call it. An extra may break or go away
unnoticed, which is why nothing tracked may need one. The order MISE-019 checks is what mise
2026.12 does; the round-trip test (tagged `network`) catches a mise that orders otherwise.
Affects: MISE-004, MISE-005, MISE-017, MISE-018, MISE-019

## D-078 · 2026-12-15 · Consolidating the docs is its own skill, which edits after a report
The `dotfiles-docs` skill reviews the README and the help for what REPO-007 and REPO-036 ask of
them (one home per fact, rules linked rather than restated, no owner workflow in the user
manual) and for text that is stale or too long. It reports first, then edits the rows the user
approves.
Why: `check` sees only form (vimdoc, tags, links, width, README length); whether a fact is said
twice or a rule is restated takes reading. Docs edits are low-risk and many, so a review that
only files issues would leave most findings undone.
Rejected: a step in `dotfiles-drift` (drift compares the spec with the code and never edits,
AGENT-005; mixing in editorial edits would blur that); editing without a report first (the user
could not choose which home a fact keeps).
Costs: one more skill to keep in step with REPO-036 and the chapter layout.
Affects: AGENT-016

## D-079 · 2026-12-15 · Fedora is supported, Red Hat Enterprise Linux and its rebuilds are not
Fedora joins the supported systems with the desktops built on it (`fedora` in `ID_LIKE`, as
Nobara). Red Hat Enterprise Linux and its rebuilds (AlmaLinux, Rocky, CentOS Stream: `rhel` in
`ID` or `ID_LIKE`) and Amazon Linux (`ID=amzn`) are left out, though their `ID_LIKE` names
`fedora` too. Fedora's Atomic desktops (Silverblue, Kinoite, …) are left out; `install` on one
stops and says to run it in a `toolbox` container, which shares `$HOME`. Fedora on WSL is plain
Fedora and needs nothing of its own. CI tests Fedora on `fedora:latest`.
Why: only Fedora is wanted on a machine, and Red Hat Enterprise Linux is not wanted at all;
D-001 promises only what CI tests. It would not work either: a trial install on AlmaLinux 8 in
CI found that the prebuilt `nvim` needs glibc 2.29 to 2.34 (Red Hat Enterprise Linux 8 ships
2.28) and that `node` needs `libatomic`, which `install` does not add. With every tool at
`latest` (D-002), an old glibc only falls further behind. Amazon Linux has no EPEL at all. On
an Atomic desktop `dnf` cannot install on the host, and layering with `rpm-ostree` needs a
reboot.
Rejected: Fedora and every system that names it in `ID_LIKE`, as for Debian and Arch Linux
(takes in Red Hat Enterprise Linux and Amazon Linux untested); Red Hat Enterprise Linux 8 or
9, or a standing trial job for one (a system nobody wants to run the dotfiles on);
`rpm-ostree` on Atomic desktops.
Costs: a Red Hat Enterprise Linux machine runs the dotfiles only by hand, outside the spec.
Affects: REPO-039

## D-080 · 2026-12-15 · Interactive shells run Fedora's /etc/bashrc; the system's title hook goes
Interactive shells not in POSIX mode source `/etc/bashrc` when it exists, before their own
settings. In POSIX mode they skip it, as Fedora's `/etc/profile` does: it loads bash-completion,
which SHELL-011 keeps out of POSIX mode. Interactive shells then remove the terminal-title
command that Fedora's `/etc/bashrc` or Arch Linux's `/etc/bash.bashrc` put in `PROMPT_COMMAND`,
matched by its text, at any position.
Why: Fedora's bash reads no system bashrc by itself; Fedora's own `~/.bashrc` sources
`/etc/bashrc`, and the dotfiles' replaces it. Fedora's `/etc/profile` sources it only in login
shells, so other interactive shells missed the umask and `/etc/profile.d` (`vte.sh`, which
opens new terminal tabs in the same folder, and the colours). Its guard variable stops a second
run. Its title hook writes the same xterm title as SHELL-009 a second time and, inside screen and
tmux, names the window, which D-058 leaves alone. Login shells already have the hook from
`/etc/profile`, so it is removed after `/etc/bashrc` has run rather than kept out beforehand.
Arch Linux's bash reads `/etc/bash.bashrc` by itself, and that file adds the same xterm hook
and, for `screen*` terminals, one with an escape sequence of its own (`\033_`). In an Arch
login shell `/etc/profile.d` adds its entries first, so the hook is not the first entry there.
Rejected: keeping the hooks (two writers of one title, and a title inside screen and tmux that
differs between systems); clearing all of `PROMPT_COMMAND` (drops `vte.sh`'s and systemd's
hooks); only keeping what `PROMPT_COMMAND` prints out of the tests' captured prompt (Arch would
keep its second title writer).
Costs: if Fedora or Arch Linux changes a hook's text, the hook comes back; SHELL-014's test of
what `PROMPT_COMMAND` prints then fails on that system.
Affects: SHELL-011, SHELL-014

## D-081 · 2026-12-15 · The install plans every move first, links and leftovers included
Before the checkout, `.config/dotfiles/install` plans every move, then moves. A folder on a
tracked file's path that is a symlink (or a file) moves whole, as the link itself; what it
points to is not touched. Files the checkout leaves untracked in an opened folder move too: they
are what `ls-files --others` lists against a temporary index of the ref, with the ref's
allowlist as `core.excludesFile` and every tracked `.gitignore` marked skip-worktree, so git
reads it from the ref even where the machine has none yet. With `DOTFILES_DRY_RUN=1`, the
script prints the plan and changes nothing.
Why: moving files out of a linked folder emptied another repo's config, and the checkout still
failed. Moving the link keeps that config whole and lets one run finish. Neovim and mise read
every file in their folders, so a leftover `after/plugin/*.lua` or `conf.d/*.toml` changes the
installed config, and `status` breaks REPO-017. Planning against the ref's own ignore files
finds exactly what `status` would list after the checkout, which keeps `*.local` files and
`~/.claude`'s state out of the plan without a hard-coded list. Since nothing moves
before the plan is complete, an unmovable path stops the run with nothing moved, and a dry run
can show the same plan.
Rejected: refusing on a symlink (the user has to move it by hand anyway, then re-run); only
listing leftovers (the mixed config stays in use until someone acts); moving whole folders
that the allowlist opens (a second list of folders, with exceptions for `*.local`, claude and
herdr); finding leftovers after the checkout (a dry run could not show them).
Costs: when `~/.config` itself is a link, the whole link moves, and every other program's
config leaves with it until it is copied back from the backup. A name that git quotes (a
quote, backslash or control character) stops the run before anything moves.
Affects: REPO-034

## D-082 · 2026-12-15 · Agent prohibitions have a mechanical tripwire
Claude Code's global settings deny the Bash commands that break a prohibition an agent works
under (AGENT-017), and a `pre-push` hook refuses a push to `main` from a worktree (REPO-047).
The prohibitions stay in the instructions: the deny rules match command text and catch a slip,
not `sh -c` or a full path to git.
Why: Claude Code runs in mode `auto` (`permissions.defaultMode` in its settings), so nothing
else stops a slip; deny rules hold in every mode, `auto` included.
They are settings, not hooks, so AGENT-004 holds. A push to `main` is wrong only from a
worktree, which a command pattern cannot see; the hook sees it, and holds for every agent.
Rejected: a global PreToolUse hook (AGENT-004); denying `git push … main` (it also stops the
push from `$HOME` the owner asks for); denying `worktree finish --force` (the owner runs it
when wanted).
Costs: a harmless command that only mentions a denied text, such as a `grep` for it, is
denied too.
Affects: AGENT-017, REPO-047

## D-083 · 2026-12-15 · Open agent standards, tested with Claude Code
Agent instructions are `AGENTS.md` files and skills are in the Agent Skills format, so any
agent that supports those standards can read them. Claude Code is the one agent the setup is
tested with: its settings, the skill links in `~/.claude/skills` and the worktree
sessions serve it alone. Skill front matter is checked against the Agent Skills
specification, which Claude Code's lenient parser does not enforce.
Why: the owner wants the instructions and skills to stay usable by other agents, while only
one agent is used and tested day to day. Claude Code read three skills whose `description`
held an unquoted `: `, which a strict YAML parser rejects; only a test catches that.
Rejected: naming Claude Code the only supported agent (it gives up the open formats); a
tracked `~/.config/CLAUDE.md` that imports `AGENTS.md` (DEV-153 proposed it; the owner
declined it).
A skill's steps name tools as their server names them; Claude Code's tool IDs appear only in
`allowed-tools`, which is space-separated as the specification asks, with command prefixes in
its `Bash(<command>:*)` form, since an entry cannot hold a space.
Rejected: dropping `allowed-tools` (the field is experimental, but without it Claude Code asks
before every run of the check).
Costs: `allowed-tools` is written in Claude Code's form; another agent does not pre-approve
its entries, and asks instead. An entry cannot hold `gh issue view`, so the skills pre-approve
no issue read.
Affects: AGENT-001, AGENT-018

## D-084 · 2026-12-15 · Config values speak for themselves; no new rules until something breaks
A config value gets no rule of its own: the config file is its only home, and a reason sits in
a comment beside it. A value gets a rule only when another file, tool or workflow relies on it,
such as the keys tmux and herdr share (MUX-006, MUX-007). No new rule is added until something
breaks that the spec did not cover; that rule then states the contract that broke. Existing
rules may still change or go.
Why: a rule that restates one value, with a test that reads the value back, makes one change
touch the config, the rule and the test, and turns a housekeeping edit (REPO-040) into an issue
with a worktree and a pull request, while proving nothing the config does not show. The spec,
decisions and tests had grown to several times the size of the config they describe.
Rejected: keeping such rules for their tests (a test that reads a value back only catches a
deliberate change); keeping AGENT-014 for the permission mode D-082 relies on (D-082 names the
setting itself); new rules whenever a behavior is wanted (the spec grows faster than anything
breaks).
Costs: a value changed by mistake is caught only in review. A contract nobody wrote down yet
gets its rule only after it breaks once.
Affects: REPO-040

## D-085 · 2026-12-15 · Two routes for a change, chosen when the work starts
A change reaches `main` one of two ways. Direct, the default: committed to `main` in `$HOME`
after `check` exits 0, one change at a time. Pull request: built in a worktree and merged
through a pull request (D-020), for an issue labeled `ci` and for work the user wants done in
parallel. What a worktree can't hold is always direct. The route is chosen when the work
starts and is not a label. Every commit still names an issue (D-018); a small change
names the Housekeeping issue (D-068).
Why: the lane labels (`live`, `worktree`), `ci`, `worktree` issues worked live on request and
housekeeping gave a change four routes with their own rules, and every issue needed a lane
picked by hand and kept in step with its paths. Two facts decide where a change goes: whether
CI must test it first, and whether it runs beside other work. `ci` already records the first;
the second is known only when the work starts. Of D-018's two reasons, only the guard against
agent work nobody asked for must hold, and the hook keeps it on both routes.
Rejected: keeping the lanes and deriving them from the paths (the classification stays, only
automated); an optional issue line on direct commits (the guard would rest on the session
alone).
Costs: nothing records ahead of time which issues may run in parallel; the user decides when
starting one. A direct change is checked by CI only once it is on `main`.
Affects: REPO-019, REPO-022, REPO-023, REPO-026, REPO-040, REPO-046, AGENT-009,
AGENT-012, AGENT-013

## D-086 · 2026-12-15 · macOS on Apple silicon, with the Homebrew the user installed
macOS 26 and later on Apple silicon joins the supported systems; mise locks `macos-arm64` only.
Homebrew is its package manager and must already be installed in `/opt/homebrew`: without it,
`install` stops and prints the command that installs it. Homebrew installs `BREW_PACKAGES` as
the user, never as root. Homebrew's bash is the login shell: `install` adds it to `/etc/shells`
and runs `sudo chsh -s … "$USER"`, so sudo's password stays the only thing it asks for. The
dotfiles' scripts and tests work with macOS's BSD tools as well as with GNU's; no GNU tool
from Homebrew is put first on `PATH` for them. CI tests the install on GitHub's `macos-latest`
runner as the runner user, with the Homebrew its image ships, and runs every test there
(D-088). A script that needs
bash 5 stops with a message naming Homebrew's bash when an older bash runs it.
Why: macOS 26 is the last release for Intel Macs, and D-001 promises only what CI tests; a
second lock platform nobody runs would be one more to keep in step. Homebrew is set up once per
Mac and owns `/opt/homebrew` and the Xcode Command Line Tools; the dotfiles need it, but don't
manage it. macOS ships bash 3.2 and starts zsh, and the shell config is bash; making the
switch in `install` leaves a new Mac ready after one run, as on Linux. Scripts that rely on
GNU tools first on `PATH` break wherever that `PATH` is not set, such as in a non-login shell
or in CI. GitHub's macOS runners run no containers, and Homebrew belongs to one user:
a new user would need its own Homebrew in a prefix Homebrew does not support, which builds
every package from source.
Rejected: Intel Macs (`macos-x64`); installing Homebrew from a pinned installer checked against
a pinned sha256, as mise is (D-060); printing the `chsh` commands for the user to run; GNU
coreutils and sed from Homebrew first on `PATH`; a new CI user with its own Homebrew.
Costs: a new Mac needs Homebrew installed by hand before `install`. The CI image already has
Homebrew and many tools, so the job can miss a package that `BREW_PACKAGES` lacks. Scripts
must avoid the GNU-only options of `sed`, `date`, `stat`, `readlink`, `find`, `touch`, `env`
and `mktemp`, and the GNU-only tools `timeout`, `setsid` and `sha256sum`; the macOS CI job
catches them. It runs the current macOS: once that is newer than macOS 26, nothing tests the
oldest release supported.
Affects: MISE-007, REPO-029, REPO-034, REPO-035, REPO-039

## D-087 · 2026-12-15 · On macOS the shell runs Homebrew's bash, ahead of the system's
`~/.bash_profile` puts `~/.local/bin`, then Homebrew's `bin` and `sbin` first on `PATH` itself,
moving them to the front when they are already there, without `brew shellenv`. Homebrew's
bash-completion is the last place `~/.bashrc` looks for one. The bash dotfiles need bash 5.1 or
newer; on a Mac the shell tests run Homebrew's bash.
Why: macOS's `/etc/profile` runs `path_helper`, which puts the system's folders ahead of an
inherited `PATH`, as in a tmux pane's login shell; `bash` would then be Apple's 3.2. Sorting
the folders in `~/.bash_profile` puts them back in order after it, costs no extra process and
is testable on Linux. Homebrew's bash is the login shell (D-086), and `~/.bashrc` already relies
on bash 5.1's `PROMPT_COMMAND` array.
Rejected: `brew shellenv` (a process per login shell, and variables nothing here reads); bash
dotfiles and tests that stay bash 3.2-safe (more code for a bash that is never the login shell).
Costs: a program that starts macOS's `/bin/bash` 3.2 on `~/.bashrc` gets a broken interactive
setup.
Affects: SHELL-001, SHELL-011

## D-088 · 2026-12-15 · One CI job per supported system installs, then runs every test
CI is one workflow, `ci.yml`, with one job per system of its matrix. Each job installs the
dotfiles on a clean system as a user does, then runs `check --network --slow` in that `$HOME`:
every test on every run, the editor tests (D-035) and the template tests (D-074) among them,
with no condition on the changed paths. It leaves out only, off `main`, REPO-023's tests; no
test exists that CI cannot run (D-071). A test skipped as `live` fails the job (D-021).
The install script pins the mise release that `min_version` names, and a test keeps the two
equal, so CI runs the oldest mise the config allows.
Why: the install jobs already ran `check` in `$HOME`, where the live tests run too, so the
`check` job in a plain clone repeated them with fewer tests. One job per system is one list of
required checks, one place for a new system, and no list of paths that decides what runs: such
a list drifts, and a required check that does not report keeps a pull request pending. Running
everything shows that the editor and the templates work on each supported system, not only on
one Linux runner. Without the mise pin held to `min_version`, nothing would run that version
once the clone job is gone.
Rejected: the editor and template tests only when a change can break them, plus the weekly run
(two path lists to keep right, and a missed path is found up to a week late); keeping the
`check` job in a clone beside the install jobs (two workflows, 8 jobs per pull request); a
`macos-26` job for the oldest macOS supported (the same as `macos-latest` today).
Costs: every pull request waits for the slowest job, which downloads and builds the nvim
plugins, the parsers and a Rust toolchain on each system, and a failure is one long log. CI no
longer runs `check` in a plain clone, the worktree case; each worktree session does. `mise
install` brings the extras too, so CI no longer shows that no tracked file needs one
(MISE-018). Raising `min_version` means a new pin and installer sha256 in `install`.
Affects: REPO-029, REPO-034, REPO-035, MISE-013

## D-089 · 2026-12-16 · A skill only the user starts says so in a Claude Code field
A skill that is a review the user asks for by name sets `disable-model-invocation: true` in its
front matter. Claude Code then offers it as `/<name>` only and keeps its description out of
every session's context.
Why: a description costs context in every session, also in every other project, and an agent
that starts a whole review on its own judgement spends far more.
Rejected: `metadata` (the Agent Skills field for extras: Claude Code does not act on it); a
slash command outside the skills (a second place and format for the same kind of file).
Costs: the field is Claude Code's own. The Agent Skills specification does not say whether an
unknown field is valid, so another agent may ignore it and offer the skill to its model.
Affects: AGENT-019, AGENT-020

## D-090 · 2026-12-16 · A Stop hook runs check after an agent's dotfiles edits
Sessions started in a checkout's `.config` get two Claude Code hooks from the project settings
`.config/.claude/settings.json`. The SessionStart hook records the state of the checkout's
files for the session; the Stop hook runs `check` at the end of a turn, but only when the files
differ from that record, which each stop renews, and from the last state `check` ran on,
whether it passed or failed.
Why: "run `check` after every change" is an instruction an agent can forget; a hook cannot. The
file is project settings, read only by sessions started in that folder, so the user settings
still define no hooks (AGENT-004, D-003), and a worktree session runs its own branch's hook and
`check`. Comparing file contents, not commits, means a commit of checked files starts no second
run. The record per session keeps a session that only reads and talks from running `check`,
whatever state it found the checkout in; remembering a failed state too reports a failure once,
not at every stop while `check` fails. A start after a compaction records nothing, since it can
come in the middle of a turn that already changed files.
Rejected: a hook in the user settings (it would run in every project); `check` at every stop
(it takes about 100 seconds, also after a turn that changed nothing); comparing only with the
last state `check` passed on (while `check` failed, or after Claude Code rewrote its own
settings, every stop of a read-only session ran it); a PostToolUse hook, to run `check` per
edit or to mark the session as changed (one run per edit, and it misses edits made through
Bash); the pre-commit hook (it would also hold up the user's own commits, and says nothing
until the commit); leaving it an instruction.
Costs: the first stop after an edit waits for a whole `check`. A change from outside the
session while it is open (the user, another session, a pull) starts one run at its next stop. A
failing state is reported once; later stops on the same files are silent. A session started in
a subfolder, or outside the checkout, gets no hook.
Affects: AGENT-022, AGENT-023

## D-091 · 2026-12-16 · Every install run brings the machine to the remote's commit
`.config/dotfiles/install` treats a `~/.dotfiles` that is already checked out like a new
machine: it fetches, plans the moves against the remote's commit, moves them into the backup
folder and checks that commit out. A tracked file without changes is not moved, since the
checkout updates it; one with changes, staged or not, is. Commits that only the local clone
holds stop the run after the fetch, before anything moves. The clone's origin is compared with
`$DOTFILES_REPO` as host and path, so the SSH and the HTTPS form of one repository match.
Why: on a machine set up before the script existed, the script refused the clone for its SSH
URL, and with a matching URL it would have left the old commit in place and installed the new
tools against it. The one command should give the same result on every machine. Changed files
can go into the backup folder; commits cannot, and moving a branch off them would hide them in
the reflog.
Rejected: leaving a checked-out tree alone and naming `pull` as the next step (a pull does not
install packages or tools, and stops on files the new commit tracks); keeping unpushed commits
under a backup ref (easy to forget); comparing the URLs as strings (refuses the owner's own
clone).
Costs: running the install on a machine with work in progress moves that work into the backup
folder. A dry run clones the remote again to plan, since it may not fetch into `~/.dotfiles`.
Affects: REPO-034

## D-092 · 2026-12-16 · Claude Code's user directory is ~/.claude
Claude Code keeps its default user directory, `~/.claude`; nothing sets `CLAUDE_CONFIG_DIR`.
The tracked files (`CLAUDE.md`, `settings.json`, the skill links) live there behind the
folder's own allowlist `.gitignore`, and the install leaves a login it finds there in place.
`~/.claude/CLAUDE.md` stays the only entry to the global rules: no `~/.claude/AGENTS.md` link
exists, so they load once.
Why: only a shell that has read `~/.bashrc` sees the variable. Claude Code started any other
way (a desktop launcher, a keybinding, an editor extension) used `~/.claude` and got a second
login without the tracked settings, instructions and skills. Omarchy's agent accounts keep the
main login in `~/.claude` and link their skills there, so on that system the split could not
be avoided.
Rejected: setting the variable for the whole session as well (`environment.d`, the desktop's
own env files: per-system files that REPO-003 keeps untracked, and Omarchy still writes to
`~/.claude`); a symlink `~/.claude` to `~/.config/claude` (the install and git would have to
treat a tracked path behind a link).
Costs: the tracked Claude files no longer sit with the other configs in `~/.config`. A machine
set up before moves its state from `~/.config/claude` by hand, or logs in again.
Affects: AGENT-002, AGENT-003, SHELL-003, REPO-034

## D-093 · 2026-12-18 · Windows Rio reads the tracked config from WSL
On a supported Linux system in WSL2, Rio runs on Windows. It reads the tracked
`~/.config/rio/config.toml` in place: the Windows user environment variable `RIO_CONFIG_HOME`
points at `\\wsl.localhost\<distro>\home\<user>\.config\rio`, set by hand once per machine and
never tracked. The tracked file starts WSL as Windows Rio's shell under `[platform]`.
Why: one file to edit and track, with no copy to go stale. The variable needs no admin rights
and shows in Windows' settings.
Rejected: copying the file to `%LOCALAPPDATA%\rio` in the install script (the copy goes stale,
and the install has no Windows side); a Windows symlink to the WSL file (needs admin rights or
Developer Mode, reads the same path, and is easy to lose without notice).
Costs: Windows Rio may not notice edits until it restarts, and falls back to its defaults when
the WSL path cannot be read.
Affects: TERM-001

## D-094 · 2026-12-18 · Starship draws the prompt; its config names the runtime modules
Starship draws the bash prompt. `~/.config/bash/starship.toml` (found through
`STARSHIP_CONFIG`) keeps the look of the hand-written prompt it replaced and names its modules
in `format` instead of using `$all`: user, host, directory and git branch or commit, then every
module whose default format shows a version except `package`, with their default settings.
The symbols stay Starship's defaults: some are Nerd Font icons, which Rio always has (its
tracked config falls back to the built-in Nerd Font).
Why: Starship finds a project's runtimes by its files and asks the tool on `PATH` for its
version, which mise and uv set per project, so the prompt shows the version actually used, for
every runtime Starship knows (Go included) with no config of its own. Naming the modules keeps
out what the old prompt never showed (git status, command duration, cloud contexts, jobs,
battery); a test asks Starship which modules show a version, so one that a release adds fails
the check until it is named. Inside `~/.config/bash/` the file stays in SHELL's Scope.
Rejected: `$all` (adds the extras, and drops the `@` and `:` between modules); `$all` with
every other module disabled (each module a release adds would appear unasked); a script that
asks `mise current` for the whole repository (Python comes from uv, not mise, and mise also
reports the global tools); the plain-text-symbols preset (87 tables for what Rio renders
anyway); `~/.config/starship.toml` (in no Scope).
Costs: versions show only where the current folder has a project's files (Starship looks in no
parent folder); in a project each prompt runs the runtimes' version commands (about 80 ms for
Python and Node). A terminal without a Nerd Font shows some symbols as boxes.
Affects: SHELL-009
