# dotfiles

Portable configs for every machine I use: Ubuntu server, Ubuntu on WSL and Omarchy.
A bare git repo at `~/.dotfiles` with `$HOME` as its work tree. Only configs that work on
any Linux or Unix machine are tracked; machine-specific ones (Omarchy, Hyprland, GTK,
systemd units and similar) stay untracked.

The setup covers Python, Rust and TypeScript repositories, edited in Neovim, with tmux, herdr
and the coding agents Claude Code, Codex and opencode.

## Layers and scopes

Tools are installed, owned and version controlled in three layers: OS, Toolchain and
Language. Each layer maps to exactly one scope and one owner, and each scope has one place
where it is version controlled.

Rows are layers, columns are scopes; cells off the diagonal stay empty.

| Layer ↓ · Scope → | System (not version controlled) | User (`~/.dotfiles`) | Repository (project repo, works without mise) |
| --- | --- | --- | --- |
| **OS** (apt, pacman, brew) | mise, git, curl, C toolchain + headers | – | – |
| **Toolchain** (mise) | – | Node, pnpm, uv, rustup, Neovim, rg, fd, fzf, tmux, herdr, Claude Code, Codex, opencode, editor-only LSPs | – |
| **Language** (uv, rustup, pnpm) | – | – | `.python-version`, `pyproject.toml` + `uv.lock`, `rust-toolchain.toml`, `Cargo.lock`, `.node-version`, `package.json` + lockfile |

1. **OS layer, system scope: mise is the only installed tool.** mise is installed with the
   `mise.run` installer (`mise/bootstrap.sh`) and updates itself (`self_update.auto`, weekly;
   `mise self-update` forces it). git, curl and a C toolchain with headers are OS
   prerequisites. This scope is not version controlled. Files true of one machine only live
   here too, untracked: `~/.bashrc.local`, `~/.config/git/config.local`,
   `~/.config/claude/AGENTS.local.md`, desktop configs.
2. **Toolchain layer, user scope: mise is the only managing tool.** Every user-level binary is
   declared in `~/.config/mise/config.toml` as `latest` (node: `lts`), with no version pins:
   this config is shared with no collaborator or CI. `mise.lock` records the resolved
   versions so every machine installs the same ones. Both are version controlled in this
   repository; upgrade with plain `mise up`.
3. **Language layer, repository scope: everything is pinned and committed.** Pin files and
   lockfiles use each ecosystem's native format and work with or without mise. Repositories
   contain no `mise.toml`, and no `mise.local.toml` is used.

Scope means where a version is chosen, not where its files are stored: interpreters and
toolchains live in user-level caches, but a pin file in the repository picks which one runs.

One question settles where a tool is pinned: would CI or a teammate get a different result
with another version? Yes means the repository's lockfile; no means the user-level mise
config.

### Exceptions

- **rustup updates itself.** mise installs rustup the first time a repository needs Rust;
  afterwards rustup updates itself whenever it installs a toolchain. This makes rustup a
  second owner, while mise remains the only tool used to manage the toolchain.
- **Tools outside any language ecosystem have no native pin.** just, terraform, protoc and
  similar tools have no pin file that every tool reads. Repositories pin them, in order of
  preference, as a language dev dependency, in the committed CI config, or by stating the
  version in the README; mise provides one version of each for local use. cargo-nextest and
  cargo-deny are handled the same way: mise provides them, and the Rust CI workflow pins the
  same versions (`dev-templates/rust/check-pins.sh` keeps them in step).

### Ownership

| Tool | Layer · scope | Owner | Upgrade with |
| --- | --- | --- | --- |
| git, curl, C toolchain, make, OpenSSL headers | OS · System | apt / pacman | System package manager |
| mise | OS · System | `mise.run` installer | Itself (`self_update.auto`), or `mise self-update` |
| tmux, herdr | Toolchain · User | mise | `mise up` |
| Neovim, ripgrep, fd, fzf, bat, tree-sitter | Toolchain · User | mise | `mise up` |
| Claude Code | Toolchain · User | mise (its own updater off) | `mise up` |
| Codex, opencode | Toolchain · User | mise | `mise up` |
| Editor-only language servers (Lua, Bash, YAML, JSON, Markdown, TOML), stylua | Toolchain · User | mise | `mise up` |
| Node (runtime for tools), pnpm, uv | Toolchain · User | mise | `mise up` |
| jq, shellcheck, shfmt, actionlint | Toolchain · User | mise | `mise up` |
| rustup | Toolchain · User | Bootstrapped by mise, then itself | Automatic during toolchain installs, or `rustup self update` |
| just, cargo-nextest, cargo-deny and other CLIs outside a language ecosystem | Toolchain · User | mise, one version for all projects | `mise up` |
| Python version | Language · Repository | `.python-version`; uv downloads it on first `uv sync` or `uv run` | Edit the file |
| Rust toolchain, clippy, rustfmt, rust-analyzer | Language · Repository | `rust-toolchain.toml`; mise installs it through rustup | Edit the file |
| Node and pnpm versions for development | Language · Repository | `.node-version`, `packageManager`; mise installs them | Edit the file |
| Python dependencies, incl. ruff, ty, pytest | Language · Repository | `uv.lock` | `uv lock --upgrade` |
| typescript, oxlint, oxfmt, vitest | Language · Repository | `pnpm-lock.yaml` | `pnpm update` |

