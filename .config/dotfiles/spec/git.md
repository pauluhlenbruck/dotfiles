# Spec: Git

Scope: `.config/git/**`
Prefix: `GIT`

- **GIT-001** `~/.config/git/config` holds only portable settings. Identity and credential
  helpers live in the untracked `~/.config/git/config.local`, included last. (→ D-001)
- **GIT-002** `git pull` rebases and autostashes.
- **GIT-003** `~/.gitconfig` does not exist.
- **GIT-004** The global ignore `~/.config/git/ignore` keeps Claude Code's per-project
  `.claude/settings.local.json` out of every repository.
- **GIT-005** Rebases and merges reuse recorded conflict resolutions, conflict markers show
  the merge base, and a rebase moves the branches stacked on the rebased one. (→ D-067)
- **GIT-006** The first `git push` of a branch sets its upstream, and `git fetch` removes
  remote-tracking branches deleted on the remote. (→ D-067)
- **GIT-007** `git init` names the first branch `main`.
