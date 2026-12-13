# Maintaining the dotfiles

How the owner changes these dotfiles: issues, commits, branches, upgrades. Using them is in
the [manual](doc/dotfiles.txt) (`:help dotfiles`), and the [README](../../.github/README.md)
is the front page; the rules are in [`spec/`](spec/README.md), the reasons in
[`decisions.md`](decisions.md). In a fork, keep what fits your own way of working and drop the
rest (see [In a fork](#in-a-fork)).

## Issues

Every change belongs to an issue in the Linear team `DEV`, labeled `dotfiles`, and work still
to do lives there too, not in a file.

- Every commit names its issue in a line `Closes DEV-N` or `Part of DEV-N`; the `commit-msg`
  hook in `hooks/` rejects it otherwise. `dotfiles commit --no-verify` skips that for a quick
  manual fix; agents never use it. It also skips the `pre-commit` hook, which runs gitleaks on
  the staged changes and rejects a commit that holds a secret; `check` still scans the whole
  history for secrets, locally and in CI.
- Agents never close an issue: Linear does, when its `Closes DEV-N` commit is pushed to `main`
  or its pull request merges. Pushing an issue's branch or opening a draft pull request sets
  it In Progress. When an agent finishes an issue, it leaves a `## Outcome` comment on it
  saying what was done.
- In Claude Code, the `dotfiles-issue` skill finds or proposes the issue for a change, the
  `dotfiles-change` skill walks through a change up to the commit, and the `dotfiles-drift`
  skill adds a rule-by-rule report of where the files and the spec disagree.

## Lanes

An issue's lane label decides where it is done.

- `live`: committed to `main` in `$HOME`, one at a time. This is for what only `$HOME` can
  read (hooks, the allowlist, agent and Claude Code config, mise) and for settings in Linear
  or GitHub.
- `worktree`: everything else, done on its own branch in `~/wt/<branch>`. When you ask its
  session to commit, it rebases the branch on `origin/main`, runs `check`, pushes the branch
  and opens a pull request.

## Pull requests

GitHub Actions runs `check` on every pull request and every push to `main`; the job summary
names the live-only checks it could not run. It also pipes the branch's install script to `sh`
on clean Ubuntu and Arch containers.

GitHub merges a pull request only when those jobs passed on a branch up to date with `main`:
after another merge, click "Update branch" and wait for them again; if one fails, ask the
issue's session to fix it. You review and merge it (squash); as admin you can still push to
`main`. Then deploy from `$HOME`:

```sh
dotfiles pull --ff-only
~/.config/dotfiles/check
~/.config/dotfiles/worktree finish <branch>
```

Or ask Claude to finish the issue.

## Several issues at once

In Claude Code, ask to start a `worktree` issue (the `dotfiles-worktree` skill), or run
`~/.config/dotfiles/worktree start DEV-N <branch> [<title>]` with Linear's branch name. The
skill refuses an issue while one that blocks it in Linear is still open, and `dotfiles-issue`
proposes those links when it proposes an issue; the script does not look at them.

`start` checks the branch out at `~/wt/<branch>`, opens a herdr workspace `DEV-N <title>`
(under a workspace `dotfiles` on `~/.dotfiles`) and starts Claude Code there on the issue. The
first time, Claude asks whether to trust the worktrees of `~/.dotfiles`; answer it in that
workspace. herdr must be running.

After the pull request merges, `worktree finish <branch>` closes the workspace and removes the
worktree and its branch; `--force` does it without a merged pull request and drops uncommitted
changes.

## Checking a branch

In a worktree or a clone, run that checkout's own `.config/dotfiles/check`: it checks the
checkout's files, prints `live` for the checks only `$HOME` can answer, and then exits 3
instead of 0.

To try a branch before it is merged, run `.config/dotfiles/try nvim` (or `tmux`, `herdr`,
`bash`) in its worktree, with any arguments for the tool after it.

- nvim reads the checkout's config and keeps its own plugins in the checkout (the first start
  downloads them).
- tmux and herdr start their own server `try-<folder>`; stop it with `try tmux kill-server`,
  or `herdr session stop try-<folder>` and `herdr session delete try-<folder>`.
- bash is a login shell whose `HOME` is the checkout, so the `dotfiles` alias, `~/.ssh`, the
  git identity and `~/.bashrc.local` are missing there.

All of them use the live mise. Claude Code can't be tried this way: agent changes take effect
only in `$HOME`, which is why they are `live`.

## Upgrades

- Tools: `mise up`, then `mise lock -g -p linux-x64,linux-arm64` and
  `~/.config/dev-templates/common/check-pins.sh` (update the CI workflow templates if it
  fails). Raise `min_version` in `config.toml` to `mise version` if mise itself changed.
  Commit `mise.lock` and `locks/` (and `config.toml` if it changed) together. If `check` then
  reports stale diagrams (a new d2 renders differently), run `diagrams/render` and commit the
  SVGs.
- GitHub Actions: in a worktree, run
  `jactionlint update --apply .github/workflows/check.yml .config/dev-templates/*/github/workflows/*.yml`,
  then `.config/dev-templates/common/check-pins.sh`. It picks only releases at least 7 days
  old and pins them by commit SHA; CI fails a younger pin. A security fix that cannot wait:
  pin it by hand, end its `uses:` line with `# jactionlint ignore=action-release-cooldown` and
  give the reason in a comment line above; CI reports the comment once the release is 7 days
  old, so remove it then.
- nvim plugins: under an issue of their own, in its worktree, run `.config/dotfiles/try nvim`,
  then `:packupdate`, review the changes and confirm with `:write` (`:quit` discards them).
  Commit `nvim-pack-lock.json`, plus only the config under `.config/nvim/` the new versions
  need. After the merge and the pull in `$HOME`, run `:packupdate ++lockfile` in nvim and
  confirm with `:write` to move the live plugins too.

## Diagrams

Edit a `.d2` source in [`diagrams/`](diagrams/), run `diagrams/render` and commit both files.

## Agent skills

The skills live in [`.config/agents/skills/`](../agents/skills/). A new skill also needs its
symlink in `~/.config/claude/skills/`; that folder's `.gitignore` opens `dotfiles-*` names
only. [`.config/AGENTS.md`](../AGENTS.md) is what agents read when they change the dotfiles.

## In a fork

A fork without Linear keeps working, but the `commit-msg` hook rejects every commit without a
`DEV-N` line. Either commit with `--no-verify`, or delete `hooks/commit-msg` together with the
spec rules that require it (REPO-020, REPO-021, REPO-027) and the issue steps in
`.config/AGENTS.md` and the skills. Keep the other hooks: `pre-commit` keeps secrets out of
commits, and the rest run `mise install` after a pull.

Some rules name the owner's repository `pauluhlenbruck/dotfiles`: the install script's default
clone URL, and REPO-030, whose check reads that repository's GitHub ruleset and fails without
admin access to it. Point them at your fork, or delete the rules you do not want.
