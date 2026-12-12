# dotfiles

Portable configs for any Linux or Unix machine (today an Ubuntu server, Ubuntu on WSL and
Omarchy), for Python, Rust and TypeScript work in Neovim, terminal multiplexers and coding
agents. A bare git repo at `~/.dotfiles` tracks them in place in `$HOME`; mise installs the
tools. Machine-specific configs stay untracked.

## Installation

### Prerequisites

mise installs everything else. These must come from the system package manager: git and curl
(to fetch the repo and mise), a C toolchain with headers (tree-sitter parsers, crates that
build C code such as `openssl-sys`) and make (nvim's telescope-fzf-native).

```sh
sudo apt install git curl build-essential libssl-dev pkg-config   # Ubuntu
sudo pacman -S --needed git curl base-devel openssl               # Arch / Omarchy
```

Install them before the first nvim start: plugin builds run only on install.

### New machine

```sh
git clone --bare https://github.com/pauluhlenbruck/dotfiles.git "$HOME/.dotfiles"
alias dotfiles='/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME'
dotfiles config core.excludesFile '~/.config/dotfiles/gitignore'  # allowlist of what may be tracked
dotfiles config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'  # bare clones lack it
dotfiles config core.hooksPath '~/.config/dotfiles/hooks'  # mise install after pull, commit-msg check
dotfiles checkout
```

`checkout` refuses to overwrite existing files and lists them (on a fresh Ubuntu, at least
`.bashrc`; on Omarchy also `.bash_profile`: check it for anything worth keeping). Move
each aside, then run `dotfiles checkout` again:

```sh
mkdir -p ~/.dotfiles-backup && mv ~/.bashrc ~/.dotfiles-backup/
```

On Omarchy, check whether `~/.config/mise/config.toml` holds anything worth keeping before
moving it aside: the tracked one replaces it.

Move an existing `~/.gitconfig` aside too (git would read it before `~/.config/git/config`),
and put this machine's identity and credential helpers in the untracked
`~/.config/git/config.local`:

```sh
mv ~/.gitconfig ~/.gitconfig.pre-dotfiles
git config --file ~/.config/git/config.local user.name "..."
git config --file ~/.config/git/config.local user.email "..."
```

Then install mise and every tool at its locked version, and start a new shell:

```sh
sh ~/.config/mise/bootstrap.sh
exec bash -l
```

Check:

```sh
mise doctor          # no problems reported
mise ls              # every tool installed, none missing
nvim                 # first start installs plugins and tree-sitter parsers; :checkhealth
```

Start Claude Code only from a shell that has read the new `.bashrc` (`echo "$CLAUDE_CONFIG_DIR"`
prints `~/.config/claude`). On a machine that already used Claude Code, first move its
state, with no Claude session running (keep the tracked `CLAUDE.md` and `settings.json`
from checkout, or compare them with the old ones):

```sh
cp -an ~/.claude/. ~/.config/claude/ && rm -rf ~/.claude
mv ~/.claude.json ~/.config/claude/.claude.json
```

Claude Code comes from mise. Remove a native install (`~/.local/bin/claude`,
`~/.local/share/claude`) so it does not shadow mise's.

No Python or Rust toolchain is installed here: uv installs each project's pinned Python on
first use, and in a repo with `rust-toolchain.toml`, `mise install` installs rustup (the first
time) and that toolchain. A new Rust project starts with
`mise exec rust@stable -- cargo new <name>`; then run `dev-templates/rust/setup-project.sh`.

## Upgrading

| What | How |
| --- | --- |
| git, curl, make, C toolchain | The system package manager |
| mise | Updates itself, or `mise self-update` |
| Every other user-level tool | `mise up` (see [Day to day](#day-to-day)) |
| rustup | Updates itself during toolchain installs, or `rustup self update` |
| A project's Python or Rust toolchain | Edit its pin (`.python-version`, `rust-toolchain.toml`) |
| A project's dependencies and dev tools | Its package manager, e.g. `uv lock --upgrade` |

## Day to day

- Add files by explicit path only: `dotfiles add <file>`. Never `dotfiles add .` or `-A`.
  Check a file is portable before adding it.
- `dotfiles status` lists untracked files in opened folders: add or delete them (see
  [What's tracked](#whats-tracked)).
- `dotfiles pull` runs `mise install` through the hooks.
- Every commit names its Linear issue in a line `Closes DEV-N` or `Part of DEV-N`; the
  `commit-msg` hook rejects it otherwise. `dotfiles commit --no-verify` skips that for a
  quick manual fix.
- Agents never close an issue: Linear does, when its `Closes DEV-N` commit is pushed to
  `main` or its pull request merges. Pushing an issue's branch or opening a draft pull
  request sets it In Progress. When an agent finishes an issue, it leaves a `## Outcome`
  comment on it saying what was done.
- Upgrade tools: `mise up` (it picks only releases at least 7 days old), then `mise lock -g -p linux-x64,linux-arm64` and
  `~/.config/dev-templates/common/check-pins.sh` (update the CI workflow templates if it fails); raise
  `min_version` in `config.toml` to `mise version` if mise itself changed. Commit
  `mise.lock` and `locks/` (and `config.toml` if it changed) together. If `check` then
  reports stale diagrams (a new d2 renders differently), run
  `~/.config/dotfiles/diagrams/render` and commit the SVGs.
- Update GitHub Actions: in a worktree, run
  `jactionlint update --apply .github/workflows/check.yml .config/dev-templates/*/github/workflows/*.yml`,
  then `.config/dev-templates/common/check-pins.sh`. It picks only releases at least 7 days
  old and pins them by commit SHA; CI fails a younger pin. A security fix that cannot wait:
  pin it by hand, end its `uses:` line with `# jactionlint ignore=action-release-cooldown` and
  give the reason in a comment line above; CI reports the comment once the release is 7 days
  old, so remove it then.
- Change a diagram: edit its `.d2` in `~/.config/dotfiles/diagrams/`, run `render` there and
  commit both files.
- Hold a tool back (e.g. when a neovim release would need config changes first): give it an
  exact version in `config.toml`, ending the line with `# pin: <reason>`.
- Need a release younger than 7 days (e.g. a security fix): pin that exact version the same
  way, with the reason, and put the tool back to `"latest"` once the release is 7 days old.
- After any change: `~/.config/dotfiles/check` checks the spec's mechanical rules;
  `~/.config/dotfiles/check agents` runs only one spec file's checks. In a worktree or a
  clone, run that checkout's own `.config/dotfiles/check`: it checks the checkout's files,
  prints `live` for the checks only `$HOME` can answer, and then exits 3 instead of 0. In
  Claude Code, the `dotfiles-change` skill walks through a change up to the commit, the
  `dotfiles-issue` skill finds or proposes its Linear issue, and the `dotfiles-drift` skill
  adds a rule-by-rule report.
- An issue's lane decides where it is done. `live` and `fresh-machine` issues are committed
  to `main` in `$HOME`. A `worktree` issue is done on its own branch in `~/wt/<branch>`; when
  you ask its session to commit, it rebases the branch on `origin/main`, runs `check`, pushes
  the branch and opens a pull request. GitHub Actions runs `check` on it (and on every push
  to `main`); the job summary names the live-only checks it could not run. GitHub merges a
  pull request only when `check` passed on a branch up to date with `main`: after another
  merge, click "Update branch" and wait for `check` again; if it fails, ask the issue's
  session to fix it. You review and merge it (squash); as admin you can still push to `main`.
  Then deploy from `$HOME`: `dotfiles pull --ff-only`, `~/.config/dotfiles/check`, and
  `~/.config/dotfiles/worktree finish <branch>` (or ask Claude to finish the issue).
- Work on several issues at once: in Claude Code, ask to start a `worktree` issue (the
  `dotfiles-worktree` skill), or run `~/.config/dotfiles/worktree start DEV-N <branch> [<title>]`
  with Linear's branch name. The skill refuses an issue while one that blocks it in Linear is
  still open, and `dotfiles-issue` proposes those links when it proposes an issue; the script
  does not look at them. It checks the branch out at `~/wt/<branch>`, opens a herdr
  workspace `DEV-N <title>` (under a workspace `dotfiles` on `~/.dotfiles`) and starts Claude
  Code there on the issue. The first time, Claude asks whether to trust the worktrees of
  `~/.dotfiles`; answer it in that workspace. herdr must be running. After the pull request
  merges, `worktree finish <branch>` closes the workspace and removes the worktree and its
  branch; `--force` does it without a merged pull request and drops uncommitted changes.
- Try a branch before it is merged: in its worktree or clone, run `.config/dotfiles/try nvim`
  (or `tmux`, `herdr`, `bash`), with any arguments for the tool after it. nvim reads the
  checkout's config and keeps its own plugins in the checkout (the first start downloads
  them). tmux and herdr start their own server `try-<folder>`; stop it with
  `try tmux kill-server`, or `herdr session stop try-<folder>` and
  `herdr session delete try-<folder>`. bash is a login shell whose `HOME` is the checkout, so
  the `dotfiles` alias, `~/.ssh`, the git identity and `~/.bashrc.local` are missing there.
  All of them use the live mise. Claude Code can't be tried this way: agent changes take
  effect only in `$HOME`.
- Update nvim plugins under a `DEV` issue of their own, in its worktree: run
  `.config/dotfiles/try nvim`, then `:packupdate`, review the changes and confirm with `:write`
  (`:quit` discards them). Commit `nvim-pack-lock.json`, plus only the config under
  `.config/nvim/` the new versions need. After the merge and the pull in `$HOME`, run
  `:packupdate ++lockfile` in nvim and confirm with `:write` to move the live plugins too.
- New uv project: `mise trust` it once so mise activates its `.venv`.
- Repository environment variables go in a `.env` the repository's own tooling loads, e.g.
  `uv run --env-file .env`.
- Scratch Python scripts: inline script metadata (PEP 723) with `uv run` makes each one its
  own small project.

## How it fits together

mise installs every user-level tool from `~/.config/mise/config.toml`, and `mise.lock` keeps
machines on the same versions. Each project pins its own toolchain, dependencies and lint
configs, so it works without mise or `~/.config`. `dev-templates/` gives a new project those
files once.

The [diagrams](../.config/dotfiles/diagrams/) show this at a glance:
[layers × scopes](../.config/dotfiles/diagrams/layers.svg),
[who owns what](../.config/dotfiles/diagrams/ownership.svg) and the
[architecture](../.config/dotfiles/diagrams/architecture.svg).

## What's tracked

What may be tracked is listed in the allowlist
[`.config/dotfiles/gitignore`](../.config/dotfiles/gitignore), which the repo uses as its
ignore file. It ignores all of `$HOME`, then opens folders and single files, each block under a
comment saying what it holds: read it for an overview of what is tracked. Inside an opened folder, `dotfiles status` shows every file that is not yet tracked, so
a file you forgot to add shows up. Files named `*.local` or `*.local.*` are ignored everywhere.

- **Track a file in an opened folder:** `dotfiles add <file>`.
- **Track a file in a new place:** first open it in the allowlist. Open the whole folder if
  only the dotfiles write to it; otherwise open just the file, so files other programs put
  there stay out of `status`.
- **Hide a stray file on one machine:** add it to the untracked `~/.dotfiles/info/exclude`.

`dotfiles ls-files` lists every tracked file.

### Per-machine differences

Put what is true of one machine only in `*.local` files, which the allowlist ignores: today
`~/.bashrc.local`, `~/.config/git/config.local` (identity, credential helpers) and
`~/.config/claude/AGENTS.local.md` (agent instructions about this machine; optional, so it may
not exist on every machine). For a difference the tracked files should carry, use the tool's
own conditionals, such as git `includeIf` or a `uname` check in `.bashrc`.

### Secrets

None are tracked yet. Once one is (encrypted, add `sops` and `age` to mise then), copy the
age key to a new machine by hand or from a password manager.

## Known limitations

- Tools outside a language ecosystem have one version per machine; per-repository versions
  are not available locally.
- ruff and ty are not installed outside repositories; the editor runs them through `uvx` from
  cache.
- `cargo` is unavailable outside a Rust repository, so a new project needs its pin first
  (see [New machine](#new-machine)). Rust CLIs come from mise as prebuilt binaries rather than
  `cargo install`.
- `claude doctor` reports Claude Code as a non-native install.
- On FreeBSD and musl-based distros, some mise tools may lack prebuilt binaries.

## Documentation

- [`.config/dotfiles/spec/README.md`](../.config/dotfiles/spec/README.md): what the dotfiles
  must be. Numbered rules per component, with the index of spec files and their scopes.
- [`.config/dotfiles/decisions.md`](../.config/dotfiles/decisions.md): why, for choices that
  are not obvious.
- [`.config/dotfiles/diagrams/`](../.config/dotfiles/diagrams/): how it fits together, as
  diagrams. Edit a `.d2` source, then run `diagrams/render`.
- [`.config/AGENTS.md`](../.config/AGENTS.md): how agents work in this repo (git, spec-first
  changes, drift).
- [`.config/agents/AGENTS.md`](../.config/agents/AGENTS.md): global rules for coding agents.
- [`.config/agents/skills/`](../.config/agents/skills/): skills for coding agents
  (`dotfiles-change`, `dotfiles-drift`, `dotfiles-issue`). A new skill also needs its
  symlink in `~/.config/claude/skills/`; that folder's `.gitignore` opens `dotfiles-*` names
  only.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): Python, Rust and
  TypeScript tooling, templates and hooks.
