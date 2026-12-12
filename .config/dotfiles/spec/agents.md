# Spec: Agents

Scope: `.config/agents/**`, `.config/claude/**`
Prefix: `AGENT`

- **AGENT-001** Portable instructions for any coding agent live in
  `~/.config/agents/AGENTS.md`. `~/.config/claude/CLAUDE.md` only imports it and
  `~/.config/claude/AGENTS.local.md`, in that order.
  Check: `test "$(cat .config/claude/CLAUDE.md)" = "$(printf '%s\n' '@~/.config/agents/AGENTS.md' '@~/.config/claude/AGENTS.local.md')"`
- **AGENT-002** Claude Code's user directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR`, see
  SHELL-003). `~/.claude` holds nothing but `child-logs/`, and nothing in it is tracked.
  (→ D-005)
  Check (live): `test ! -e .claude || test -z "$(ls -A .claude | grep -vx child-logs)"`
- **AGENT-003** `~/.config/claude/.gitignore` is an allowlist. Exactly `.gitignore`,
  `CLAUDE.md`, `settings.json` and the skill symlinks `skills/dotfiles-*` are tracked there;
  `.claude.json`, credentials and other state never are. (→ D-010, D-019)
  Check: `f="$($DOTFILES_GIT ls-files .config/claude)"; for p in .gitignore CLAUDE.md settings.json; do grep -qxF ".config/claude/$p" <<<"$f" || exit 1; done; ! grep -vxE '\.config/claude/(\.gitignore|CLAUDE\.md|settings\.json|skills/dotfiles-[a-z0-9-]+)' <<<"$f"`
- **AGENT-004** `~/.config/claude/settings.json` is valid JSON, turns Claude Code's own updater
  off, and defines no hooks: hooks exist only per project. (→ D-006, D-003)
  Check: `jq -e '.env.DISABLE_AUTOUPDATER == "1" and (has("hooks") | not)' .config/claude/settings.json >/dev/null`
- **AGENT-005** The `dotfiles-drift` skill runs `~/.config/dotfiles/check`, then reports each
  rule as OK, Missing, Violated or Vague with evidence, and lists behavior no rule describes as
  Uncovered, per Scope. It reports and never edits. For every row that is not OK, it offers to
  file a `DEV` issue through the `dotfiles-issue` skill, whether the work is done now or later.
  With a Linear connection, it also lists as Missing each open `dotfiles` issue without exactly
  one `lane` label, each Done `dotfiles` issue without an outcome comment (AGENT-011), each
  Done `dotfiles` issue without a `Closes DEV-N` commit on `origin/main` whose outcome comment
  does not say `No commit`, and each pair of open `dotfiles` issues without a blocking link
  where one needs the other's result or both change the same spec rule or part of a file (as
  in AGENT-009). For such a pair it offers the link instead of an issue, and adds it in Linear
  after the report, each link only after the user agrees. (→ D-012, D-020, D-023, D-045)
  Check: `f=.config/agents/skills/dotfiles-drift/SKILL.md; grep -q 'every row that is not OK' $f && grep -q 'lane' $f && grep -q '## Outcome' $f && grep -q 'origin/main' $f && grep -q 'blockedBy' $f`
- **AGENT-006** Skills live in `~/.config/agents/skills/<name>/`. For each one,
  `~/.config/claude/skills/<name>` is a tracked relative symlink to
  `../../agents/skills/<name>`. (→ D-010)
  Check: `for d in .config/agents/skills/*/; do n=$(basename "$d"); test "$(readlink ".config/claude/skills/$n")" = "../../agents/skills/$n" && $DOTFILES_GIT ls-files --error-unmatch ".config/claude/skills/$n" >/dev/null || exit 1; done`
- **AGENT-007** The `dotfiles-change` skill holds the steps for changing the dotfiles: the
  Linear issue first, then the spec, `~/.config/dotfiles/check`, the slow checks that apply
  (mise lock, dev-templates, nvim health), staging by explicit path, a commit message naming
  the rule IDs, and last the outcome comment (AGENT-011). `~/.config/AGENTS.md` keeps the
  rules and points to the skill for the steps. (→ D-013, D-023)
  Check: `grep -q 'dotfiles-change' .config/AGENTS.md && grep -q 'AGENT-011' .config/agents/skills/dotfiles-change/SKILL.md`
- **AGENT-008** Before editing a tracked dotfile, an agent names the `DEV` issue the work
  belongs to: an open `dotfiles` issue that covers it, or a new one it proposed and the user
  agreed to. Without a Linear connection it stops and asks. (→ D-018) It then reads the issue
  (`get_issue` with relations, and its comments): body, Agent notes and relations. Before
  editing it asks the user every open question in it and waits for the answers, and it does
  not start while an issue that blocks it is neither Done nor Canceled, naming that issue.
  (→ D-044)
  Check: `grep -q 'Name the issue' .config/agents/skills/dotfiles-change/SKILL.md && grep -q 'get_issue' .config/agents/skills/dotfiles-change/SKILL.md && grep -q 'Every dotfiles change belongs to' .config/AGENTS.md`
