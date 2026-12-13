# dotfiles

Portable configs for any Linux or Unix machine (today an Ubuntu server, Ubuntu on WSL and
Omarchy), for Python, Rust and TypeScript work in Neovim, terminal multiplexers and coding
agents.

## The approach

- **Tracked in place.** A bare git repo at `~/.dotfiles` tracks the files at their real paths
  in `$HOME`. There is no symlink farm and no install step after the checkout: `dotfiles`
  works like `git`.
- **An allowlist, not an ignore list.** Everything in `$HOME` is ignored until the allowlist
  opens it, so nothing is tracked by accident.
- **One tree for every machine.** Tracked files are the same everywhere; what is true of one
  machine only stays in untracked `*.local` files.
- **mise installs the tools.** Every user-level tool comes from mise at its latest release that
  is at least 7 days old, and a lockfile keeps every machine on the same versions. The system
  package manager only provides what mise needs to run.
- **Projects stand alone.** Each project pins its own toolchain, dependencies and lint configs,
  so it builds without mise or `~/.config`. `dev-templates/` gives a new project those files
  once.
- **Checked, not trusted.** The intended behavior is written down as numbered rules, and a
  `check` script tests the files against them. Linters run at their strictest.

## Installation

You need Ubuntu, Debian, Arch or Omarchy, `curl`, and a user that may use `sudo`.

On a new or existing machine, as your own user:

```sh
curl -fsSL https://raw.githubusercontent.com/pauluhlenbruck/dotfiles/main/.config/dotfiles/install | sh
```

It installs the system packages the tools need, clones the repository bare into `~/.dotfiles`,
checks it out, and installs mise and every tool at its locked version. Files the checkout would
replace (on a fresh Ubuntu at least `.bashrc`; on Omarchy also `.bash_profile` and
`~/.config/mise/config.toml`), and `~/.gitconfig` (git would read it before
`~/.config/git/config`), move into `~/.dotfiles-backup/<timestamp>/`, and it lists them: check
them for anything worth keeping. Running it again changes nothing.

Don't pipe it to `sudo sh`: that would set up root instead of you, so the script stops and
asks for the command without `sudo` (it calls `sudo` itself for the packages). To set up root
on purpose, set `DOTFILES_ALLOW_ROOT=1`. It installs mise from one pinned release, checked
against a pinned sha256; mise then updates itself.

It also turns on the repo's git hooks: after every pull they run `mise install`, a
`pre-commit` hook keeps secrets out of commits, and a `commit-msg` hook asks every commit to
name its issue.

To use the dotfiles for your own config, fork the repository and point the script at your
fork, with `<you>` your GitHub account:

```sh
curl -fsSL https://raw.githubusercontent.com/<you>/dotfiles/main/.config/dotfiles/install | DOTFILES_REPO=https://github.com/<you>/dotfiles.git sh
```

