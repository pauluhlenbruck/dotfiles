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

## Layers and scopes

Tools are installed, owned and version controlled in three layers: OS, Toolchain and
Language. Each layer maps to exactly one scope and one owner, and each scope has one place
where it is version controlled.

Rows are layers, columns are scopes; cells off the diagonal stay empty.

| Layer ↓ · Scope → | System (not version controlled) | User (`~/.dotfiles`) | Repository (project repo, works without mise) |
| --- | --- | --- | --- |
| **OS** (apt, pacman, brew) | mise, git, curl, C toolchain + headers | – | – |
| **Toolchain** (mise) | – | Base tools of each language, editor and language servers, CLI utilities, check tools, multiplexers, coding agents | – |
| **Language** (uv, rustup, pnpm) | – | – | Toolchain pins, dependency manifests and lockfiles, lint and format configs |

In plain words:

1. **OS layer, system scope.** The system package manager provides git, curl, make and a C
   toolchain; besides those, mise is the only thing installed by hand, and it updates itself.
   Files true of one machine only (`*.local` files, desktop configs) live here, untracked.
2. **Toolchain layer, user scope.** mise installs every other user-level tool from
   `~/.config/mise/config.toml`, mostly at `latest`; `mise.lock` keeps every machine on the
   same versions.
3. **Language layer, repository scope.** Each project pins its toolchain, dependencies and
   tool configs in its own files, so it works with or without mise. uv owns Python, rustup
   owns Rust, pnpm owns `node_modules`.

Scope means where a version is chosen, not where its files are stored: interpreters and
toolchains live in user-level caches, but a pin file in the repository picks which one runs.

One question settles where a tool is pinned: would CI or a teammate get a different result
with another version? Yes means the repository; no means the user-level mise config. The
rules are in [spec/toolchain.md](../.config/dotfiles/spec/toolchain.md) and
[spec/templates.md](../.config/dotfiles/spec/templates.md).

Two cases need a second look:

- rustup is installed by mise the first time a repository needs Rust, then updates itself,
  so `mise up` doesn't upgrade it.
- Tools outside any language ecosystem (just, terraform, protoc, cargo-nextest, ...) have no
  pin file every tool reads. mise provides one version for local use; a repository pins its
  own as a dev dependency, in CI, or in its README. For cargo-nextest and cargo-deny,
  `dev-templates/common/check-pins.sh` keeps the CI workflow templates in step with `mise.lock`.

### Ownership

Tools are grouped by category; the examples are not exhaustive. `~/.config/mise/config.toml`
is the full list of user-level tools.

| Category | Layer · scope | Owner | Upgrade with |
| --- | --- | --- | --- |
| Build prerequisites (e.g. git, C toolchain) | OS · System | apt / pacman | System package manager |
| mise | OS · System | `mise.run` installer | Itself (`self_update.auto`), or `mise self-update` |
| Base tools of each language (e.g. uv, pnpm, Node as a runtime for tools) | Toolchain · User | mise | `mise up` |
| Editor, its build tools and editor-only language servers (e.g. Neovim, lua-language-server) | Toolchain · User | mise | `mise up` |
| CLI utilities (e.g. ripgrep, fzf) | Toolchain · User | mise | `mise up` |
| Check tools for scripts, hooks and CI (e.g. shellcheck, actionlint) | Toolchain · User | mise | `mise up` |
| CLIs outside a language ecosystem (e.g. just, cargo-nextest) | Toolchain · User | mise, one version for all projects | `mise up` |
| Terminal multiplexers (e.g. tmux) | Toolchain · User | mise | `mise up` |
| Coding agents (e.g. Claude Code, with its own updater off) | Toolchain · User | mise | `mise up` |
| rustup | Toolchain · User | Bootstrapped by mise, then itself | Automatic during toolchain installs, or `rustup self update` |
| Language toolchains (e.g. the Python version, the Rust toolchain with its components) | Language · Repository | The language's toolchain pin; uv or mise installs it on first use | Edit the pin |
| Dependencies, incl. dev tools (e.g. ruff, vitest) | Language · Repository | The lockfile | The package manager's upgrade (e.g. `uv lock --upgrade`) |