### Repository pins

Each repository pins its toolchain and dependencies in its language's own convention files.
Interpreters and toolchains are downloaded on demand into user-level caches the first time a
repository needs them. `dev-templates/<language>/setup-project.sh` writes these.

| Language | Toolchain pin | Dependency pin | Dev tools pinned as |
| --- | --- | --- | --- |
| Python | `.python-version`, `requires-python` | `pyproject.toml` + `uv.lock` | Dev dependencies: `uv add --dev ruff ty pytest` |
| Rust | `rust-toolchain.toml` (incl. the rust-analyzer component) | `Cargo.lock` | Toolchain components; cargo-nextest and cargo-deny in CI |
| TypeScript | `.node-version`; `packageManager` in `package.json` | `pnpm-lock.yaml` | devDependencies: typescript, oxlint, oxfmt, vitest |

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

### Rules

- **Updates.** `mise up` upgrades everything mise owns, including uv and Claude Code, to the
  latest release and rewrites `mise.lock`; `config.toml` stays unchanged (no `--bump`).
  rustup updates itself whenever it installs a toolchain; `rustup self update` forces it.
  Claude Code's built-in updater is
  disabled with `DISABLE_AUTOUPDATER=1` in the `env` block of `~/.config/claude/settings.json`.
- **Language servers.** Servers whose version affects results (ruff, ty, typescript, oxlint,
  rust-analyzer) come from the repository; editor-only servers come from mise. Neovim runs
  `.venv/bin/<server>` or `node_modules/.bin/<server>`, never one from PATH, and warns once
  if it is missing. Outside a uv project, the Python servers run as `uvx ruff server` and
  `uvx ty server` from cache.
- **Repository environment variables.** They live in a `.env` that the repository's own
  tooling loads, for example `uv run --env-file .env`.
- **Scratch Python scripts.** Inline script metadata (PEP 723) with `uv run` makes each script
  its own small project.
- **Narrower scopes add to wider ones.** Machine files load after the user files they extend
  (`.bashrc.local` after `.bashrc`, `git/config.local` after `git/config`, `AGENTS.local.md`
  after the global agent rules).
- **What decides whether code passes belongs to the repository.** CI and collaborators see
  only what the repo holds, so a check must not depend on anything in `~/.config`. Lint and
  format configs, tool versions and Claude Code hooks therefore exist only per project.
- **No silent fallbacks.** There are no user-level lint or format configs, and no tool runs
  with its built-in defaults or a version from PATH. A project without its config or tool
  fails loudly: in `scripts/check`, in the Claude Code hooks, and in nvim, which leaves the
  file alone and warns in one line.
- **The user scope supplies templates, not configs.** `dev-templates/` is copied into a project
  once by `setup-project.sh` and never used in place. Copies are never overwritten, so a
  template change reaches existing projects only when copied over by hand.
