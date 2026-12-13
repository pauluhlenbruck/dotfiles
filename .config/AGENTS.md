# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.
- Start sessions that change the dotfiles in `~/.config`: agents load this file only there, not in `$HOME`.

## Dotfiles workflow

### Git
- This config is version-controlled with a bare git repo at `~/.dotfiles` (work tree: `$HOME`). `~/.config` itself is not a git repository.
- Use the `dotfiles` function (defined in `~/.config/bash/aliases.bash`) for all git operations on the dotfiles: `/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`. For example, `dotfiles status`, `dotfiles add <file>`, `dotfiles commit`. `dotfiles help` opens the manual instead of git's help. In non-interactive shells the function is undefined: use the full command.
- Never `dotfiles add -A`, `dotfiles add .` or `dotfiles commit -a`: they would sweep in all of `$HOME`. Stage explicit paths only.
- A `worktree` issue is worked and committed in its own worktree (`~/wt/<gitBranchName>`) with that checkout's own `git`, on the issue's branch; `live` issues are committed to `main` in `$HOME` (REPO-023). In a worktree, the user's request to commit also covers the rebase, `check`, pushing the branch and opening its pull request; never push to `main` from a worktree, and never merge a pull request (AGENT-013).
- Only tracked files (`dotfiles ls-files`) are in scope. Before tracking a new file, check that it is portable and holds no secrets (REPO-003, REPO-004, REPO-005).

### Sources of truth
- Code (the tracked files): what is.
- `~/.config/dotfiles/spec/`: what should be. Numbered rules (`PREFIX-NNN`), no rationale; `spec/README.md` has the format and the index of scopes.
- `~/.config/dotfiles/decisions.md`: why. Read it only when a rule links `(→ D-NNN)` or when asked why.
- `~/.github/README.md`: the front page (summary, supported systems, install command, links). `~/.config/dotfiles/doc/` (`:help dotfiles`, the user manual chapters `dot_01.txt` to `dot_07.txt`): how to use. Both user-facing only; never copy spec rules into them.
- The maintenance guide, Neovim help chapters `~/.config/dotfiles/doc/dot_10.txt` onwards (`:help dotfiles-maintaining`): how to maintain (issues, lanes, worktrees, pull requests, upgrades). Never copy spec rules into it either (REPO-036).
- `~/.config/dotfiles/diagrams/`: how it fits together, for people. D2 sources (`*.d2`) with their rendered SVGs; edit a source, then run `diagrams/render` (REPO-015). Where a diagram and the spec disagree, the spec holds.
- Linear, team `DEV`, label `dotfiles`: what is still to do (REPO-019). Never in a tracked file.

### Open work
- Every dotfiles change belongs to a `DEV` issue (AGENT-008). Open work found while working becomes a proposed issue too. Create an issue only after the user agrees.
- To find or propose the issue, use the `dotfiles-issue` skill: it has the steps (Linear connection, duplicates, labels, body).
- A spec Prefix without a matching label in `DEV` is drift: report it.
- To start a `worktree` issue in its own worktree, herdr workspace and Claude Code session, or to clean it up after its pull request merges, use the `dotfiles-worktree` skill (REPO-028, AGENT-012).
- Never set an issue to Done or Canceled: its closing commit or pull request does that, or the user (AGENT-010). You may set In Progress when you start editing and In Review when you open its pull request.
- When the work on an issue is finished, write a top-level `## Outcome` comment on it (AGENT-011); the `dotfiles-change` skill has its shape.

### Rules for changes
- The spec leads: a change in intended behavior updates the spec rule first, then the code.
- Never edit or delete a spec rule to make it match the code without the user's explicit approval.
- A new tracked file must fall in a spec Scope: extend a Scope or add a spec file (and its row in `spec/README.md`). If the allowlist `~/.config/dotfiles/gitignore` does not open its place yet, open it there under a block comment (REPO-016, REPO-018).
- Spec rules are present tense, testable, and free of rationale. Rationale goes to `decisions.md` and is linked from the rule. Rule and decision IDs are never renumbered or reused once on `main`; a branch renumbers its own clashing IDs before the merge (REPO-025).
- Commit messages name the rule IDs they implement or change, e.g. `bash: lazy-load completion (SHELL-011)`.
- Every commit message has a line `Closes DEV-N` (finishes the issue) or `Part of DEV-N` (advances it) (REPO-020); the `commit-msg` hook rejects it otherwise (REPO-021). Never bypass the hook with `--no-verify`: that escape is the user's.
- Update the user manual, `~/.config/dotfiles/doc/dot_01.txt` to `dot_07.txt`, when user-facing usage changes (the README too when the summary, the supported systems or the install command change), and the maintenance guide, `doc/dot_10.txt` onwards, when the maintenance workflow changes (REPO-036).

### Checks
- Before changing, staging or committing tracked dotfiles, use the `dotfiles-change` skill: it has the steps (spec first, checks, slow checks, staging, commit).
- After every change and before committing, run `~/.config/dotfiles/check` (`check <spec>` re-runs one spec file's `Check:` lines). It checks scope coverage, rule IDs and decision links, and runs every `Check:` line in the spec (formatters, linters, clean-shell tests). Every failure must be fixed or reported to the user. Tools come from mise; shells started by agents get them through mise's shims.
- Some checks are too slow or stateful for the script (mise lock, dev-templates, `:checkhealth`); the `dotfiles-change` skill says when each applies.

### Drift
- When code and spec disagree, report it; do not silently fix either side.
- Spec ahead of code = work to do. Code ahead of spec = propose a rule or removal. Conflict = ask which is right.
- For a full report, use the `dotfiles-drift` skill.

## Agent instructions

- Portable global agent instructions live in `~/.config/agents/AGENTS.md`, for any agent. Edit them there.
- Claude Code's user directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR`, https://code.claude.com/docs/en/claude-directory#directory-locations). It holds config and state alike (credentials, history, transcripts, plugins, `.claude.json`); AGENT-003 lists what is tracked.
- `~/.config/claude/.gitignore` is an allowlist (`*`, then `!` entries). To track another file there, add a `!` entry first, check that it is portable and holds no secrets, and update AGENT-003. `.claude.json` mixes per-machine state, account details and caches with config: never track it.
- `~/.config/claude/AGENTS.local.md` holds facts about one machine. It is deliberately untracked, must stay that way, and is optional: it may not exist on every machine.