### Repository pins

Each repository pins its toolchain and dependencies in its language's own convention files.
Interpreters and toolchains are downloaded on demand into user-level caches the first time a
repository needs them. `dev-templates/<language>/setup-project.sh` writes the files a new
project starts with. The kinds of files that a repository commits:

| Category | Examples |
| --- | --- |
| Toolchain pin | `.python-version`, `rust-toolchain.toml` (incl. components such as rust-analyzer) |
| Dependency manifest and lockfile; dev tools are dependencies or toolchain components | `pyproject.toml` + `uv.lock`, `package.json` + `pnpm-lock.yaml` |
| Lint, format and test configs | `[tool.ruff]` in `pyproject.toml`, `rustfmt.toml` |
| Tasks | `scripts/check` |
| Agent instructions and hooks | `AGENTS.md`, `.claude/settings.json` |
| CI workflows | `.github/workflows/{python,rust,typescript}.yml` |

Tasks live as executable bash scripts in a `scripts/` directory at the repository root
(`scripts/check` is the one gate). They call each ecosystem's own tools (`uv run`, `cargo`,
`pnpm`), so they work with or without mise.

The user-level `~/.config/mise/config.toml` makes mise read those files and activate venvs:

```toml
# A Rust toolchain exists only where rust-toolchain.toml asks for one
[settings]
idiomatic_version_file_enable_tools = ["node", "pnpm", "rust"]
python.uv_venv_auto = true
```

`python.uv_venv_auto` activates a project's `.venv` on `cd` only once the project is trusted
(`mise trust`); until then mise warns on every prompt there.

What this means in practice: a project's checks never depend on `~/.config`; a missing
project config or tool fails loudly instead of falling back to defaults; nvim runs linters
and formatters only from the project; and `dev-templates/` is copied into a project once,
so a template change reaches existing projects only when copied over by hand.

### Architecture

Who installs and governs what. Solid arrows install, provide or read; dotted arrows load on
top; the thick arrow copies once.

```mermaid
flowchart TB
  subgraph machine["System: untracked, true of one machine only"]
    sys["System package manager (apt, pacman)<br/>git, curl, C compiler, make, headers"]
    local["~/.bashrc.local, ~/.config/git/config.local<br/>~/.config/claude/AGENTS.local.md"]
    desk["Desktop and OS configs<br/>Omarchy, Hyprland, GTK, systemd"]
    state["Claude Code state<br/>credentials, history, .claude.json"]
  end

  subgraph user["User: ~/.dotfiles, the same on every machine"]
    boot["mise/bootstrap.sh"]
    mise["mise<br/>latest in config.toml, resolved in mise.lock"]
    runtimes["Base tools<br/>uv, node, pnpm; rustup on first Rust repo<br/>(no Python or Rust toolchain: repos pin them)"]
    clis["CLIs for editor, hooks and checks<br/>editor and editor-only LSPs, CLI utilities,<br/>check tools, CLIs outside a language ecosystem"]
    agentbins["Coding agents and multiplexers<br/>e.g. claude, tmux"]
    shell["Shell, git, editor and multiplexer configs"]
    hooks["dotfiles/hooks<br/>mise install after every pull"]
    agents["agents/AGENTS.md, agents/skills/<br/>claude/CLAUDE.md, settings.json, skill symlinks"]
    templates["dev-templates/<br/>setup-project.sh per language"]
  end

  subgraph project["Repository: its own repo, all that CI and collaborators see"]
    gate["scripts/check, .claude/hooks, CI, AGENTS.md"]
    subgraph py["Python"]
      uv["uv"] --> pyver["Python version<br/>requires-python, .python-version"]
      uv --> pydev["Dev tools, e.g. ruff<br/>pinned in uv.lock; nvim runs these"]
      pydev -->|reads| pycfg["Tool configs<br/>e.g. [tool.ruff] in pyproject.toml"]
    end
    subgraph rs["Rust"]
      rustup["rustup"] --> tc["cargo and components, e.g. clippy<br/>pinned in rust-toolchain.toml"]
      tc -->|reads| rscfg["Tool configs, e.g. rustfmt.toml<br/>Cargo.lock"]
    end
    subgraph ts["TypeScript"]
      pnpm["pnpm<br/>packageManager, .node-version"] --> nm["Dev tools, e.g. typescript, vitest<br/>pinned in pnpm-lock.yaml; nvim runs these"]
      nm -->|reads| tscfg["Tool configs<br/>e.g. tsconfig.json"]
    end
    gate --> py
    gate --> rs
    gate --> ts
  end

  sys -->|curl fetches mise| boot
  boot --> mise
  mise --> runtimes
  mise --> clis
  mise --> agentbins
  hooks -.->|runs| mise
  runtimes -->|provides| uv
  runtimes -->|installs what rust-toolchain.toml asks for| rustup
  runtimes -->|provides| pnpm
  local -.->|loads after| shell
  local -.->|imported after| agents
  clis -.->|run only under the project's config, never global defaults| project
  templates ==>|setup-project.sh copies once, never overwrites| project
```

