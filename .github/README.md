# dotfiles

[![ci](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/ci.yml)

Portable configs for the supported systems below, for Python, Rust and TypeScript work in
Neovim, the Rio terminal, terminal multiplexers and coding agents. A bare git repo tracks them in place, mise
installs every tool at a locked version, and a `check` script tests the files against
numbered rules.

## Supported systems

- Windows *via WSL2*
- macOS *on Apple silicon*
- Ubuntu
- Debian
- Fedora
- Arch

Derivatives of a listed system are supported too, except those
[REPO-039](../.config/dotfiles/spec/repo.md) leaves out, such as Red Hat Enterprise Linux
and its rebuilds.

## Install

This is a personal setup and takes no pull requests from other repositories. To use it
yourself, [install from a fork](#from-a-fork): the command below follows the owner's `main`,
and [changes a machine](#what-it-changes) the owner's way.

You need one of those systems, `curl`, and a user that may use `sudo`. On macOS, install
Homebrew in `/opt/homebrew` first: without it the script stops and prints Homebrew's install
command. Homebrew also brings the Xcode Command Line Tools, with `git`. On a new or existing
machine, as your own user:

```sh
curl -fsSL https://raw.githubusercontent.com/pauluhlenbruck/dotfiles/main/.config/dotfiles/install | sh
```

Then follow [After installing](../.config/dotfiles/doc/dot_02.txt): set this machine's git
identity, start a new shell and check the setup.

The script installs the system packages the tools need, clones the repository bare into
`~/.dotfiles`, checks it out, and installs mise and every tool at its locked version. Run
again, also on a machine set up long ago, it fetches and brings the machine to the current
commit; on one that is there already it changes nothing. If `~/.dotfiles` holds commits you
have not pushed, it stops: push them first. It moves into `~/.dotfiles-backup/<timestamp>/`,
and lists, so you can check them for anything worth keeping:

- tracked files you changed and did not commit;
- files the checkout would replace (on a fresh Ubuntu at least `.bashrc`; on Omarchy also
  `.bash_profile` and `~/.config/mise/config.toml`);
- `~/.gitconfig`, which git would read before `~/.config/git/config`;
- other files in the folders the dotfiles track, such as a leftover `~/.config/nvim/after/`
  (your `*.local` files stay);
- a tracked folder that is a symlink, such as `~/.config/nvim` linked into another repo: the
  link moves, what it points to stays as it is.

To see first what it would install and move, without changing anything, set
`DOTFILES_DRY_RUN=1` for `sh`: `curl … | DOTFILES_DRY_RUN=1 sh`.

Don't pipe it to `sudo sh`: that would set up root instead of you, so the script stops and
asks for the command without `sudo` (it calls `sudo` itself for the packages). To set up root
on purpose, set `DOTFILES_ALLOW_ROOT=1`. It installs mise from one pinned release, checked
against a pinned sha256; mise then updates itself.

It also turns on the repo's git hooks: after every pull they run `mise install`, a
`pre-commit` hook keeps secrets out of commits, and a `commit-msg` hook asks every commit to
name its issue.

### What it changes

Installed as they are, the dotfiles change a machine like this:

- `~/.dotfiles` follows the owner's `main`: `dotfiles pull` brings whatever is there, the
  hooks and the tool list included. Some changes to them reach `main` without a review.
- Claude Code runs in permission mode `auto` with model `opus` in every project, and its
  folder is `~/.claude` (see [After installing](../.config/dotfiles/doc/dot_02.txt)).
- `~/.gitconfig` moves into the backup.
- The login shell becomes bash. On macOS, which starts zsh, it is Homebrew's bash: the script
  installs it, adds it to `/etc/shells` and runs `chsh`.
- On Arch Linux, the script runs `pacman -Syu`: a full system upgrade.
- The `commit-msg` hook rejects a commit whose message names no issue.

To keep your own settings and upgrade only when you choose, install from a fork instead.

### From a fork

Fork the repository and point the script at your fork, with `<you>` your GitHub account:

```sh
u=https://raw.githubusercontent.com/<you>/dotfiles
curl -fsSL "$u/main/.config/dotfiles/install" |
  DOTFILES_REPO=https://github.com/<you>/dotfiles.git sh
```

[In a fork](../.config/dotfiles/doc/dot_13.txt) says what to change there: the issue hook and
the install script's clone URL.

## Documentation

- [`.config/dotfiles/doc/dotfiles.txt`](../.config/dotfiles/doc/dotfiles.txt): the manual,
  as Neovim help (`:help dotfiles`): using the dotfiles, then how the owner maintains them.
- [`.config/dotfiles/spec/README.md`](../.config/dotfiles/spec/README.md): what the dotfiles
  must be. Numbered rules per component, with the index of spec files and their scopes.
- [`.config/dotfiles/decisions.md`](../.config/dotfiles/decisions.md): why, for choices that
  are not obvious.
- [`.config/agents/AGENTS.md`](../.config/agents/AGENTS.md): global rules for coding agents.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): the Python, Rust
  and TypeScript templates and hooks, for changing them. Setting up a new project is the
  [`dotfiles-new-project`](../.config/agents/skills/dotfiles-new-project/SKILL.md) skill.

## Licence

[MIT No Attribution](../LICENSE) (MIT-0): use, copy and change anything here, the project
templates included, without keeping a copyright notice.