[In a fork](../.config/dotfiles/maintaining.md#in-a-fork) says what to change there: the
issue hook and the rules that name the owner's repository.

Then put this machine's identity and credential helpers in the untracked
`~/.config/git/config.local`, and start a new shell:

```sh
git config --file ~/.config/git/config.local user.name "..."
git config --file ~/.config/git/config.local user.email "..."
exec bash -l
```

Check:

```sh
mise doctor                # no problems reported
mise ls                    # every tool installed, none missing
nvim                       # first start installs plugins and tree-sitter parsers; :checkhealth
~/.config/dotfiles/check   # the files match their rules
```

### Claude Code

Claude Code comes from mise and keeps its config and state in `~/.config/claude`. Start it
only from a shell that has read the new `.bashrc` (`echo "$CLAUDE_CONFIG_DIR"` prints
`~/.config/claude`). Remove a native install (`~/.local/bin/claude`, `~/.local/share/claude`)
so it does not shadow mise's.

On a machine that already used Claude Code, first move its state, with no Claude session
running (keep the tracked `CLAUDE.md` and `settings.json` from the checkout, or compare them
with the old ones):

```sh
cp -an ~/.claude/. ~/.config/claude/ && rm -rf ~/.claude
mv ~/.claude.json ~/.config/claude/.claude.json
```

### Python and Rust

No Python or Rust toolchain is installed globally: uv installs each project's pinned Python on
first use, and in a repo with `rust-toolchain.toml`, `mise install` installs rustup (the first
time) and that toolchain. A new Rust project starts with
`mise exec rust@stable -- cargo new <name>`; then run `dev-templates/rust/setup-project.sh`.

## Day to day

- `dotfiles` is git for the dotfiles: `dotfiles status`, `dotfiles diff`, `dotfiles log`.
- Add files by explicit path only: `dotfiles add <file>`. Never `dotfiles add .` or `-A`,
  which would sweep in all of `$HOME`. Check a file is portable before adding it.
- `dotfiles status` lists untracked files in opened folders: add or delete them (see
  [What's tracked](#whats-tracked)).
- After a change, run `~/.config/dotfiles/check`; `~/.config/dotfiles/check git` runs only the
  checks of one spec file. Then `dotfiles commit` and `dotfiles push`.
- On another machine, `dotfiles pull` brings the change, and the hooks run `mise install`.
- New uv project: `mise trust` it once so mise activates its `.venv`.
- Repository environment variables go in a `.env` the repository's own tooling loads, e.g.
  `uv run --env-file .env`.
- Scratch Python scripts: inline script metadata (PEP 723) with `uv run` makes each one its own
  small project.

## Upgrading

| What | How |
| --- | --- |
| Base system packages (git, curl, a C toolchain; the full list per package manager is in `.config/dotfiles/install`) | The system package manager |
| Optional system tools (MISE-015), e.g. Podman | The system package manager, on machines that use them |
| mise | Updates itself, or `mise self-update` |
| Every other user-level tool | `mise up`, then commit `mise.lock` |
| rustup | Updates itself during toolchain installs, or `rustup self update` |
| A project's Python or Rust toolchain | Edit its pin (`.python-version`, `rust-toolchain.toml`) |
| A project's dependencies and dev tools | Its package manager, e.g. `uv lock --upgrade` |

`mise up` picks only releases at least 7 days old. The full upgrade steps (lockfile platforms,
CI pins, diagrams) are in [maintaining.md](../.config/dotfiles/maintaining.md#upgrades).

- **Hold a tool back** (e.g. when a neovim release would need config changes first): give it
  an exact version in `~/.config/mise/config.toml`, ending the line with `# pin: <reason>`.
- **Need a younger release** (e.g. a security fix): pin that exact version the same way, with
  the reason, and put the tool back to `"latest"` once the release is 7 days old.

## Adapting them

### What's tracked

What may be tracked is listed in the allowlist
[`.config/dotfiles/gitignore`](../.config/dotfiles/gitignore), which the repo uses as its
ignore file. It ignores all of `$HOME`, then opens folders and single files, each block under a
comment saying what it holds: read it for an overview of what is tracked. Inside an opened
folder, `dotfiles status` shows every file that is not yet tracked, so a file you forgot to add
shows up. Files named `*.local` or `*.local.*` are ignored everywhere.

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

None are tracked yet. Once one is (encrypted, add `sops` and `age` to mise then), copy the age
key to a new machine by hand or from a password manager.

### Changing the rules

Every tracked file falls under a spec file in
[`.config/dotfiles/spec/`](../.config/dotfiles/spec/README.md), and `check` tests its rules.
To change what a file does, change its rule first, then the file, then run `check`. A new file
needs a spec file whose Scope covers it.

## How it fits together

mise installs every user-level tool from `~/.config/mise/config.toml`, and `mise.lock` keeps
machines on the same versions. Each project pins its own toolchain, dependencies and lint
configs, so it works without mise or `~/.config`.

The [diagrams](../.config/dotfiles/diagrams/) show this at a glance:
[layers × scopes](../.config/dotfiles/diagrams/layers.svg),
[who owns what](../.config/dotfiles/diagrams/ownership.svg) and the
[architecture](../.config/dotfiles/diagrams/architecture.svg).

## Known limitations

- Tools outside a language ecosystem have one version per machine; per-repository versions
  are not available locally.
- ruff and ty are not installed outside repositories; the editor runs them through `uvx` from
  cache.
- `cargo` is unavailable outside a Rust repository, so a new project needs its pin first (see
  [Python and Rust](#python-and-rust)). Rust CLIs come from mise as prebuilt binaries rather
  than `cargo install`.
- `claude doctor` reports Claude Code as a non-native install.
- The install script supports only Debian, Ubuntu and Arch-based systems.
- On FreeBSD and musl-based distros, some mise tools may lack prebuilt binaries.

## Documentation

- [`.config/dotfiles/spec/README.md`](../.config/dotfiles/spec/README.md): what the dotfiles
  must be. Numbered rules per component, with the index of spec files and their scopes.
- [`.config/dotfiles/decisions.md`](../.config/dotfiles/decisions.md): why, for choices that
  are not obvious.
- [`.config/dotfiles/diagrams/`](../.config/dotfiles/diagrams/): how it fits together, as
  diagrams.
- [`.config/dotfiles/maintaining.md`](../.config/dotfiles/maintaining.md): how the owner
  maintains the dotfiles: issues, branches, pull requests, upgrades and agent skills.
- [`.config/agents/AGENTS.md`](../.config/agents/AGENTS.md): global rules for coding agents.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): Python, Rust and
  TypeScript tooling, templates and hooks.
