---
name: dotfiles-change
description: "Steps for changing the dotfiles in ~/.config (the bare repo at ~/.dotfiles): Linear issue first, then spec, run the check, the slow checks that apply, stage by explicit path, commit naming rule IDs, outcome comment on the issue. Use before editing, staging or committing any tracked dotfile, after a mise upgrade, or when asked to commit dotfiles changes."
allowed-tools: Bash(~/.config/dotfiles/check:*) mcp__claude_ai_Linear__get_issue mcp__claude_ai_Linear__list_comments
---

# Changing the dotfiles

The rules are in `~/.config/AGENTS.md` (spec leads, never bend a rule to the code, drift is
reported). These are the steps. In a non-interactive shell, `dotfiles` is
`git --git-dir=$HOME/.dotfiles --work-tree=$HOME`. A change takes one of two routes
(REPO-022): direct, the default, in `$HOME`; or pull request, in the issue's own worktree
(`~/wt/dev-N`, started by the `dotfiles-worktree` skill, with `TMPDIR` set to its own
`/tmp/wt/dev-N`). In a worktree, every path below means that checkout's file, and git is the
checkout's own `git` (AGENT-013).

## Housekeeping: the short path

A housekeeping change (REPO-040) changes nothing in `spec/` or `decisions.md`, adds no tracked
file, and leaves `.config/dotfiles/install` and `.github/**` alone: an alias, a typo, a
setting no rule names. It always takes the direct route:

1. Name the open `Housekeeping` issue (`dotfiles-issue` step 1.0); with none open, propose
   it. Its status, relations and labels need no attention.
2. Read the subdirectory's own `AGENTS.md`, if it has one. Edit in `$HOME`.
3. Run `~/.config/dotfiles/check` until it exits 0, the slow checks of step 2.2 that apply,
   and update the manual if user-facing usage changed (step 2.3).
4. When the user asks to commit: stage explicit paths, check `diff --cached`, commit on
   `main` in `$HOME` with `<component>: <what changed>` and the line `Part of DEV-N` naming
   the Housekeeping issue. No pull request, no outcome comment, never `Closes`.

If the change turns out to need a spec rule or a new file, stop: it is no longer
housekeeping and goes through the full steps below with its own issue.

## 1. Before editing

0. Name the issue (AGENT-008): use the `dotfiles-issue` skill to find the open `DEV` issue
   that covers the task, or to propose one. Do not edit before the issue is named. You may
   set it to In Progress when you start editing; never set an issue to Done or Canceled
   (AGENT-010).

   Then read it (AGENT-008): `get_issue` with `includeRelations`, and `list_comments`. Read
   its body, its Agent notes and its relations.
   - Blocked: if an issue in `blockedBy` is neither Done nor Canceled, stop and name it; do
     not start (→ D-044).
   - Route (REPO-022): an issue with the label `ci` (REPO-046), or one the user asks to work
     in parallel, takes the pull request route; in a session in `$HOME`, offer to start it
     with the `dotfiles-worktree` skill and do not edit. Asked to work a `ci` issue directly,
     refuse and say why. Any other issue is direct: work it in `$HOME`, after any other
     direct work there is committed. A change to a path REPO-022 keeps direct is never worked
     in a worktree.
   - Open questions: ask the user every one before editing, and wait for the answers. An open
     question is anything the issue marks as open or says to ask the user about. A note that
     records a decision is followed, not asked about again.
1. Read the subdirectory's own `AGENTS.md`, if it has one.
2. Find the rules for the files you will touch: `~/.config/dotfiles/spec/README.md` maps
   Scopes to spec files.
3. A change in intended behavior: update the spec rule first, with the user's approval when an
   existing rule changes. A new rule only where the Format in `spec/README.md` allows one (a
   config value without a contract has none); it gets the next free ID of its Prefix. A reason goes to
   `~/.config/dotfiles/decisions.md`, linked `(→ D-NNN)`, only when its header's bar is met:
   a changed decision rewrites its own entry, a new one takes the next `D-NNN`, and one taken
   over whole becomes a tombstone (→ D-066). On a branch, count from its base; step 3.4 fixes
   clashes before the merge (REPO-025).

   A new or changed rule that can be checked mechanically gets its check as a bats test in
   `~/.config/dotfiles/tests/<spec>.bats`, tagged and named with its rule ID, as `spec/README.md`
   (Format), REPO-042, REPO-043 and D-071 say; a test that needs the live system calls
   `require_live`. A rule only the drift review can judge, such as what a skill says, gets no
   test. When a changed rule's tests no longer fit its wording, change them with it. Break the
   rule once on purpose and see the test fail.
4. A new tracked file must fall in a Scope (extend one, or add a spec file and its row in
   `spec/README.md`), be portable, and hold no secrets (REPO-003, REPO-004, REPO-005). If
   the allowlist `~/.config/dotfiles/gitignore` does not open its place yet, open it there:
   a whole folder only if nothing but the dotfiles writes to it, under a block comment
   (REPO-016, REPO-018).

## 2. After editing

1. Run `~/.config/dotfiles/check` (in a worktree: its own `.config/dotfiles/check`). It runs
   the bats tests with bats' output and ends with `check: all clear` or `check: failed`. Fix or
   report every `not ok` line and every `FAIL` line (a bats warning). In a worktree the tests
   only `$HOME` can run show as `ok ... # skip live` and do not fail the check (REPO-043). To
   re-check one Scope after a fix, `check <spec>` (e.g. `agents`) runs only `tests/<spec>.bats`.
   It leaves out the tests tagged `network` or `slow` and says how many; `--network --slow`
   runs them too (REPO-010).
