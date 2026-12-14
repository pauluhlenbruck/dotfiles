# Spec: Git

Scope: `.config/git/**`
Prefix: `GIT`

- **GIT-001** `~/.config/git/config` holds only portable settings. Identity and credential
  helpers live in the untracked `~/.config/git/config.local`, included last. (→ D-001)
  Check (live): `git config --show-origin user.email | grep -q 'git/config\.local' && ! git config --file .config/git/config --get-regexp '^(user|credential)\.'`
- **GIT-002** `git pull` rebases and autostashes.
  Check (live): `git config --show-origin pull.rebase | grep -q 'git/config\s' && test "$(git config rebase.autoStash)" = true`
- **GIT-003** `~/.gitconfig` does not exist.
  Check (live): `test ! -e .gitconfig`
- **GIT-004** The global ignore `~/.config/git/ignore` keeps Claude Code's per-project
  `.claude/settings.local.json` out of every repository.
  Check: `grep -qxF '**/.claude/settings.local.json' .config/git/ignore`
- **GIT-005** Rebases and merges reuse recorded conflict resolutions, conflict markers show
  the merge base, and a rebase moves the branches stacked on the rebased one. (→ D-067)
  Check: `c() { git config --file .config/git/config "$1"; }; test "$(c rerere.enabled)" = true && test "$(c merge.conflictStyle)" = zdiff3 && test "$(c rebase.updateRefs)" = true`
- **GIT-006** The first `git push` of a branch sets its upstream, and `git fetch` removes
  remote-tracking branches deleted on the remote. (→ D-067)
  Check: `c() { git config --file .config/git/config "$1"; }; test "$(c push.autoSetupRemote)" = true && test "$(c fetch.prune)" = true`
- **GIT-007** `git init` names the first branch `main`.
  Check: `test "$(git config --file .config/git/config init.defaultBranch)" = main`
