# Spec: Git

Scope: `.config/git/**`
Prefix: `GIT`

- **GIT-001** `~/.config/git/config` holds only portable settings. Identity and credential
  helpers live in the untracked `~/.config/git/config.local`, included last. (→ D-001)
- **GIT-003** `~/.gitconfig` does not exist.
- **GIT-004** The global ignore `~/.config/git/ignore` keeps Claude Code's per-project
  `.claude/settings.local.json` out of every repository.
