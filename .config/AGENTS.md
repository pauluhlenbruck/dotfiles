# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.

## Dotfiles

### Git
- The dotfiles are a bare git repo at `~/.dotfiles` with `$HOME` as work tree; `~/.config` itself is not a git repository. Use the `dotfiles` function (`~/.config/bash/aliases.bash`) for git on them; in non-interactive shells it is undefined, so use `git --git-dir=$HOME/.dotfiles --work-tree=$HOME`.
- Never `dotfiles add -A`, `add .` or `commit -a`: they sweep in all of `$HOME`. Stage explicit paths only.
- Only tracked files (`dotfiles ls-files`) are in scope.

### Sources of truth
- Tracked files: what is. `~/.config/dotfiles/spec/`: what should be (numbered rules; `spec/README.md` has the format and the index). `~/.config/dotfiles/decisions.md`: why; read it only when a rule links `(→ D-NNN)` or when asked why.
- `~/.github/README.md` and `~/.config/dotfiles/doc/`: how to use and maintain, for people. Each fact has one home: never copy spec rules into them, link the rule instead (REPO-007).
- Linear, team `DEV`, label `dotfiles`: what is still to do. Never in a tracked file.

### Rules
- Every dotfiles change belongs to a `DEV` issue (AGENT-008), a housekeeping change to the Housekeeping issue (REPO-040). Find or propose it with the `dotfiles-issue` skill; create one only after the user agrees. Open work found while working becomes a proposed issue too.
- Change, check and commit with the `dotfiles-change` skill.
- Start or clean up an issue's worktree (the pull request route, REPO-022) with the `dotfiles-worktree` skill.
- Only the user starts the reviews: `/dotfiles-drift` (code against the spec), `/dotfiles-docs` (README and help) and `/dotfiles-trim` (what agents read). Asked for one, tell the user to type it.
- Never set an issue to Done or Canceled (AGENT-010). Never commit with `--no-verify` or `DOTFILES_NO_ISSUE`.
- The spec leads: a change in intended behavior updates the spec rule first. Never edit or delete a spec rule to match the code without the user's explicit approval.
- When code and spec disagree, report it; do not silently fix either side.

## Agent instructions
- Portable global instructions: `~/.config/agents/AGENTS.md`. Facts about one machine: the untracked `~/.config/claude/AGENTS.local.md`.
