# dotfiles

Portable configs for every machine I use: Ubuntu server, Ubuntu on WSL and Omarchy.
A bare git repo at `~/.dotfiles` with `$HOME` as its work tree. Only configs that work on
any Linux or Unix machine are tracked; machine-specific ones (Omarchy, Hyprland, GTK,
systemd units and similar) stay untracked.

## Scopes

Every piece of config belongs to exactly one scope:

| Scope | Lives in | Holds |
| --- | --- | --- |
| Machine | Untracked local files: `~/.bashrc.local`, `~/.config/git/config.local`, `~/.config/claude/AGENTS.local.md`, desktop configs | Facts and setup true of one machine only |
| User | This repo | Portable setup for me: tool pins (mise), shell, git, editor, multiplexers, coding agents, agent rules, Claude Code preferences, project templates |
| Project | Each project's repo | How its code is built and checked: toolchain pins (Python, Rust, Node, pnpm), linter and formatter versions in its lockfile, lint and format configs, `scripts/check`, Claude Code hooks, CI, its `AGENTS.md` |

Principles:

- **Narrower scopes add to wider ones.** Machine files load after the user files they extend
  (`.bashrc.local` after `.bashrc`, `AGENTS.local.md` after the global agent rules).
- **What decides whether code passes belongs to the project.** CI and collaborators see only
  what the repo holds, so a check must not depend on anything in `~/.config`. Lint and format
  configs, toolchain versions, linter and formatter versions and Claude Code hooks therefore
  exist only per project. The test: would CI or a teammate get a different result with another
  version? Then the repo pins it; otherwise mise does.
- **No silent fallbacks.** There are no user-level lint or format configs, and no tool runs
  with its built-in defaults. A project without its config fails loudly: in `scripts/check`,
  in the Claude Code hooks, and in nvim, which leaves the file alone and warns in one line.
- **The user scope supplies templates, not configs.** `dev-templates/` is copied into a project
  once by `setup-project.sh` and never used in place. Copies are never overwritten, so a
  template change reaches existing projects only when copied over by hand.
- **Tracked means portable.** Anything specific to one machine stays untracked, in the machine
  scope.

### Architecture

Who installs and governs what. Solid arrows install, provide or read; dotted arrows load on
top; the thick arrow copies once.

```mermaid
flowchart TB
  subgraph machine["Machine: untracked, true of one machine only"]
    sys["System package manager (apt, pacman)<br/>git, curl, C compiler, make"]
    local["~/.bashrc.local, ~/.config/git/config.local<br/>~/.config/claude/AGENTS.local.md"]
    desk["Desktop and OS configs<br/>Omarchy, Hyprland, GTK, systemd"]
    state["Claude Code state<br/>credentials, history, .claude.json"]
  end

  subgraph user["User: ~/.dotfiles, the same on every machine"]
    boot["mise/bootstrap.sh"]
    mise["mise<br/>exact pins in config.toml + mise.lock"]
    runtimes["Base tools<br/>uv, node, pnpm; rustup on first Rust repo<br/>(no Python or Rust toolchain: repos pin them)"]
    clis["CLIs for editor, hooks and checks<br/>nvim, editor-only LSPs, stylua, jq, shellcheck,<br/>shfmt, actionlint, cargo-nextest, cargo-deny"]
    agentbins["Coding agents and multiplexers<br/>claude, codex, opencode, herdr, tmux"]
    shell[".bashrc, bash/, readline/, git/<br/>nvim, tmux, herdr configs"]
    hooks["dotfiles/hooks<br/>mise install after every pull"]
    agents["agents/AGENTS.md<br/>claude/CLAUDE.md, settings.json"]
    templates["dev-templates/<br/>setup-project.sh per language"]
  end

  subgraph project["Project: its own repo, all that CI and collaborators see"]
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
changes a result. There is no global Rust toolchain or Python: `cargo` exists only in a repo
with a `rust-toolchain.toml`, and ruff, ty, tsc, oxlint and oxfmt run from the repo's
`.venv`/`node_modules` (outside a uv project nvim runs ruff and ty with `uvx`). cargo-nextest
and cargo-deny are the one overlap: mise provides them locally, and the Rust CI workflow pins
the same versions itself (`dev-templates/rust/check-pins.sh` keeps them in step).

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
| `.config/dev-templates/` | One folder per language (Python, Rust, TypeScript): `setup-project.sh` sets up a new project with configs, `scripts/check`, Claude Code hooks and CI. Lint and format configs exist only per project: no global fallbacks, and every tool fails loudly without its project config |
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

Python is not installed here: uv installs each project's pinned Python on first use. Rust
neither: in a repo with `rust-toolchain.toml`, `mise install` installs rustup (first time) and
that toolchain. A new Rust project starts with `mise exec rust@stable -- cargo new <name>`.

Claude Code comes from mise too. Remove a native install (`~/.local/bin/claude`,
`~/.local/share/claude`) so it does not shadow mise's; its updater is off
(`DISABLE_AUTOUPDATER` in `claude/settings.json`).

## Day to day

- Add files by explicit path only: `dotfiles add <file>`. Never `dotfiles add .` or `-A`.
  Check a file is portable before adding it.
- Machine-specific shell setup goes in `~/.bashrc.local` (untracked).
- mise updates itself weekly (`self_update.auto`; not for package-manager installs).
- Upgrade tools, Claude Code included: `mise up --bump` (pins are exact, so plain `mise up`
  changes nothing), then `mise lock -g -p linux-x64,linux-arm64`; raise
  `min_version` in `config.toml` to `mise version` if mise itself changed. Commit
  `config.toml`, `mise.lock` and `locks/` together.
- Upgrade nvim plugins: `:lua vim.pack.update()`, then commit `nvim-pack-lock.json`.
- Python, Rust, Node and pnpm versions for a project are pinned in it (`.python-version`,
  `rust-toolchain.toml`, `.node-version`, `packageManager`), never here. rustup updates itself
  whenever it installs a toolchain (`rustup self update` forces it).
- `dotfiles pull` runs `mise install` through the hooks.
- Secrets: none are tracked yet. When one is needed, commit it SOPS/age-encrypted for mise to
  decrypt (pin `sops` and `age`); the age key stays out of the repo and is copied by hand.
- uv projects: mise activates `.venv` on `cd` (`python.uv_venv_auto`) once the project is
  trusted (`mise trust`).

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
