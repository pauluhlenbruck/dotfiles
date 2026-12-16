---
name: dotfiles-worktree
description: Start a dotfiles issue on the pull request route in its own git worktree at ~/wt/issue-N, herdr workspace and Claude Code session, or finish it after its pull request merges. Use when asked to start, open or spin up work on a dotfiles issue in parallel or in a worktree, or to clean up, remove or finish a merged issue's worktree.
allowed-tools: Bash(~/.config/dotfiles/worktree:*)
---

# Starting and finishing an issue's worktree

## 0. Access

The issue is read with `gh`, from `$HOME` as `GIT_DIR=$HOME/.dotfiles gh issue ...`. If `gh` is
missing or not logged in, stop and ask the user.

## 1. Start

1. Get the issue: `gh issue view <N> --json number,title,state,body,blockedBy`.
2. Refuse, saying why, unless the issue is open, and for the Housekeeping issue (REPO-040),
   whose changes are always direct. Asking to start an issue in a worktree is asking for the
   pull request route (REPO-022); if its body names a path REPO-022 keeps direct (hooks,
   allowlist, agent or Claude config, mise, GitHub settings), say that a worktree's
   copy of it never takes effect and ask whether to start it anyway. Refuse too while an
   issue in `blockedBy` is open: name it (`#N`, title) and say the issue waits for it
   (AGENT-012, D-044).
3. Run `~/.config/dotfiles/worktree start <N> '<title>'`, with the bare number. It needs a
   running herdr session; if it says none answers, ask the user to start herdr, or whether to
   set up only the worktree, with no workspace and no agent: run it again as
   `worktree start --no-agent <N>`.
4. Report what it printed: the worktree path, the workspace and the agent `issue-N`.
   - `waits for an answer`: Claude Code shows a dialog (the first time, whether to trust the
     worktrees of `~/.dotfiles`). Tell the user to answer it in that workspace. Never answer
     it for them, with `herdr agent send-keys` or otherwise.
   - `runs already`: the issue was started before; nothing new was started.

## 2. Finish

After the user merges the issue's pull request (agents never merge), from `$HOME`, not from
the issue's own session, which `finish` closes (AGENT-013):

1. Deploy: `dotfiles pull --ff-only` in `$HOME` (the hooks run `mise install`). If it refuses
   because `$HOME`'s `main` has unpushed commits, report that; do not merge or rebase `main`
   yourself.
2. Run `~/.config/dotfiles/check` in `$HOME`; fix or report what fails.
3. Check that the issue is closed (`gh issue view <N> --json state`; the merged pull request
   closes it); report it if not, and do not close it yourself (AGENT-010).
4. Clean up: `~/.config/dotfiles/worktree finish <N>`. It refuses unless GitHub reports
   the pull request merged.
   - `--force` finishes without a merged pull request and drops uncommitted changes in the
     worktree. Use it only when the user asks, e.g. for an abandoned issue.
   - If it fails on uncommitted changes, report them; do not add `--force` yourself.
