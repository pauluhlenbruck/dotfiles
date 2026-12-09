# dotfiles

Portable configs for every machine I use: Ubuntu server, Ubuntu on WSL and Omarchy.
A bare git repo at `~/.dotfiles` with `$HOME` as its work tree. Only configs that work on
any Linux or Unix machine are tracked; machine-specific ones (Omarchy, Hyprland, GTK,
systemd units and similar) stay untracked.

## What's tracked

| Path | What |
| --- | --- |
| `.bash_profile` | Login shells: puts `~/.local/bin` on PATH, then sources `.bashrc` |
| `.bashrc` | Shell setup; activates mise, history, completion; sources `.config/bash/` and `~/.bashrc.local` if present |
| `.config/bash/` | Bash snippets sourced by `.bashrc`: `aliases.bash` (incl. `dotfiles` + its git completion), `prompt.bash` |
| `.config/readline/` | `inputrc` (via `INPUTRC`): Tab cycles completions in bash, python, psql |
| `.config/mise/` | Tool pins (`config.toml`), lockfile (`mise.lock`, `locks/`), new-machine `bootstrap.sh` |
| `.config/nvim/` | Neovim config; plugins via `vim.pack`, pinned in `nvim-pack-lock.json` |
| `.config/tmux/`, `.config/herdr/` | Terminal multiplexer configs |
| `.config/dev-templates/` | One folder per language (Python, Rust, TypeScript): `setup-project.sh` sets up a new project with configs, `scripts/check`, Claude Code hooks and CI |
| `.config/ruff/`, `.config/ty/`, `.config/oxfmt/`, `.config/rustfmt/` | Global fallback configs; symlinks into `dev-templates` |
| `.config/agents/` | Global instructions for coding agents |
| `.config/claude/` | Claude Code user dir (`CLAUDE_CONFIG_DIR`, set in `.bashrc`): `CLAUDE.md` (imports the global agent instructions) and `settings.json`; its `.gitignore` allowlists them and keeps state and credentials out |
| `.config/AGENTS.md` | Rules for working in this repo |

## Prerequisites

mise installs everything else. These must come from the system package manager:
git and curl (to fetch the repo and mise), a C compiler (tree-sitter parsers) and make
(nvim's telescope-fzf-native).

```sh
sudo apt install git curl build-essential        # Ubuntu
sudo pacman -S --needed git curl base-devel      # Arch / Omarchy
```

Install them before the first nvim start: plugin builds run only on install.

## New machine

```sh
git clone --bare https://github.com/pauluhlenbruck/dotfiles.git "$HOME/.dotfiles"
alias dotfiles='/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME'
dotfiles config status.showUntrackedFiles no
dotfiles config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'  # bare clones lack it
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

Then install mise and every pinned tool, and start a new shell:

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

Python is not installed here: uv installs each project's pinned Python on first use.

## Day to day

- Add files by explicit path only: `dotfiles add <file>`. Never `dotfiles add .` or `-A`.
  Check a file is portable before adding it.
- Machine-specific shell setup goes in `~/.bashrc.local` (untracked).
- mise updates itself weekly (`self_update.auto`; not for package-manager installs).
- Upgrade tools: `mise upgrade --bump`, then `mise lock -g -p linux-x64,linux-arm64`; raise
  `min_version` in `config.toml` to `mise version` if mise itself changed. Commit
  `config.toml`, `mise.lock` and `locks/` together.
- Upgrade nvim plugins: `:lua vim.pack.update()`, then commit `nvim-pack-lock.json`.
- Python versions are pinned per project (`requires-python`, `.python-version`), never here.

## Further docs

- [`.config/AGENTS.md`](../.config/AGENTS.md): rules for this repo (what may be tracked).
- [`.config/agents/AGENTS.md`](../.config/agents/AGENTS.md): global rules for coding agents.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): Python, Rust and
  TypeScript tooling, templates and hooks.

## Open

- CI workflow templates exist for Rust only (`.config/dev-templates/rust/github/workflows/rust.yml`);
  Python and TypeScript have none yet.
- Rust bootstrap on a fresh machine is untested: does `mise install` set up rustup cleanly?
- Claude Code hooks are tested with simulated input only, not yet in a live session.
