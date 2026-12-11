---
name: dotfiles-change
description: Steps for changing the dotfiles in ~/.config (the bare repo at ~/.dotfiles): Linear issue first, then spec, run the check, the slow checks that apply, stage by explicit path, commit naming rule IDs, outcome comment on the issue. Use before editing, staging or committing any tracked dotfile, after a mise upgrade, or when asked to commit dotfiles changes.
allowed-tools: Bash(~/.config/dotfiles/check *)
---

# Changing the dotfiles

The rules are in `~/.config/AGENTS.md` (spec leads, never bend a rule to the code, drift is
reported). These are the steps. In a non-interactive shell, `dotfiles` is
`/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`.

## 1. Before editing

0. Name the issue (AGENT-008): use the `dotfiles-issue` skill to find the open `DEV` issue
   that covers the task, or to propose one. Do not edit before the issue is named. You may
   set it to In Progress when you start editing; never set an issue to Done or Canceled
   (AGENT-010).
1. Read the subdirectory's own `AGENTS.md`, if it has one.
2. Find the rules for the files you will touch: `~/.config/dotfiles/spec/README.md` maps
   Scopes to spec files.
3. A change in intended behavior: update the spec rule first, with the user's approval when an
   existing rule changes. A new rule gets the next free ID of its Prefix; a reason goes to
   `~/.config/dotfiles/decisions.md` as the next `D-NNN`, linked `(→ D-NNN)`. On a branch,
   count from its base; step 3.4 fixes clashes before the merge (REPO-025).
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
4. Before a pull request merges (`worktree` issues): rebase the branch on `main`, then run
   `check` in the worktree. For each `ids:` failure on an ID the branch added, renumber the
   branch's ID to the next free one on `main`, with every reference to it in the branch
   (spec, `decisions.md`, `Affects:` lines, skills, diagrams), and commit. Never renumber an
   ID that came from `main` (REPO-025). Re-render the diagrams and re-lock `mise.lock` if the
   rebase conflicted there. Run `check` again; then make sure the pull request title names
   the final IDs (REPO-024). When you open the pull request, you may set the issue to In
   Review.

## 4. Finishing the issue

1. Write the outcome comment (AGENT-011): one top-level comment on the issue, after the
   closing commit (`live`, `fresh-machine`) or when the pull request is opened
   (`worktree`). Its first line is `## Outcome`; then, short:
   - the commit (`<hash>` on `main`, pushed or not) or the pull request; or `No commit` and
     why (e.g. only settings in Linear or GitHub changed);
   - the decision (`D-NNN`, title) and the rules added or changed, marking those the user
     approved;
   - what differs from the issue's description;
   - how it was tested;
   - what later issues need to know (name them).

   Leave out parts that don't apply; for a small issue three lines are enough. A
   `Part of DEV-N` commit gets no outcome comment until the issue's work is finished.
2. Leave the status alone: the closing commit or merged pull request sets Done once Linear
   is connected to GitHub, otherwise the user does. Never set Done or Canceled
   (AGENT-010).
