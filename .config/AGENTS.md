# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.

## Version control

- This config is version-controlled with a bare git repo at `~/.dotfiles` (work tree: `$HOME`). `~/.config` itself is not a git repository.
- `~/.github/README.md` is the human-facing overview: what is tracked, prerequisites, new-machine setup. Keep it in step when adding or removing tracked configs.
- Use the `dotfiles` alias (defined in `~/.config/bash/aliases.bash`) instead of `git`: `/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`. For example, `dotfiles status`, `dotfiles add <file>`, `dotfiles commit`.
- Only configs that work on any Linux or Unix machine belong in version control, so the tracked config stays operating-system agnostic.
- Configs specific to any single machine, e.g. Omarchy desktop (Hyprland, Omarchy, GTK, systemd units, and similar), must not be tracked. Leave them untracked.
- Before running `dotfiles add`, check that the file meets the portability rule above. Never use `dotfiles add .` or `dotfiles add -A`.

## Checks

Run the matching check after every change and before committing. Tools come from mise; shells started by agents get them through mise's shims.

- `mise/config.toml`: exact versions only. `min_version` is the oldest mise allowed to read it: when `mise lock` runs on a newer mise, or a change relies on a newer feature, raise it to `mise version`. Then `mise install`, `mise lock -g -p linux-x64,linux-arm64` (run twice: the second run must leave `mise.lock` unchanged), `mise doctor`. Rust, cargo-nextest, cargo-deny, shellcheck or shfmt bumped: `dev-templates/rust/check-pins.sh` (the Rust templates pin the same versions). Commit `config.toml`, `mise.lock` and `mise/locks/` together.
- `nvim/`: `stylua --check nvim/lua nvim/init.lua`, then `nvim --headless +qa` must print nothing. For plugins, LSP or treesitter: `:checkhealth`. Plugin changes also change `nvim-pack-lock.json`; commit it with them.
- Shell scripts (`mise/bootstrap.sh`, and in `dev-templates/`: `common/scripts/*`, `common/setup-lib.sh`, `*/scripts/*`, `*/claude/hooks/*`, `*/*.sh`): Google Shell Style Guide, like the bash dotfiles below. `shellcheck` and `shfmt -i 2 -ci -bn -d`, both silent.
- Bash dotfiles (`~/.bashrc`, `~/.bash_profile`, `bash/*.bash`) follow the Google Shell Style Guide (2-space indent, `[[ ]]`, `"${var}"`). `shellcheck` and `shfmt -i 2 -ci -bn -d` on all of them, both silent; `bash -n` on each. Then a clean login shell must find the mise tools: `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'command -v uv nvim'`, and a clean interactive one must load the aliases and inputrc: `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'complete -p dotfiles; bind -q menu-complete'`.
- `dev-templates/`: see `dev-templates/AGENTS.md` ("Testing changes here"): run the language's `setup-project.sh` in a throwaway project, then `scripts/check` there.
- `dev-templates/*/github/workflows/*.yml`: `actionlint <file>` must report no errors.

## Agent instructions

- Global agent instructions live in `~/.config/agents/` (`AGENTS.md` for portable rules, `CLAUDE.md` which only imports it and `~/.claude/AGENTS.local.md`). Edit them there.
- `~/.claude/CLAUDE.md` is a tracked relative symlink to `~/.config/agents/CLAUDE.md`, an intentional exception to "configs live in `~/.config`". Never edit through the link and never track anything else in `~/.claude`.
- Do not add a `~/.claude/AGENTS.md`: Claude Code also reads it as project instructions in every project under `$HOME`, so the global rules would load twice. `CLAUDE.md` imports them already.
- `~/.claude/AGENTS.local.md` holds facts about one machine. It is deliberately untracked, must stay that way, and is optional: it may not exist on every machine.
