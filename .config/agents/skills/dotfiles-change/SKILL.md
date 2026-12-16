---
name: dotfiles-change
description: "Steps for changing the dotfiles in ~/.config (the bare repo at ~/.dotfiles), from the Linear issue to the commit and the outcome comment. Use before editing, staging or committing any tracked dotfile, after a mise upgrade, or when asked to commit dotfiles changes."
allowed-tools: Bash(~/.config/dotfiles/check:*) mcp__claude_ai_Linear__get_issue mcp__claude_ai_Linear__list_comments
---

# Changing the dotfiles

The rules are in `~/.config/AGENTS.md`. These are the steps. A change takes one of two routes
(REPO-022): direct, the default, in `$HOME`; or pull request, in the issue's own worktree
(`~/wt/dev-N`, started by the `dotfiles-worktree` skill, with `TMPDIR` set to its own
`/tmp/wt/dev-N`). In a worktree, every path below means that checkout's file, and git is the
checkout's own `git` (AGENT-013).

## Housekeeping: the short path

A housekeeping change (REPO-040; `dotfiles-issue` step 1.0 has the conditions) is an alias, a
typo, a setting no rule names. It always takes the direct route:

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
   set it to In Progress when you start editing (AGENT-010).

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
3. A change in intended behavior, a new or changed rule or decision, or a new tracked file:
   follow [references/spec.md](references/spec.md) before editing anything else.

## 2. After editing

1. Run `~/.config/dotfiles/check` (in a worktree: its own `.config/dotfiles/check`). Fix or
   report every `not ok` and `FAIL` line; `# skip live` in a worktree is fine. `check <spec>`
   (e.g. `agents`) re-checks one Scope; `--network --slow` adds the tests it leaves out.
2. Run the slow checks that apply: when `mise/config.toml`, `mise.lock`, `dev-templates/` or
   `nvim/` changed, follow [references/slow-checks.md](references/slow-checks.md).
3. User-facing usage changed: update the user manual, the help chapters
   `~/.config/dotfiles/doc/dot_0N.txt`. The summary, the supported systems or the install
   command changed: update `~/.github/README.md`, their only home. A step the owner takes by
   hand changed (merging, deploying, worktrees, upgrades): update the maintenance guide,
   `doc/dot_1N.txt`. A changed rule needs no doc change where the docs only link it.

## 3. Committing

Commit only when the user asks. Where you commit depends on the route (REPO-022, REPO-023):

- Direct, in `$HOME`: on `main`, with the `dotfiles` function.
- Pull request, in the issue's worktree (`~/wt/dev-N`): on the issue's branch, with
  that checkout's own `git` (run from its root; the `dotfiles` function would act on `$HOME`).
  The user's request to commit also covers steps 4 to 6: rebase, push and the pull request
  (AGENT-013). Never push to `main` from a worktree, and never merge a pull request: the
  user merges.

1. Stage explicit paths: `dotfiles add <path>...` (in a worktree: `git add <path>...`).
2. `status` and `diff --cached`: only the intended files are staged.
3. Commit message: `<component>: <what changed> (<RULE-IDs>)`, e.g.
   `bash: lazy-load completion (SHELL-011)`, naming every rule implemented or changed.
   Every commit has a line `Closes DEV-N` (finishes the issue from step 1.0) or
   `Part of DEV-N` (advances it) (REPO-020); the `commit-msg` hook rejects it otherwise
   (REPO-021).

Work in `$HOME` ends here; push `main` when the user asks. Work in a worktree goes on with
steps 4 to 7 (rebase, check, push, the pull request, and what follows its merge):
[references/pull-request.md](references/pull-request.md).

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
   (REPO-027), otherwise the user does.