- **AGENT-009** The `dotfiles-issue` skill holds the steps for finding or proposing the `DEV`
  issue for a dotfiles change or for open work found along the way: it looks for an open
  `dotfiles` issue that covers it; it labels a new one `dotfiles` plus the lowercase Prefix of
  each spec file it concerns and reports such a label missing in `DEV` as drift; it gives it
  exactly one `lane` label by REPO-022, which the user may override; it writes a
  short body for people with agent detail in a collapsible "Agent notes" section; it proposes
  a blocking link, in the right direction, with each open `dotfiles` issue when one of the two
  needs the other's result or both change the same spec rule or part of a file (a shared spec
  file alone is no reason); it creates the issue and its links only after the user agrees;
  without a Linear connection it stops and asks. `~/.config/AGENTS.md`, `dotfiles-change` and
  `dotfiles-drift` point to it for these steps. (→ D-019, D-020, D-044)
  Check: `f=.config/agents/skills/dotfiles-issue/SKILL.md; grep -q 'REPO-022' $f && grep -q 'blockedBy' $f && for f in .config/AGENTS.md .config/agents/skills/dotfiles-change/SKILL.md .config/agents/skills/dotfiles-drift/SKILL.md; do grep -q 'dotfiles-issue' "$f" || exit 1; done`
- **AGENT-010** An agent never sets a `dotfiles` issue to Done or Canceled. An issue becomes
  Done only through its closing commit or merged pull request (`Closes DEV-N`, REPO-020,
  REPO-024, REPO-027), or by the user. An agent MAY set an issue to In Progress when it starts
  editing, and to In Review when it opens the issue's pull request. (→ D-023)
  Check: `for f in .config/AGENTS.md .config/agents/skills/dotfiles-change/SKILL.md; do grep -q 'Done or Canceled' "$f" || exit 1; done`
- **AGENT-011** When an agent finishes the work on a `dotfiles` issue, it writes one top-level
  comment on the issue whose first line is `## Outcome`. The comment names the commit or pull
  request (or says `No commit` and why), the decision and the rules added or changed (marking
  those the user approved), differences from the issue's description, how the work was
  tested, and what later issues need to know; for a small issue three lines are enough. It is
  written after the closing commit (`live`, `fresh-machine`) or when the pull request is
  opened (`worktree`). Every Done `dotfiles` issue has one. (→ D-023)
  Check: `grep -q '## Outcome' .config/agents/skills/dotfiles-change/SKILL.md && grep -q 'AGENT-011' .config/AGENTS.md`
- **AGENT-012** The `dotfiles-worktree` skill starts and finishes a `worktree` issue: it reads
  the issue's `gitBranchName`, title and labels from Linear; it refuses, saying why, unless
  the issue has exactly one `lane` label and that label is `worktree`, and while an issue
  that blocks it is neither Done nor Canceled, naming that issue; it runs
  `~/.config/dotfiles/worktree start` with them, and after the issue's pull request merges,
  `worktree finish`. It never answers a dialog in the started session for the user.
  `~/.config/AGENTS.md` points to it. Without a Linear connection it stops and asks.
  (→ D-026, D-044)
  Check: `f=.config/agents/skills/dotfiles-worktree/SKILL.md; grep -q 'worktree start' $f && grep -q 'worktree finish' $f && grep -q 'lane' $f && grep -q 'blockedBy' $f && grep -q 'dotfiles-worktree' .config/AGENTS.md`
- **AGENT-013** In a `worktree` issue's worktree, an agent uses that checkout's own `git`, not
  the `dotfiles` alias, stages by explicit path and commits only on the issue's branch. The
  user's request to commit there also covers rebasing the branch on `origin/main`, running the
  worktree's `check` (exit 0 or 3), pushing the branch and opening its pull request with
  `gh pr create` (REPO-024). An agent never pushes to `main` from a worktree and never merges a
  pull request. After the user merges it, `$HOME` pulls `main` (`--ff-only`), `check` runs
  there, and then `worktree finish` cleans up. `dotfiles-change` and `dotfiles-worktree` hold
  these steps. (→ D-027)
  Check: `c=.config/agents/skills/dotfiles-change/SKILL.md; w=.config/agents/skills/dotfiles-worktree/SKILL.md; grep -q 'gh pr create' $c && grep -q 'origin/main' $c && grep -q 'never merge' $c && grep -q 'pull --ff-only' $w`
- **AGENT-014** `~/.config/claude/settings.json` sets, for every project, the permission mode
  `auto`, auto memory off, remote control at startup off, the model `opus` and the theme
  `dark`.
  Check: `jq -e '.permissions.defaultMode == "auto" and .autoMemoryEnabled == false and .remoteControlAtStartup == false and .model == "opus" and .theme == "dark"' .config/claude/settings.json >/dev/null`
