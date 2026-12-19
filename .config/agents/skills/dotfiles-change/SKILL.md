---
name: dotfiles-change
description: "Steps for changing the dotfiles in ~/.config (the bare repo at ~/.dotfiles), from the issue to the commit and the outcome comment. Use before editing, staging or committing any tracked dotfile, after a mise upgrade, or when asked to commit dotfiles changes."
allowed-tools: Bash(~/.config/dotfiles/check:*)
---

# Changing the dotfiles

The rules are in `~/.config/AGENTS.md`. These are the steps. A change takes one of two routes
(REPO-022): direct, the default, in `$HOME`; or pull request, in the issue's own worktree
(`~/wt/issue-N`, started by the `dotfiles-worktree` skill). In a worktree, every path below means that checkout's file, and git is the
checkout's own `git` (AGENT-013).

## Housekeeping: the short path

A housekeeping change (REPO-040; `dotfiles-issue` step 1.0 has the conditions) is an alias, a
typo, a setting no rule names. It always takes the direct route:

1. Name the open `Housekeeping` issue (`dotfiles-issue` step 1.0); with none open, propose
   it. Its status, relations and labels need no attention.
2. Edit in `$HOME`.
3. Fix what `~/.config/dotfiles/check` reports (step 2.1), run the slow checks of step 2.2
   that apply, and update the manual if user-facing usage changed (step 2.3).
4. When the user asks to commit: stage explicit paths, check `diff --cached`, commit on
   `main` in `$HOME` with `<component>: <what changed>` and the line `Part of #N` naming
   the Housekeeping issue, and push `main` (step 3.4). No pull request, no outcome comment,
   never `Closes`.

If the change turns out to need a spec rule or a new file, stop: it is no longer
housekeeping and goes through the full steps below with its own issue.

## 1. Before editing

0. Name the issue (AGENT-008): use the `dotfiles-issue` skill to find the open issue
   that covers the task, or to propose one. Do not edit before the issue is named.

   Then read it (AGENT-008):
   `gh issue view <N> --json number,title,state,labels,body,comments,blockedBy` (from `$HOME`
   with `GIT_DIR=$HOME/.dotfiles` before `gh`). Read its body, its Agent notes, its comments
   and the issues that block it.
   - Blocked: if an issue in `blockedBy` is open, stop and name it; do not start (→ D-044).
   - Route (REPO-022): an issue with the label `ci` (REPO-046), or one the user asks to work
     in parallel, takes the pull request route; in a session in `$HOME`, offer to start it
     with the `dotfiles-worktree` skill and do not edit. Asked to work a `ci` issue directly,
     refuse and say why. Any other issue is direct: work it in `$HOME`, after any other
     direct work there is committed. A change to a path REPO-022 keeps direct is never worked
     in a worktree.
   - Open questions: ask the user every one before editing, and wait for the answers. An open
     question is anything the issue marks as open or says to ask the user about. A note that
     records a decision is followed, not asked about again.
1. Find the rules for the files you will touch: `~/.config/dotfiles/spec/README.md` maps
   Scopes to spec files.
2. A change in intended behavior, a new or changed rule or decision, or a new tracked file:
   follow [references/spec.md](references/spec.md) before editing anything else.

## 2. After editing

1. `~/.config/dotfiles/check`: the Stop hook (AGENT-022) runs it at the end of each turn, so
   run it by hand only where no such hook runs. Fix or
   report every `not ok` and `FAIL` line; `# skip live` in a worktree is fine. `check <spec>`
   (e.g. `agents`) re-checks one Scope; `--network --slow` adds the tests it leaves out.
2. Run the slow checks that apply once, before the push, not after each edit: when
   `mise/config.toml`, `mise.lock`, `dev-templates/` or `nvim/` changed, follow
   [references/slow-checks.md](references/slow-checks.md).
3. User-facing usage changed: update the user manual, the chapters
   `~/.config/dotfiles/doc/dotfiles.txt` lists under it. The summary, the supported systems or the install
   command changed: update `~/.github/README.md`, their only home. A step the owner takes by
   hand changed (merging, deploying, worktrees, upgrades): update the maintenance guide,
   listed there too. A changed rule needs no doc change where the docs only link it.

## 3. Committing

Commit only when the user asks; ask once, for the commit and the push together (AGENT-013).
Where you commit depends on the route (REPO-022, REPO-023):

- Direct, in `$HOME`: on `main`, with the `dotfiles` function. The user's request to commit
  also covers pushing `main` (step 4).
- Pull request, in the issue's worktree (`~/wt/issue-N`): on the issue's branch.
  The user's request to commit also covers steps 4 to 6: rebase, push and the pull request
  (AGENT-013). Never push to `main` from a worktree, and never merge a pull request: the
  user merges.

1. Stage explicit paths: `dotfiles add <path>...`.
2. `status` and `diff --cached`: only the intended files are staged.
3. Commit message: `<component>: <what changed> (<RULE-IDs>)`, e.g.
   `bash: lazy-load completion (SHELL-011)`, naming every rule implemented or changed.
   Every commit has a line `Closes #N` (finishes the issue from step 1.0) or
   `Part of #N` (advances it) (REPO-020); the `commit-msg` hook rejects it otherwise
   (REPO-021).

4. Direct route: push `main` (`dotfiles push`) right after the commit. If the push fails,
   report it; do not rebase, merge or force.

Work in `$HOME` ends here. Work in a worktree goes on with its own steps 4 to 7 (rebase,
check, push, the pull request, and what follows its merge):
[references/pull-request.md](references/pull-request.md).

## 4. Finishing the issue

1. Write the outcome comment (AGENT-011) with `gh issue comment <N> --body-file <file>`: one
   comment on the issue, after the
   closing commit (work in `$HOME`) or when the pull request is opened (work in a
   worktree). Its first line is `## Outcome`; then, short:
   - the commit (`<hash>` on `main`) or the pull request; or `No commit` and
     why (e.g. only settings in GitHub changed);
   - the decision (`D-NNN`, title) and the rules added or changed, marking those the user
     approved;
   - what differs from the issue's description;
   - how it was tested;
   - what later issues need to know (name them).

   Leave out parts that don't apply; for a small issue three lines are enough. A
   `Part of #N` commit gets no outcome comment until the issue's work is finished.
2. Never close the issue (AGENT-010): its `Closes #N` commit closes it when it reaches
   `main` on GitHub. An issue with no commit stays open for the user to close; say so.
