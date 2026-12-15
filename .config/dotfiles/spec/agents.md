# Spec: Agents

Scope: `.agents/**`, `.config/agents/**`, `.config/claude/**`
Prefix: `AGENT`

- **AGENT-001** Agent instructions are `AGENTS.md` files (agents.md) and skills are in the
  Agent Skills format (agentskills.io), so any agent that supports those standards can use
  them. A skill's steps name a tool as its server or program names it, such as Linear's
  `get_issue`, never by one agent's ID for it, such as `mcp__claude_ai_Linear__get_issue`;
  such IDs appear only in `allowed-tools`. Claude Code is the agent the setup is tested with;
  its settings, the links in `~/.config/claude/skills` and the worktree sessions are its own. Portable instructions for every project
  live in `~/.config/agents/AGENTS.md`. `~/.config/claude/CLAUDE.md` only imports it and
  `~/.config/claude/AGENTS.local.md`, in that order. (→ D-083)
- **AGENT-002** Claude Code's user directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR`, see
  SHELL-003). `~/.claude` holds nothing but `child-logs/`, and nothing in it is tracked.
  (→ D-005)
- **AGENT-003** `~/.config/claude/.gitignore` is an allowlist. Exactly `.gitignore`,
  `CLAUDE.md`, `settings.json` and the skill symlinks `skills/dotfiles-*` are tracked there;
  `.claude.json`, credentials and other state never are. (→ D-010, D-019)
- **AGENT-004** `~/.config/claude/settings.json` is valid JSON, turns Claude Code's own updater
  off, and defines no hooks: hooks exist only per project. (→ D-006, D-003)
- **AGENT-005** The `dotfiles-drift` skill runs `~/.config/dotfiles/check`, then reports each
  rule as OK, Missing, Violated or Vague with evidence, and lists behavior no rule describes as
  Uncovered, per Scope. With a Linear connection it also reports the `dotfiles` issues that
  break the rules for issues, and with `gh` logged in as an admin of the repository it judges the
  rule for GitHub's settings (REPO-030). It reports and never edits: for every row that is not OK it
  offers a `DEV` issue through the `dotfiles-issue` skill, or a blocking link between two
  issues, and files each only after the user agrees. (→ D-012, D-020, D-023, D-045, D-065, D-071)
- **AGENT-006** Skills live in `~/.config/agents/skills/<name>/`. For each one,
  `~/.config/claude/skills/<name>` is a tracked relative symlink to
  `../../agents/skills/<name>`, for Claude Code, and `~/.agents/skills/<name>` is one to
  `../../.config/agents/skills/<name>`, the user-level folder that the Agent Skills
  integration guide names for every agent. (→ D-010)
- **AGENT-007** The `dotfiles-change` skill holds the steps for changing the dotfiles: the
  Linear issue first, then the spec, `~/.config/dotfiles/check`, the slow checks that apply
  (mise lock, dev-templates, nvim health), staging by explicit path, a commit message naming
  the rule IDs, and last the outcome comment (AGENT-011), with a shorter path for a
  housekeeping change (REPO-040). `~/.config/AGENTS.md` keeps the rules and points to the skill
  for the steps without repeating them. (→ D-013, D-023, D-068)
- **AGENT-008** Before editing a tracked dotfile, an agent names the `DEV` issue the work
  belongs to: an open `dotfiles` issue that covers it, or a new one it proposed and the user
  agreed to. Without a Linear connection it stops and asks. (→ D-018) It then reads the issue
  (`get_issue` with relations, and its comments): body, Agent notes and relations. Before
  editing it asks the user every open question in it and waits for the answers, and it does
  not start while an issue that blocks it is neither Done nor Canceled, naming that issue.
  (→ D-044)
- **AGENT-009** The `dotfiles-issue` skill holds the steps for finding or proposing the `DEV`
  issue for a dotfiles change or for open work found along the way: it looks for an open
  `dotfiles` issue that covers it, and for a housekeeping change (REPO-040) names the open
  Housekeeping issue or proposes it when none is open; it labels a new one `dotfiles` plus the lowercase Prefix of
  each spec file it concerns and reports such a label missing in `DEV` as drift; it proposes
  `ci` with its reason when REPO-046 calls for it; it writes a
  short body for people with agent detail in a collapsible "Agent notes" section; it proposes
  a blocking link, in the right direction, with each open `dotfiles` issue when one of the two
  needs the other's result or both change the same spec rule or part of a file (a shared spec
  file alone is no reason); it creates the issue and its links only after the user agrees;
  without a Linear connection it stops and asks. `~/.config/AGENTS.md`, `dotfiles-change` and
  `dotfiles-drift` point to it for these steps. (→ D-019, D-044, D-085)
