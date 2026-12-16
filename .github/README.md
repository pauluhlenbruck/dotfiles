# dotfiles

[![ci](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/ci.yml)

Portable configs for the supported systems below, for Python, Rust and TypeScript work in
Neovim, terminal multiplexers and coding agents. A bare git repo tracks them in place, mise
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
yourself, fork it and install from your fork: the command below follows the owner's `main`.
[Installation](../.config/dotfiles/doc/dot_02.txt) says how, and what the install changes on
a machine.

You need one of those systems, `curl`, and a user that may use `sudo`; on macOS also
Homebrew. On a new or existing machine, as your own user:

```sh
curl -fsSL https://raw.githubusercontent.com/pauluhlenbruck/dotfiles/main/.config/dotfiles/install | sh
```

Then follow [After installing](../.config/dotfiles/doc/dot_03.txt): set this machine's git
identity, start a new shell and check the setup.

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