2. Run the slow checks that apply:
   - `mise/config.toml` or `mise.lock` changed: `mise install`, then
     `mise lock -g -p linux-x64,linux-arm64,macos-arm64` twice; the second run leaves
     `mise.lock` unchanged (MISE-007). Raise `min_version` to `mise version` when `mise lock`
     ran on a newer mise or the change relies on a newer feature, and pin the same version and
     its installer's sha256 in `.config/dotfiles/install` (MISE-013). Run
     `~/.config/dev-templates/common/check-pins.sh`. Upgrade with plain `mise up`, never
     `--bump`.
   - `dev-templates/` changed: `check --network --slow templates`, which sets up throwaway
     projects with the real tools and runs their `scripts/check` (TMPL-002, TMPL-004, D-074);
     see "Testing changes here" in `~/.config/dev-templates/AGENTS.md`.
   - `nvim/` changed: `check --network --slow editor`, whose tests start the checkout's Neovim
     and install its plugins on the first run (NVIM-007, D-035); for plugin, LSP or treesitter
     changes also `:checkhealth`.
3. User-facing usage changed: update the user manual, the help chapters
   `~/.config/dotfiles/doc/dot_0N.txt`. The summary, the supported systems or the install
   command changed: update `~/.github/README.md`, their only home. A step the owner takes by
   hand changed (merging, deploying, worktrees, upgrades): update the maintenance guide,
   `doc/dot_1N.txt`. A changed rule needs no doc change when the docs only link it: they say
   what to do and link the rule, never restate it (REPO-007, REPO-036).

## 3. Committing

Commit only when the user asks. Where you commit depends on the route (REPO-022, REPO-023):

- Direct, in `$HOME`: on `main`, with the `dotfiles` function.
- Pull request, in the issue's worktree (`~/wt/dev-N`): on the issue's branch, with
  that checkout's own `git` (run from its root; the `dotfiles` function would act on `$HOME`).
  The user's request to commit also covers steps 4 to 6: rebase, push and the pull request
  (AGENT-013). Never push to `main` from a worktree, and never merge a pull request: the
  user merges.

1. Stage explicit paths: `dotfiles add <path>...` (in a worktree: `git add <path>...`). Never
   `add -A`, `add .` or `commit -a`.
2. `status` and `diff --cached`: only the intended files are staged.
3. Commit message: `<component>: <what changed> (<RULE-IDs>)`, e.g.
   `bash: lazy-load completion (SHELL-011)`, naming every rule implemented or changed.
   Every commit has a line `Closes DEV-N` (finishes the issue from step 1.0) or
   `Part of DEV-N` (advances it) (REPO-020); the `commit-msg` hook rejects it otherwise
   (REPO-021). Never pass `--no-verify` or set `DOTFILES_NO_ISSUE`: Claude Code's settings
   deny both (AGENT-017), and the escape is the user's (REPO-020).

Work in `$HOME` ends here; push `main` when the user asks. Work in a worktree goes on:

4. Rebase and check: `git fetch origin`, `git rebase origin/main`, then run the worktree's
   own `.config/dotfiles/check` (`# skip live` and left-out tests are fine). For each failure
   of a `REPO-009` ID test on an ID the branch added, renumber the branch's ID to the next
   free one on `origin/main`, with every reference to it in the branch (spec, `decisions.md`,
   `Affects:` lines, skills), and commit. Never renumber an ID that came from `main`
   (REPO-025). Re-lock `mise.lock` if the rebase conflicted there.
   Run `check` again until nothing fails.
5. Push the branch: `git push -u origin <branch>` (force-with-lease after a rebase of an
   already pushed branch).
6. Open the pull request: `gh pr create --base main --title '<title>' --body-file <file>`.
   The title is the commit format with the final IDs (REPO-024); the body says in a few
   lines what changed and ends with `Closes DEV-N` (plus any attribution line your
   instructions require). Name other issues in it only on purpose: Linear links every issue
   a pull request names. Set the issue to In Review (AGENT-010), and give the user the pull
   request's URL.
7. After the user merges it: the deploy and cleanup are steps of the `dotfiles-worktree`
   skill (pull in `$HOME`, `check`, `worktree finish`). This session runs in the workspace
   that `finish` closes, so they run from `$HOME`, not from here.

## 4. Finishing the issue

1. Write the outcome comment (AGENT-011): one top-level comment on the issue, after the
   closing commit (work in `$HOME`) or when the pull request is opened (work in a
   worktree). Its first line is `## Outcome`; then, short:
   - the commit (`<hash>` on `main`, pushed or not) or the pull request; or `No commit` and
     why (e.g. only settings in Linear or GitHub changed);
   - the decision (`D-NNN`, title) and the rules added or changed, marking those the user
     approved;
   - what differs from the issue's description;
   - how it was tested;
   - what later issues need to know (name them).

   Leave out parts that don't apply; for a small issue three lines are enough. A
   `Part of DEV-N` commit gets no outcome comment until the issue's work is finished.
2. Leave the status alone: the closing commit on `main` or the merged pull request sets Done
   (REPO-027), otherwise the user does. Never set Done or Canceled (AGENT-010).