- **AGENT-010** An agent never sets a `dotfiles` issue to Done or Canceled. An issue becomes
  Done only through its closing commit or merged pull request (`Closes DEV-N`, REPO-020,
  REPO-024, REPO-027), or by the user. An agent MAY set an issue to In Progress when it starts
  editing, and to In Review when it opens the issue's pull request. (→ D-023)
- **AGENT-011** When an agent finishes the work on a `dotfiles` issue, it writes one top-level
  comment on the issue whose first line is `## Outcome`. The comment names the commit or pull
  request (or says `No commit` and why), the decision and the rules added or changed (marking
  those the user approved), differences from the issue's description, how the work was
  tested, and what later issues need to know; for a small issue three lines are enough. It is
  written after the closing commit (work committed in `$HOME`) or when the pull request is
  opened (work done in a worktree). Every Done `dotfiles` issue has one, except the Housekeeping issue
  (REPO-040), which has none. (→ D-023, D-068)
- **AGENT-012** The `dotfiles-worktree` skill starts and finishes the worktree of an issue on
  the pull request route (REPO-022): it reads the issue's `gitBranchName` and title from
  Linear; it refuses, saying why, for the Housekeeping issue (REPO-040), and while an issue
  that blocks it is neither Done nor Canceled, naming that issue; it runs
  `~/.config/dotfiles/worktree start` with them, and after the issue's pull request merges,
  `worktree finish`. It never answers a dialog in the started session for the user.
  `~/.config/AGENTS.md` points to it. Without a Linear connection it stops and asks.
  (→ D-026, D-044, D-085)
- **AGENT-013** In an issue's worktree, an agent uses that checkout's own `git`, not
  the `dotfiles` function, stages by explicit path and commits only on the issue's branch. The
  user's request to commit there also covers rebasing the branch on `origin/main`, running the
  worktree's `check` (exit 0), pushing the branch and opening its pull request with
  `gh pr create` (REPO-024). An agent never pushes to `main` from a worktree and never merges a
  pull request. After the user merges it, `$HOME` pulls `main` (`--ff-only`), `check` runs
  there, and then `worktree finish` cleans up. `dotfiles-change` and `dotfiles-worktree` hold
  these steps. (→ D-027)
- **AGENT-015** `~/.config/agents/AGENTS.md` tells an agent to delete only paths its own
  session created, each by its exact path, and never to delete with a glob over a location
  other sessions share, such as `/tmp`, `~/wt` or the bare repo's `worktrees/`.
- **AGENT-016** The `dotfiles-docs` skill reviews `~/.github/README.md` and the help
  `~/.config/dotfiles/doc/*.txt` against REPO-007 and REPO-036: it reports each fact held in
  more than one place, each spec rule restated instead of linked, each statement that the
  spec or the tracked files contradict, owner workflow in the user manual, and chapters to
  merge, move or shorten, each with a proposed fix. It edits only after the report, only the
  rows the user approves and only the README and the help, through `dotfiles-issue` and
  `dotfiles-change`. A disagreement between the spec and the code it reports as drift and
  never fixes. `~/.config/AGENTS.md` points to it. (→ D-078)
- **AGENT-017** `~/.config/claude/settings.json` denies (`permissions.deny`) the Bash commands
  that break an agent prohibition: any with ` --no-verify` (it skips the hooks of REPO-021,
  REPO-037 and REPO-047), `add -A`, `add --all`, `add .`, `commit -a` and `commit --all`
  (`~/.config/AGENTS.md`); any that names `DOTFILES_NO_ISSUE` (REPO-020); and
  `gh pr merge` (AGENT-013). The rules match command text, so they catch a slip, not a
  workaround such as `sh -c` or a full path to git; the prohibitions stay in the instructions.
  (→ D-082)
- **AGENT-018** Each skill's `SKILL.md` starts with YAML front matter that a strict YAML
  parser reads, holding a `name` equal to the skill's folder name, of 1 to 64 characters from
  `a-z`, `0-9` and single hyphens, with no hyphen at either end, and a `description` of 1 to
  1024 characters, as the Agent Skills specification requires. An `allowed-tools`, where
  present, is one string of entries separated by single spaces, each a tool name or
  `Name(pattern)` with no space inside; a command prefix is written `Bash(<command>:*)`.
  (→ D-083)
- **AGENT-019** The `dotfiles-trim` skill reviews what agents read (`AGENTS.md` files, skills,
  the spec and `decisions.md`) for text that repeats another of these files, restates a rule or
  tells an agent nothing it acts on. It reports first, with the bytes each fix saves, and edits
  only the rows the user approves, through `dotfiles-issue` and `dotfiles-change`, and never the
  README or the help (AGENT-016). Only the user starts it: its front matter sets
  `disable-model-invocation` to true. (→ D-089)
- **AGENT-020** Only the user starts the `dotfiles-drift` and `dotfiles-docs` skills: the front
  matter of each sets `disable-model-invocation` to true. (→ D-089)
