# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.
- Start sessions that change the dotfiles in `~/.config`: agents load this file only there, not in `$HOME`.

## Dotfiles workflow

### Git
- This config is version-controlled with a bare git repo at `~/.dotfiles` (work tree: `$HOME`). `~/.config` itself is not a git repository.
- Use the `dotfiles` alias (defined in `~/.config/bash/aliases.bash`) for all git operations on the dotfiles: `/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`. For example, `dotfiles status`, `dotfiles add <file>`, `dotfiles commit`. In non-interactive shells the alias is undefined: use the full command.
- Never `dotfiles add -A`, `dotfiles add .` or `dotfiles commit -a`: they would sweep in all of `$HOME`. Stage explicit paths only.
- Only tracked files (`dotfiles ls-files`) are in scope. Before tracking a new file, check that it is portable and holds no secrets (REPO-003, REPO-004, REPO-005).

### Sources of truth
- Code (the tracked files): what is.
- `~/.config/dotfiles/spec/`: what should be. Numbered rules (`PREFIX-NNN`), no rationale; `spec/README.md` has the format and the index of scopes.
- `~/.config/dotfiles/decisions.md`: why. Read it only when a rule links `(→ D-NNN)` or when asked why.
- `~/.github/README.md`: how to use. User-facing only; never copy spec rules into it.

### Rules for changes
- The spec leads: a change in intended behavior updates the spec rule first, then the code.
- Never edit or delete a spec rule to make it match the code without the user's explicit approval.
- A new tracked file must fall in a spec Scope: extend a Scope or add a spec file (and its row in `spec/README.md`).
- Spec rules are present tense, testable, and free of rationale. Rationale goes to `decisions.md` and is linked from the rule. Rule and decision IDs are never renumbered or reused.
- Commit messages name the rule IDs they implement or change, e.g. `bash: lazy-load completion (SHELL-011)`.
- Update the README when user-facing usage changes, including its tracked-files table (REPO-011).

### Checks
- After every change and before committing, run `~/.config/dotfiles/drift-check.sh`. It checks scope coverage, rule IDs and decision links, and runs every `Check:` line in the spec (formatters, linters, clean-shell tests). Every failure must be fixed or reported to the user. Tools come from mise; shells started by agents get them through mise's shims.
- Two checks are too slow or stateful for the script; run them when they apply:
  - `mise/config.toml` or `mise.lock` changed: `mise install`, then `mise lock -g -p linux-x64,linux-arm64` twice (the second run must leave `mise.lock` unchanged; MISE-007). Raise `min_version` to `mise version` when `mise lock` ran on a newer mise or a change relies on a newer feature. Upgrade with plain `mise up`, never `--bump`.
  - `dev-templates/` changed: see `dev-templates/AGENTS.md` ("Testing changes here"): run the language's `setup-project.sh` in a throwaway project, then `scripts/check` there (TMPL-002, TMPL-004).
- `nvim/` plugin, LSP or treesitter changes: also `:checkhealth`.

### Drift
- When code and spec disagree, report it; do not silently fix either side.
- Spec ahead of code = work to do. Code ahead of spec = propose a rule or removal. Conflict = ask which is right.
- For a full report, use the `dotfiles-drift` skill.

## Agent instructions

- Portable global agent instructions live in `~/.config/agents/AGENTS.md`, for any agent. Edit them there.
- Claude Code's user directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR`, https://code.claude.com/docs/en/claude-directory#directory-locations). It holds config and state alike (credentials, history, transcripts, plugins, `.claude.json`); AGENT-003 lists what is tracked.
- `~/.config/claude/.gitignore` is an allowlist (`*`, then `!` entries). To track another file there, add a `!` entry first, check that it is portable and holds no secrets, and update AGENT-003. `.claude.json` mixes per-machine state, account details and caches with config: never track it.
- `~/.config/claude/AGENTS.local.md` holds facts about one machine. It is deliberately untracked, must stay that way, and is optional: it may not exist on every machine.
