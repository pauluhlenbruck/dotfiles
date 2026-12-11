---
name: dotfiles-change
description: Steps for changing the dotfiles in ~/.config (the bare repo at ~/.dotfiles): Linear issue first, then spec, run the check, the slow checks that apply, stage by explicit path, commit naming rule IDs. Use before editing, staging or committing any tracked dotfile, after a mise upgrade, or when asked to commit dotfiles changes.
allowed-tools: Bash(~/.config/dotfiles/check *)
---

# Changing the dotfiles

The rules are in `~/.config/AGENTS.md` (spec leads, never bend a rule to the code, drift is
reported). These are the steps. In a non-interactive shell, `dotfiles` is
`/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`.

## 1. Before editing

0. Name the issue (AGENT-008). List the open `dotfiles` issues in Linear team `DEV` and pick
   the one that covers the task. If none does, propose one (short title, labels `dotfiles`
   plus the lowercase Prefix of each spec file it concerns) and create it only after the user
   agrees. Without a Linear connection, stop and ask the user to connect it.
1. Read the subdirectory's own `AGENTS.md`, if it has one.
2. Find the rules for the files you will touch: `~/.config/dotfiles/spec/README.md` maps
   Scopes to spec files.
3. A change in intended behavior: update the spec rule first, with the user's approval when an
   existing rule changes. A new rule gets the next free ID of its Prefix; a reason goes to
   `~/.config/dotfiles/decisions.md` as the next `D-NNN`, linked `(→ D-NNN)`.
4. A new tracked file must fall in a Scope (extend one, or add a spec file and its row in
   `spec/README.md`), be portable, and hold no secrets (REPO-003, REPO-004, REPO-005). If
   the allowlist `~/.config/dotfiles/gitignore` does not open its place yet, open it there:
   a whole folder only if nothing but the dotfiles writes to it, under a block comment
   (REPO-016, REPO-018).

## 2. After editing

1. Run `~/.config/dotfiles/check`. Fix or report every `FAIL`. To re-check one Scope after a
   fix, `~/.config/dotfiles/check <spec>` (e.g. `agents`) runs only that spec file's
   `Check:` lines.
2. Run the slow checks that apply:
   - `mise/config.toml` or `mise.lock` changed: `mise install`, then
     `mise lock -g -p linux-x64,linux-arm64` twice; the second run leaves `mise.lock`
     unchanged (MISE-007). Raise `min_version` to `mise version` when `mise lock` ran on a
     newer mise or the change relies on a newer feature. Run
     `~/.config/dev-templates/common/check-pins.sh`. Upgrade with plain `mise up`, never
     `--bump`.
   - `dev-templates/` changed: follow "Testing changes here" in
     `~/.config/dev-templates/AGENTS.md` (setup in a throwaway project, then `scripts/check`
     there; TMPL-002, TMPL-004).
   - `nvim/` plugin, LSP or treesitter changes: `:checkhealth`.
3. User-facing usage changed: update `~/.github/README.md`.

## 3. Committing

Commit only when the user asks.

1. Stage explicit paths: `dotfiles add <path>...`. Never `add -A`, `add .` or `commit -a`.
2. `dotfiles status` and `dotfiles diff --cached`: only the intended files are staged.
3. Commit message: `<component>: <what changed> (<RULE-IDs>)`, e.g.
   `bash: lazy-load completion (SHELL-011)`, naming every rule implemented or changed.
   Every commit has a line `Closes DEV-N` (finishes the issue from step 1.0) or
   `Part of DEV-N` (advances it) (REPO-020); the `commit-msg` hook rejects it otherwise
   (REPO-021). Never pass `--no-verify`: that escape is the user's.