Python, Rust and TypeScript each have one tool at the bottom that governs the rest of the
project's toolchain: uv (Python version, virtualenv, dev tools via `uv.lock`), rustup (the
toolchain in `rust-toolchain.toml`) and pnpm (everything in `node_modules` via
`pnpm-lock.yaml`). mise only supplies those base tools plus the CLIs an editor or hook needs
outside a project; it never decides a project's configs or the version of anything that
changes a result.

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
| Repository docs | `.config/AGENTS.md`, `.github/README.md`, `.config/dotfiles/` | Agent workflow for this repo; this README; the spec, the decisions log and the `check` script |

### Per-machine differences

Tracked files stay the same on every machine; differences go through each tool's own
conditionals and includes, plus untracked `*.local` override files. In use today:
`~/.bashrc.local` and `~/.config/git/config.local` (identity, credential helpers). When more
is needed:

- git: `includeIf` sections in `git/config`.
- Shell: `uname` checks in `.bashrc`.
- SSH: `Include` in the SSH config.
- mise: tracked `config.<env>.toml` profiles selected by `MISE_ENV`, an untracked
  `config.local.toml`, and per-tool `os` filters.

### Secrets

None are tracked yet. When one is needed, commit it as a SOPS- or age-encrypted value that mise
decrypts itself (add `sops` and `age` to mise then). Copy the age key to a new machine by hand
or from a password manager; it never goes in the repository.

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
dotfiles config status.showUntrackedFiles no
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
- `dotfiles pull` runs `mise install` through the hooks.
- Upgrade tools: `mise up`, then `mise lock -g -p linux-x64,linux-arm64` and
  `~/.config/dev-templates/common/check-pins.sh` (update the CI workflow templates if it fails); raise
  `min_version` in `config.toml` to `mise version` if mise itself changed. Commit
  `mise.lock` and `locks/` (and `config.toml` if it changed) together.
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
- `cargo` is unavailable outside a Rust repository, so a new project needs its pin first:
  `mise exec rust@stable -- cargo new <name>`, or write `rust-toolchain.toml`, run
  `mise install`, then `cargo init`. Rust CLIs come from mise as prebuilt binaries rather than
  `cargo install`.
- rustup is the one toolchain tool that `mise up` does not upgrade.
- `claude doctor` reports Claude Code as a non-native install.
- On FreeBSD and musl-based distros, some mise tools may lack prebuilt binaries.

## Documentation

- [`.config/dotfiles/spec/README.md`](../.config/dotfiles/spec/README.md): what the dotfiles
  must be. Numbered rules per component, with the index of spec files and their scopes.
- [`.config/dotfiles/decisions.md`](../.config/dotfiles/decisions.md): why, for choices that
  are not obvious.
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
