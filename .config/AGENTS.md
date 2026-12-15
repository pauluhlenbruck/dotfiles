# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.
- Start sessions that change the dotfiles in `~/.config`: agents load this file only there, not in `$HOME`.

## Dotfiles

### Git
- The dotfiles are a bare git repo at `~/.dotfiles` with `$HOME` as work tree; `~/.config` itself is not a git repository. Use the `dotfiles` function (`~/.config/bash/aliases.bash`) for git on them; in non-interactive shells it is undefined, so use `git --git-dir=$HOME/.dotfiles --work-tree=$HOME`.
- Never `dotfiles add -A`, `add .` or `commit -a`: they sweep in all of `$HOME`. Stage explicit paths only.
- Only tracked files (`dotfiles ls-files`) are in scope.

### Sources of truth
- Tracked files: what is. `~/.config/dotfiles/spec/`: what should be (numbered rules; `spec/README.md` has the format and the index). `~/.config/dotfiles/decisions.md`: why; read it only when a rule links `(→ D-NNN)` or when asked why.
- `~/.github/README.md` and `~/.config/dotfiles/doc/` (`:help dotfiles`; `dot_10.txt` onwards is the maintenance guide): how to use and maintain, for people. Each fact has one home: never copy spec rules into them, link the rule instead (REPO-007).
- Linear, team `DEV`, label `dotfiles`: what is still to do. Never in a tracked file.

### Rules
- Every dotfiles change belongs to a `DEV` issue (AGENT-008); a small change that touches no spec rule and adds no file belongs to the standing Housekeeping issue (REPO-040). Find or propose the issue with the `dotfiles-issue` skill, and create one only after the user agrees. Open work found while working becomes a proposed issue too.
- Change, check and commit with the `dotfiles-change` skill; it ends with the `## Outcome` comment (AGENT-011). Run `~/.config/dotfiles/check` after every change; fix or report every failure.
- A change is committed directly to `main` in `$HOME`, or goes through a pull request when its issue has `ci` or the user asks for parallel work (REPO-022). Start or clean up an issue's worktree with the `dotfiles-worktree` skill.
- Only the user starts the reviews: `/dotfiles-drift` (code against the spec), `/dotfiles-docs` (README and help) and `/dotfiles-trim` (what agents read). Asked for one, tell the user to type it.
- Never set an issue to Done or Canceled (AGENT-010). Never commit with `--no-verify` or `DOTFILES_NO_ISSUE`.
- The spec leads: a change in intended behavior updates the spec rule first. Never edit or delete a spec rule to match the code without the user's explicit approval.
- When code and spec disagree, report it; do not silently fix either side.

## Agent instructions
- Portable global agent instructions live in `~/.config/agents/AGENTS.md`. Edit them there.
- Claude Code's user directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR`). It holds config and state alike; its `.gitignore` is an allowlist and AGENT-003 lists what is tracked. Never track `.claude.json`.
- `~/.config/claude/AGENTS.local.md` holds facts about one machine. It stays untracked; `install` creates it empty.
