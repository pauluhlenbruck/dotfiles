---
name: dotfiles-worktree
description: Start a dotfiles issue on the pull request route (Linear team DEV) in its own git worktree at ~/wt/dev-N, herdr workspace and Claude Code session, or finish it after its pull request merges. Use when asked to start, open or spin up work on a DEV issue in parallel or in a worktree, or to clean up, remove or finish a merged issue's worktree.
allowed-tools: mcp__claude_ai_Linear__get_issue, Bash(~/.config/dotfiles/worktree *)
---

# Starting and finishing an issue's worktree

The rules are REPO-022, REPO-023 and REPO-028 in `~/.config/dotfiles/spec/repo.md` and AGENT-012 in
`spec/agents.md`. `~/.config/dotfiles/worktree` does the git, mise and herdr steps; this
skill reads the issue and calls it.

## 0. Connection

Linear is reached through the agent's Linear MCP connection. Without one, stop and ask the
user to connect it. Never skip this step silently.

## 1. Start

1. Get the issue with `get_issue` and `includeRelations` (e.g. `DEV-12`): `gitBranchName`,
   `title`, `status`, and `relations.blockedBy`.
2. Refuse, saying why, unless the issue is open, and for the Housekeeping issue (REPO-040),
   whose changes are always direct. Asking to start an issue in a worktree is asking for the
   pull request route (REPO-022); if its body names a path REPO-022 keeps direct (hooks,
   allowlist, agent or Claude config, mise, Linear or GitHub settings), say that a worktree's
   copy of it never takes effect and ask whether to start it anyway. Refuse too while an issue in `blockedBy` is neither Done nor Canceled (check its status
   with `get_issue`): name it (`DEV-N`, title, status) and say the issue waits for it
   (AGENT-012, D-044).
3. Run `~/.config/dotfiles/worktree start DEV-N '<gitBranchName>' '<title>'`. It needs a
   running herdr session; if it says none answers, ask the user to start herdr, or whether to
   set up only the worktree, with no workspace and no agent: run it again as
   `worktree start --no-agent DEV-N '<gitBranchName>'`.
4. Report what it printed: the worktree path, the workspace and the agent `dev-N`.
   - `waits for an answer`: Claude Code shows a dialog (the first time, whether to trust the
     worktrees of `~/.dotfiles`). Tell the user to answer it in that workspace. Never answer
     it for them, with `herdr agent send-keys` or otherwise.
   - `runs already`: the issue was started before; nothing new was started.

The started session works on the issue with `dotfiles-change`, on its own branch, and
finishes it with a pull request (REPO-023, REPO-024).

## 2. Finish

After the user merges the issue's pull request (agents never merge), from `$HOME`, not from
the issue's own session, which `finish` closes (AGENT-013):

1. Deploy: `dotfiles pull --ff-only` in `$HOME` (the hooks run `mise install`). If it refuses
   because `$HOME`'s `main` has unpushed commits, report that; do not merge or rebase `main`
   yourself.
2. Run `~/.config/dotfiles/check` in `$HOME`. Fix or report every `not ok` and `FAIL` line.
3. Check in Linear that the issue is Done (the merged pull request sets it, REPO-027);
   report it if not, and leave the status alone (AGENT-010).
4. Clean up: `~/.config/dotfiles/worktree finish DEV-N`. It refuses unless GitHub reports
   the pull request merged; it then closes the herdr workspace (and the Claude Code session
   in it), and removes the worktree, its temp folder `/tmp/wt/dev-N` and its branch.
   - `--force` finishes without a merged pull request and drops uncommitted changes in the
     worktree. Use it only when the user asks, e.g. for an abandoned issue.
   - If it fails on uncommitted changes, report them; do not add `--force` yourself.
