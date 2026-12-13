# dotfiles

[![check](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/check.yml/badge.svg)](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/check.yml)
[![fresh](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/fresh.yml/badge.svg)](https://github.com/pauluhlenbruck/dotfiles/actions/workflows/fresh.yml)

Portable configs for any Linux or Unix machine (today an Ubuntu server, Ubuntu on WSL and
Omarchy), for Python, Rust and TypeScript work in Neovim, terminal multiplexers and coding
agents. A bare git repo tracks them in place, mise installs every tool at a locked version,
and a `check` script tests the files against numbered rules.

## Supported systems

| System | Install script | Tested in CI | In daily use |
| --- | --- | --- | --- |
| Ubuntu | yes | 26.04, on every pull request and weekly | server, WSL |
| Debian | yes | no | no |
| Arch Linux | yes | latest, on every pull request and weekly | no |
| Omarchy | yes, as Arch | no | yes |
| Other Linux or Unix | no | no | no |

The configs themselves work on any Linux or Unix machine; only the install script is limited
to Debian, Ubuntu and Arch-based systems.

## Install

You need one of those systems, `curl`, and a user that may use `sudo`. On a new or existing
machine, as your own user:

```sh
curl -fsSL https://raw.githubusercontent.com/pauluhlenbruck/dotfiles/main/.config/dotfiles/install | sh
```

Then follow [After installing](../.config/dotfiles/doc/dot_03.txt): set this machine's git
identity, start a new shell and check the setup.

## Documentation

- [`.config/dotfiles/doc/dotfiles.txt`](../.config/dotfiles/doc/dotfiles.txt): the user
  manual, as Neovim help (`:help dotfiles`). The approach, what the install script does,
  forking, day to day, upgrading, adapting the dotfiles, and known limitations.
- [`.config/dotfiles/maintaining.md`](../.config/dotfiles/maintaining.md): how the owner
  maintains the dotfiles: issues, branches, pull requests, upgrades and agent skills.
- [`.config/dotfiles/spec/README.md`](../.config/dotfiles/spec/README.md): what the dotfiles
  must be. Numbered rules per component, with the index of spec files and their scopes.
- [`.config/dotfiles/decisions.md`](../.config/dotfiles/decisions.md): why, for choices that
  are not obvious.
- [`.config/dotfiles/diagrams/`](../.config/dotfiles/diagrams/): how it fits together, as
  diagrams.
- [`.config/agents/AGENTS.md`](../.config/agents/AGENTS.md): global rules for coding agents.
- [`.config/dev-templates/AGENTS.md`](../.config/dev-templates/AGENTS.md): Python, Rust and
  TypeScript tooling, templates and hooks.
