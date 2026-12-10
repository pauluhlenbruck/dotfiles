# Spec: Git

Scope: `.config/git/**`
Prefix: `GIT`

- **GIT-001** `~/.config/git/config` holds only portable settings. Identity and credential
  helpers live in the untracked `~/.config/git/config.local`, included last. (→ D-001)
  Check: `git config --show-origin user.email | grep -q 'git/config\.local' && ! git config --file .config/git/config --get-regexp '^(user|credential)\.'`
- **GIT-002** `git pull` rebases and autostashes.
  Check: `git config --show-origin pull.rebase | grep -q 'git/config\s' && test "$(git config rebase.autoStash)" = true`
- **GIT-003** `~/.gitconfig` does not exist.
  Check: `test ! -e .gitconfig`
- **GIT-004** The global ignore `~/.config/git/ignore` keeps Claude Code's per-project
  `.claude/settings.local.json` out of every repository.
  Check: `grep -qxF '**/.claude/settings.local.json' .config/git/ignore`