- **Tracked means portable.** Anything specific to one machine stays untracked, in the system
  scope.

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
    clis["CLIs for editor, hooks and checks<br/>nvim, editor-only LSPs, stylua, jq, shellcheck,<br/>shfmt, actionlint, cargo-nextest, cargo-deny"]
    agentbins["Coding agents and multiplexers<br/>claude, codex, opencode, herdr, tmux"]
    shell[".bashrc, bash/, readline/, git/<br/>nvim, tmux, herdr configs"]
    hooks["dotfiles/hooks<br/>mise install after every pull"]
    agents["agents/AGENTS.md<br/>claude/CLAUDE.md, settings.json"]
    templates["dev-templates/<br/>setup-project.sh per language"]
  end

  subgraph project["Repository: its own repo, all that CI and collaborators see"]
    gate["scripts/check, .claude/hooks, CI, AGENTS.md"]
    subgraph py["Python"]
      uv["uv"] --> pyver["Python version<br/>requires-python, .python-version"]
      uv --> pydev["ruff, ty, pytest<br/>pinned in uv.lock; nvim runs these"]
      pydev -->|reads| pycfg["[tool.ruff], [tool.ty]<br/>in pyproject.toml"]
    end
    subgraph rs["Rust"]
      rustup["rustup"] --> tc["cargo, clippy, rustfmt<br/>pinned in rust-toolchain.toml"]
      tc -->|reads| rscfg["rustfmt.toml, clippy.toml, [lints],<br/>deny.toml, Cargo.lock"]
    end
    subgraph ts["TypeScript"]
      pnpm["pnpm<br/>packageManager, .node-version"] --> nm["typescript, oxlint, oxfmt, vitest<br/>pinned in pnpm-lock.yaml; nvim runs these"]
      nm -->|reads| tscfg["tsconfig.json, .oxlintrc.json,<br/>.oxfmtrc.json"]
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

| Path | What |
| --- | --- |
| `.bash_profile` | Login shells: puts `~/.local/bin` on PATH, then sources `.bashrc` |
| `.bashrc` | Shell setup; activates mise, history, completion; sources `.config/bash/` and `~/.bashrc.local` if present |
| `.config/bash/` | Bash snippets sourced by `.bashrc`: `aliases.bash` (incl. `dotfiles` + its git completion), `prompt.bash` |
| `.config/readline/` | `inputrc` (via `INPUTRC`): Tab cycles completions in bash, python, psql |
| `.config/mise/` | Tool pins (`config.toml`), lockfile (`mise.lock`, `locks/`), new-machine `bootstrap.sh` |
| `.config/git/` | `config` (includes the untracked `config.local` with identity and credential helpers), global `ignore` |
| `.config/dotfiles/hooks/` | `post-merge`, `post-rewrite`: `mise install` after every `dotfiles pull` (enabled by the bare repo's `core.hooksPath`) |
| `.config/nvim/` | Neovim config; plugins via `vim.pack`, pinned in `nvim-pack-lock.json` |
| `.config/tmux/`, `.config/herdr/` | Terminal multiplexer configs |
| `.config/dev-templates/` | One folder per language (Python, Rust, TypeScript): `setup-project.sh` sets up a new project with pins, configs, `scripts/check`, Claude Code hooks and CI. Lint and format configs exist only per project: no global fallbacks, and every tool fails loudly without its project config |
| `.config/agents/` | Global instructions for coding agents |
| `.config/claude/` | Claude Code user dir (`CLAUDE_CONFIG_DIR`, set in `.bashrc`): `CLAUDE.md` (imports the global agent instructions) and `settings.json`; its `.gitignore` allowlists them and keeps state and credentials out |
| `.config/AGENTS.md` | Rules for working in this repo |
| `.github/` | This README |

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

Never committed in plain text. None are tracked yet; when one is needed, it is committed as a
SOPS- or age-encrypted value that mise decrypts itself (pin `sops` and `age` then). The age key
stays outside the repository and is copied to a new machine by hand or from a password
manager.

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
  `~/.config/dev-templates/rust/check-pins.sh` (update the Rust CI template if it fails); raise
  `min_version` in `config.toml` to `mise version` if mise itself changed. Commit
  `mise.lock` and `locks/` (and `config.toml` if it changed) together.
- Upgrade nvim plugins: `:lua vim.pack.update()`, then commit `nvim-pack-lock.json`.
- New uv project: `mise trust` it once so mise activates its `.venv`.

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

## Further docs

- [`.config/AGENTS.md`](../.config/AGENTS.md): rules for this repo (what may be tracked).
- [`.config/agents/AGENTS.md`](../.config/agents/AGENTS.md): global rules for coding agents.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): Python, Rust and
  TypeScript tooling, templates and hooks.

## Open

- CI workflow templates exist for Rust only (`.config/dev-templates/rust/github/workflows/rust.yml`);
  Python and TypeScript have none yet.
- Rust bootstrap on a fresh machine (no `~/.rustup`) is untested: does `mise install` in a
  repo with `rust-toolchain.toml` set up rustup cleanly?
- Claude Code hooks are tested with simulated input only, not yet in a live session.
