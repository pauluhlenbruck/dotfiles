# dotfiles

Portable configs for any Linux or Unix machine; today an Ubuntu server, Ubuntu on WSL and
Omarchy. A bare git repo at `~/.dotfiles` with `$HOME` as its work tree. Only configs that work
on any such machine are tracked; machine-specific ones (Omarchy, Hyprland, GTK, systemd units
and similar) stay untracked.

The setup covers Python, Rust and TypeScript repositories, edited in Neovim, with terminal
multiplexers and coding agents (e.g. tmux, Claude Code).

This README says how to use the dotfiles. What they must be is in the
[spec](../.config/dotfiles/spec/README.md), and why in the
[decisions log](../.config/dotfiles/decisions.md); see
[Documentation](#documentation).

## How it fits together

mise installs every user-level tool from `~/.config/mise/config.toml`, and `mise.lock` keeps
machines on the same versions. Each project pins its own toolchain, dependencies and lint
configs, so it works without mise or `~/.config`. `dev-templates/` gives a new project those
files once.

The [diagrams](../.config/dotfiles/diagrams/) show this at a glance:
[layers × scopes](../.config/dotfiles/diagrams/layers.svg),
[who owns what](../.config/dotfiles/diagrams/ownership.svg) and the
[architecture](../.config/dotfiles/diagrams/architecture.svg).

### Upgrading

| What | How |
| --- | --- |
| git, curl, make, C toolchain | The system package manager |
| mise | Updates itself, or `mise self-update` |
| Every other user-level tool | `mise up` (see [Day to day](#day-to-day)) |
| rustup | Updates itself during toolchain installs, or `rustup self update` |
| A project's Python or Rust toolchain | Edit its pin (`.python-version`, `rust-toolchain.toml`) |
| A project's dependencies and dev tools | Its package manager, e.g. `uv lock --upgrade` |

## What's tracked

Files are grouped by category; the examples are not exhaustive. `dotfiles ls-files` lists
every tracked file.

| Category | Paths | What |
| --- | --- | --- |
| Shell | `.bash_profile`, `.bashrc`, `.config/bash/`, `.config/readline/` | Login and interactive setup, aliases (e.g. `dotfiles`), prompt, readline completion; loads untracked `~/.bashrc.local` last |
| Toolchain | `.config/mise/` | Tool pins, lockfiles, new-machine bootstrap script |
| Git | `.config/git/`, `.config/dotfiles/hooks/` | Global git config and ignore (identity in untracked `config.local`); hooks of the bare repo, e.g. `mise install` after every pull |
| Editor | `.config/nvim/` | Neovim config; plugins via `vim.pack`, pinned in a lockfile |
| Terminal multiplexers | `.config/tmux/`, `.config/herdr/` | One config folder per multiplexer |
| Coding agents | `.config/agents/`, `.config/claude/` | Global agent instructions and skills (`dotfiles-change`, `dotfiles-drift`); Claude Code user dir (`CLAUDE_CONFIG_DIR`), which links each skill from `skills/` and whose `.gitignore` allowlists config and those links and keeps state and credentials out |
| Project templates | `.config/dev-templates/` | One folder per language: `setup-project.sh` sets up a new project with pins, configs, tasks, agent hooks and CI. Lint and format configs exist only per project |
| Repository docs | `.config/AGENTS.md`, `.github/README.md`, `.config/dotfiles/` | Agent workflow for this repo; this README; the spec, the decisions log, the diagrams, the `check` script and the allowlist of what may be tracked |

### Per-machine differences

Put what is true of one machine only in untracked `*.local` files: today
`~/.bashrc.local` and `~/.config/git/config.local` (identity, credential helpers). Files named
`*.local` or `*.local.*` never show in `dotfiles status`. To hide another file on one machine
only, add it to `~/.dotfiles/info/exclude`. For a
difference the tracked files should carry, use the tool's own conditionals, such as git
`includeIf` or a `uname` check in `.bashrc`.

### Secrets

None are tracked yet. Once one is (encrypted, add `sops` and `age` to mise then), copy the
age key to a new machine by hand or from a password manager.

## Prerequisites

mise installs everything else. These must come from the system package manager: git and curl
(to fetch the repo and mise), a C toolchain with headers (tree-sitter parsers, crates that
build C code such as `openssl-sys`) and make (nvim's telescope-fzf-native).

```sh
sudo apt install git curl build-essential libssl-dev pkg-config   # Ubuntu
sudo pacman -S --needed git curl base-devel openssl               # Arch / Omarchy
```

Install them before the first nvim start: plugin builds run only on install.

## New machine

```sh
git clone --bare https://github.com/pauluhlenbruck/dotfiles.git "$HOME/.dotfiles"
alias dotfiles='/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME'
dotfiles config core.excludesFile '~/.config/dotfiles/gitignore'  # allowlist of what may be tracked
dotfiles config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'  # bare clones lack it
dotfiles config core.hooksPath '~/.config/dotfiles/hooks'  # mise install after every pull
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

## Day to day

- Add files by explicit path only: `dotfiles add <file>`. Never `dotfiles add .` or `-A`.
  Check a file is portable before adding it.
- `dotfiles status` lists untracked files in tracked folders: add them or delete them. A file
  in a new folder needs a line in `~/.config/dotfiles/gitignore` first.
- `dotfiles pull` runs `mise install` through the hooks.
- Upgrade tools: `mise up`, then `mise lock -g -p linux-x64,linux-arm64` and
  `~/.config/dev-templates/common/check-pins.sh` (update the CI workflow templates if it fails); raise
  `min_version` in `config.toml` to `mise version` if mise itself changed. Commit
  `mise.lock` and `locks/` (and `config.toml` if it changed) together. If `check` then
  reports stale diagrams (a new d2 renders differently), run
  `~/.config/dotfiles/diagrams/render` and commit the SVGs.
- Change a diagram: edit its `.d2` in `~/.config/dotfiles/diagrams/`, run `render` there and
  commit both files.
- Hold a tool back (e.g. when a neovim release would need config changes first): give it an
  exact version in `config.toml`, ending the line with `# pin: <reason>`.
- After any change: `~/.config/dotfiles/check` checks the spec's mechanical rules;
  `~/.config/dotfiles/check agents` runs only one spec file's checks. In Claude Code, the
  `dotfiles-change` skill walks through a change up to the commit, and the `dotfiles-drift`
  skill adds a rule-by-rule report.
- Upgrade nvim plugins: `:lua vim.pack.update()`, then commit `nvim-pack-lock.json`.
- New uv project: `mise trust` it once so mise activates its `.venv`.
- Repository environment variables go in a `.env` the repository's own tooling loads, e.g.
  `uv run --env-file .env`.
- Scratch Python scripts: inline script metadata (PEP 723) with `uv run` makes each one its
  own small project.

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
  (`dotfiles-change`, `dotfiles-drift`). A new skill also needs its symlink in `~/.config/claude/skills/` and a line
  in that folder's `.gitignore`.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): Python, Rust and
  TypeScript tooling, templates and hooks.

## Open

- Rust bootstrap on a fresh machine (no `~/.rustup`) is untested: does `mise install` in a
  repo with `rust-toolchain.toml` set up rustup cleanly?
- Claude Code hooks are tested with simulated input only, not yet in a live session.
