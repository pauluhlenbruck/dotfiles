# ~/.config

- Before changing anything in a subdirectory of `~/.config`, check whether it has its own `AGENTS.md` and read it first. Its instructions take precedence over this file for that directory.

## Version control

- This config is version-controlled with a bare git repo at `~/.dotfiles` (work tree: `$HOME`). `~/.config` itself is not a git repository.
- `~/.github/README.md` is the human-facing overview: what is tracked, prerequisites, new-machine setup. Keep it in step when adding or removing tracked configs.
- Use the `dotfiles` alias (defined in `~/.config/bash/aliases.bash`) instead of `git`: `/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME`. For example, `dotfiles status`, `dotfiles add <file>`, `dotfiles commit`.
- The bare repo's own config (not `~/.config/git/config`) sets `core.hooksPath` to `~/.config/dotfiles/hooks`: `post-merge` and `post-rewrite` (git pull rebases) run `mise install` after a pull. Project repos keep their own hooks.
- `~/.config/git/config` is tracked; it includes the untracked `~/.config/git/config.local`, which holds the identity and credential helpers. Never move those into the tracked file.
- Only configs that work on any Linux or Unix machine belong in version control, so the tracked config stays operating-system agnostic.
- Configs specific to any single machine, e.g. Omarchy desktop (Hyprland, Omarchy, GTK, systemd units, and similar), must not be tracked. Leave them untracked.
- Before running `dotfiles add`, check that the file meets the portability rule above. Never use `dotfiles add .` or `dotfiles add -A`.

## Checks

Run the matching check after every change and before committing. Tools come from mise; shells started by agents get them through mise's shims.

- `mise/config.toml`: no version pins: every tool is `"latest"` (node: `"lts"`); the resolved versions live in `mise.lock`. Upgrade with plain `mise up` (never `--bump`, never an exact version). `min_version` is the oldest mise allowed to read it: when `mise lock` runs on a newer mise, or a change relies on a newer feature, raise it to `mise version`. Then `mise install`, `mise lock -g -p linux-x64,linux-arm64` (run twice: the second run must leave `mise.lock` unchanged), `mise doctor`. After every `mise up`: `dev-templates/rust/check-pins.sh` (the Rust CI template pins the cargo-nextest, cargo-deny, shellcheck and shfmt versions that `mise.lock` records). Commit `config.toml`, `mise.lock` and `mise/locks/` together.
- `nvim/`: `stylua --check nvim/lua nvim/init.lua`, then `nvim --headless +qa` must print nothing. For plugins, LSP or treesitter: `:checkhealth`. Plugin changes also change `nvim-pack-lock.json`; commit it with them.
- Shell scripts (`mise/bootstrap.sh`, `dotfiles/hooks/*`, and in `dev-templates/`: `common/scripts/*`, `common/setup-lib.sh`, `*/scripts/*`, `*/claude/hooks/*`, `*/*.sh`): Google Shell Style Guide, like the bash dotfiles below. `shellcheck` and `shfmt -i 2 -ci -bn -d`, both silent.
- Bash dotfiles (`~/.bashrc`, `~/.bash_profile`, `bash/*.bash`) follow the Google Shell Style Guide (2-space indent, `[[ ]]`, `"${var}"`). `shellcheck` and `shfmt -i 2 -ci -bn -d` on all of them, both silent; `bash -n` on each. Then a clean login shell must find the mise tools: `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'command -v uv nvim'`, and a clean interactive one must load the aliases and inputrc: `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -ic 'complete -p dotfiles; bind -q menu-complete'`.
- `dev-templates/`: see `dev-templates/AGENTS.md` ("Testing changes here"): run the language's `setup-project.sh` in a throwaway project, then `scripts/check` there.
- `claude/`: `jq . claude/settings.json` must parse; `dotfiles ls-files .config/claude` lists only the allowlisted files; clean shells see the variable: `env -i HOME="$HOME" PATH=/usr/bin:/bin bash -lc 'echo "$CLAUDE_CONFIG_DIR"'` (and the same with `bash -ic`) print `$HOME/.config/claude`.
- `git/`: `git config --show-origin user.email` names `config.local`, `git config --show-origin pull.rebase` names `git/config`.
- `dev-templates/*/github/workflows/*.yml`: `actionlint <file>` must report no errors.

## Agent instructions

- Portable global agent instructions live in `~/.config/agents/AGENTS.md`, for any agent. Edit them there.
- Claude Code's user directory is `~/.config/claude`: `.bashrc` exports `CLAUDE_CONFIG_DIR` (https://code.claude.com/docs/en/claude-directory#directory-locations). It holds config and state alike (credentials, history, transcripts, plugins, `.claude.json`). Only `CLAUDE.md` (imports `~/.config/agents/AGENTS.md` and `AGENTS.local.md`), `settings.json` and `.gitignore` are tracked.
- `~/.config/claude/.gitignore` is an allowlist (`*`, then `!` entries). To track another file there, add a `!` entry first and check that it is portable and holds no secrets. `.claude.json` mixes per-machine state, account details and caches with config: never track it.
- `~/.claude` is unused, except for `child-logs/`, which Claude Code always writes there. Never track anything in it.
- `~/.config/claude/AGENTS.local.md` holds facts about one machine. It is deliberately untracked, must stay that way, and is optional: it may not exist on every machine.
