# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.

## Version control

- This config is version-controlled with a bare git repo at `~/.dotfiles` (work tree: `$HOME`). `~/.config` itself is not a git repository.
- `~/.github/README.md` is the human-facing overview: what is tracked, prerequisites, new-machine setup. Keep it in step when adding or removing tracked configs.
- Use the `dotfiles` alias (defined in `~/.bashrc`) instead of `git`: `/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`. For example, `dotfiles status`, `dotfiles add <file>`, `dotfiles commit`.
- Only configs that work on any Linux or Unix machine belong in version control, so the tracked config stays operating-system agnostic.
- Configs specific to any single machine, e.g. Omarchy desktop (Hyprland, Omarchy, GTK, systemd units, and similar), must not be tracked. Leave them untracked.
- Before running `dotfiles add`, check that the file meets the portability rule above. Never use `dotfiles add .` or `dotfiles add -A`.

## Agent instructions

- Global agent instructions live in `~/.config/agents/` (`AGENTS.md` for portable rules, `CLAUDE.md` which only imports it and `~/.claude/AGENTS.local.md`). Edit them there.
- `~/.claude/AGENTS.md` and `~/.claude/CLAUDE.md` are tracked relative symlinks to those files, an intentional exception to "configs live in `~/.config`". Never edit through the links and never track anything else in `~/.claude`.
- `~/.claude/AGENTS.local.md` holds facts about one machine. It is deliberately untracked, must stay that way, and is optional: it may not exist on every machine.
